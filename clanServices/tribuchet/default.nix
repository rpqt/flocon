{ self, ... }:
{
  lib,
  ...
}:
{
  _class = "clan.service";
  manifest.name = "tribuchet";

  manifest.constraints.roles.hub.maxMachines = 1;
  manifest.constraints.roles.hub.minMachines = 1;

  roles.hub = {
    interface = {
      options.host = lib.mkOption {
        type = lib.types.str;
      };
      options.port = lib.mkOption {
        type = lib.types.port;
        default = 7437;
        description = "Port of the worker-facing gRPC listener.";
      };
    };

    perInstance =
      {
        settings,
        ...
      }:
      {
        nixosModule =
          {
            config,
            pkgs,
            ...
          }:
          let
            host = settings.host;
            internalAddress = lib.head config.clan.core.networking.internalListenAddresses;
            listenAddress =
              if builtins.match ".*:.*:.*" internalAddress != null then
                "[${internalAddress}]"
              else
                internalAddress;
          in
          {
            imports = [ self.inputs.tribuchet.nixosModules.default ];

            services.tribuchet-hub = {
              enable = true;
              inherit listenAddress;
              externalBuilders = {
                enable = true;
                # TEMP: tribuchet's external-builders-decline-fallback.patch targets
                # Nix 2.35 and fails to compile against 2.36.
                nixPackage = pkgs.nixVersions.nix_2_35;
                systems = [
                  "x86_64-linux"
                  "aarch64-linux"
                ];
              };
              settings = { };
            };

            networking.firewall.allowedTCPPorts = [ config.services.tribuchet-hub.port ];

            # Binds to the internal (e.g. wireguard) address, which networkd must set up first
            systemd.services.tribuchet-hub.after = lib.mkIf config.systemd.network.enable [
              "systemd-networkd.service"
            ];
            systemd.services.tribuchet-hub.wants = lib.mkIf config.systemd.network.enable [
              "systemd-networkd.service"
            ];

            systemd.services.tribuchet-hub.serviceConfig.LoadCredential = [
              "hub.key:${config.clan.core.vars.generators.tribuchet-hub.files."hub.key".path}"
              "hub.crt:${config.clan.core.vars.generators.tribuchet-hub.files."hub.crt".path}"
              "ca.crt:${config.clan.core.vars.generators.tribuchet-hub.files."ca.crt".path}"
            ];
            systemd.services.tribuchet-hub.serviceConfig.BindReadOnlyPaths = [
              "%d/hub.key:${config.services.tribuchet-hub.configDir}/ca/hub.key"
              "%d/hub.crt:${config.services.tribuchet-hub.configDir}/ca/hub.crt"
              "%d/ca.crt:${config.services.tribuchet-hub.configDir}/ca/ca.crt"
            ];

            clan.core.vars.generators."tribuchet-hub" = {
              dependencies = [ "tribuchet-root-ca" ];
              files."hub.key" = {
                secret = true;
                deploy = true;
              };
              files."hub.crt" = {
                secret = true; # TODO: make public
                deploy = true;
              };
              files."ca.crt" = {
                secret = true; # TODO: make public
                deploy = true;
              };
              runtimeInputs = [ self.inputs.tribuchet.packages.${pkgs.stdenv.hostPlatform.system}.default ];
              script = ''
                mkdir -p "$out"
                cp "$in"/tribuchet-root-ca/ca.key "$in"/tribuchet-root-ca/ca.crt "$out"
                tribuchet ca issue ${host} --dir "$out" # Use host for SAN
                mv "$out/${host}.key" "$out/hub.key" # Rename to hub.key
                mv "$out/${host}.crt" "$out/hub.crt"
                rm "$out"/ca.key
              '';
            };
          };
      };
  };

  roles.worker = {
    interface = {
      options.max-jobs = lib.mkOption {
        type = lib.types.nullOr lib.types.number;
        defaultText = "Number of threads available on the machine";
        default = null;
      };
    };

    perInstance =
      {
        roles,
        settings,
        ...
      }:
      {
        nixosModule =
          {
            config,
            pkgs,
            ...
          }:
          {
            imports = [ self.inputs.tribuchet.nixosModules.default ];

            services.tribuchet-worker = {
              enable = true;
              keyFile = config.clan.core.vars.generators."tribuchet-worker".files."worker.key".path;
              settings = {
                hub =
                  let
                    hubMachineName = builtins.head (builtins.attrNames roles.hub.machines);
                    hubSettings = roles.hub.machines.${hubMachineName}.settings;
                  in
                  "https://${hubSettings.host}:${toString hubSettings.port}";
                ca-cert = config.clan.core.vars.generators."tribuchet-worker".files."ca.crt".path;
                cert = config.clan.core.vars.generators."tribuchet-worker".files."worker.crt".path;
              }
              // lib.optionalAttrs (settings.max-jobs != null) {
                max-jobs = settings.max-jobs;
              };
            };

            clan.core.vars.generators."tribuchet-worker" = {
              dependencies = [ "tribuchet-root-ca" ];
              files."worker.key" = {
                secret = true;
              };
              files."worker.crt" = {
                secret = false;
              };
              files."ca.crt" = {
                secret = false;
              };
              runtimeInputs = [ self.inputs.tribuchet.packages.${pkgs.stdenv.hostPlatform.system}.default ];
              script = ''
                mkdir -p "$out"
                cp "$in"/tribuchet-root-ca/ca.key "$in"/tribuchet-root-ca/ca.crt "$out"
                tribuchet ca issue worker --dir "$out"
                rm "$out"/ca.key
              '';
            };
          };
      };
  };

  perMachine.nixosModule =
    {
      pkgs,
      ...
    }:
    {
      clan.core.vars.generators."tribuchet-root-ca" = {
        share = true;
        files."ca.key" = {
          secret = true;
          deploy = false;
        };
        files."ca.crt" = {
          secret = false;
          deploy = false;
        };
        runtimeInputs = [ self.inputs.tribuchet.packages.${pkgs.stdenv.hostPlatform.system}.default ];
        script = ''
          tribuchet ca init --dir "$out"
        '';
      };
    };
}
