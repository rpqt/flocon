{ self, ... }:
{
  clanLib,
  lib,
  directory,
  ...
}:
{
  _class = "clan.service";
  manifest.name = "nixbot";
  manifest.exports.out = [
    "auth"
    "endpoints"
  ];

  manifest.constraints.roles.default.maxMachines = 1;
  manifest.constraints.roles.default.minMachines = 1;
  manifest.constraints.roles.proxy.maxMachines = 1;
  manifest.constraints.roles.proxy.minMachines = 1;

  # TODO: test TLS with Clan PKI

  roles.default = {
    interface.options = {
      domain = lib.mkOption {
        type = lib.types.str;
        description = "Public hostname for nixbot (TLS via ACME or PKI)";
        example = "nixbot.example.com";
      };

      oidcDomain = lib.mkOption {
        type = lib.types.str;
        description = "OIDC domain used for authentication";
        example = "auth.example.com";
      };

      clientId = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "OIDC client ID. Default to nixbot-<instanceName>.";
      };

      admins = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "List of usernames allowed to authenticate to the frontend";
        example = [
          "oidc:auth.example.com:rpqt"
        ];
      };

      topic = lib.mkOption {
        type = lib.types.str;
        description = "Name of the topic attached to repositories that should be built";
        example = "buildbot-nix";
      };

      github.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Enable the GitHub forge integration";
      };

      github.appId = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = "GitHub App ID. Required when github.enable is true.";
        example = 1234567;
      };

      github.userAllowlist = lib.mkOption {
        type = lib.types.nullOr (lib.types.listOf lib.types.str);
        default = null;
        description = "If non-null, only repositories owned by these users/organizations are built";
        example = [ "rpqt" ];
      };

      github.repoAllowlist = lib.mkOption {
        type = lib.types.nullOr (lib.types.listOf lib.types.str);
        default = null;
        description = "Only these owner/repo pairs are built";
        example = [
          "rpqt/flocon"
        ];
      };

      github.topic = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "One-shot import: repositories with this topic are enabled on first startup with an empty database";
        example = "build-with-nixbot";
      };

      evalWorkerCount = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        description = "Number of concurrent evaluation workers";
        default = null;
        example = 2;
      };

      evalMaxMemorySize = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        description = "Memory limit per evaluation worker in MiB";
        default = null;
        example = 4096;
      };

      buildConcurrency = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        description = "Maximum number of attributes built concurrently. Defaults to the CPU count.";
        default = null;
        example = 4;
      };

      nginx.enableACME = lib.mkOption {
        type = lib.types.bool;
        description = "Request a TLS certificate for the nginx virtual host";
        default = true;
      };
    };

    perInstance =
      {
        instanceName,
        settings,
        mkExports,
        ...
      }:
      let
        clientId = if settings.clientId != null then settings.clientId else "nixbot-${instanceName}";

        oidcVarsGenerator = {
          share = true;
          files.client_secret = { };
          files.client_secret_hash = { };
          script = ''
            mkdir -p $out
            openssl rand -hex 32 > $out/client_secret
            authelia crypto hash generate argon2 --password "$(cat $out/client_secret)" \
              | sed 's/^Digest: //' > $out/client_secret_hash
          '';
        };
      in
      {
        exports = mkExports {
          # endpoints.hosts = [ settings.domain ];

          auth.client = {
            inherit clientId;
            clientName = "Nixbot (${instanceName})";
            redirectUris = [ "https://${settings.domain}/auth/oidc/callback" ];
            public = false;
            scopes = [
              "openid"
              "email"
              "profile"
            ];
          };

          auth.varsGenerator = oidcVarsGenerator;
        };

        nixosModule =
          {
            config,
            pkgs,
            ...
          }:
          let
            internalAddress = lib.head config.clan.core.networking.internalListenAddresses;
            listenAddress =
              if builtins.match ".*:.*:.*" internalAddress != null then
                "[${internalAddress}]"
              else
                internalAddress;
          in
          {
            imports = [
              self.inputs.nixbot.nixosModules.nixbot
            ];

            services.nixbot = {
              enable = true;
              inherit (settings)
                admins
                domain
                ;
              nginx.enable = false;
              useHTTPS = true;

              oidc = {
                enable = true;
                name = "Authelia";
                discoveryUrl = "https://${settings.oidcDomain}/.well-known/openid-configuration";
                inherit clientId;
                clientSecretFile =
                  config.clan.core.vars.generators."authelia-oidc-${clientId}".files.client_secret.path; # TODO: make it provider-agnostic
                mapping.username = "preferred_username";
              };

              gitea = {
                enable = true;
                instanceUrl = "https://git.rpqt.fr";

                tokenFile = config.clan.core.vars.generators.nixbot.files.api-token.path;
                oauthId = config.clan.core.vars.generators.nixbot.files.oauth-id.value;
                oauthSecretFile = config.clan.core.vars.generators.nixbot.files.oauth-secret.path;

                userAllowlist = [ "rpqt" ];
                topic = "build-with-nixbot";
              };

              github = lib.mkIf settings.github.enable {
                enable = true;
                inherit (settings.github)
                  appId
                  userAllowlist
                  repoAllowlist
                  topic
                  ;
                appSecretKeyFile = config.clan.core.vars.generators.nixbot-github.files.app-private-key.path;
                webhookSecretFile = config.clan.core.vars.generators.nixbot-github.files.webhook-secret.path;
                oauthId = config.clan.core.vars.generators.nixbot-github.files.oauth-id.value;
                oauthSecretFile = config.clan.core.vars.generators.nixbot-github.files.oauth-secret.path;
              };
            }
            // {
              evalWorkerCount = lib.mkIf (settings.evalWorkerCount != null) settings.evalWorkerCount;
              evalMaxMemorySize = lib.mkIf (settings.evalMaxMemorySize != null) settings.evalMaxMemorySize;
              buildConcurrency = lib.mkIf (settings.buildConcurrency != null) settings.buildConcurrency;
            };

            assertions = [
              {
                assertion = settings.github.enable -> settings.github.appId != null;
                message = "nixbot: settings.github.appId must be set when github.enable is true";
              }
            ];

            clan.core.vars.generators.nixbot-github = lib.mkIf settings.github.enable {
              prompts.app-private-key = {
                description = "GitHub App private key (PEM)";
                type = "multiline";
                persist = true;
              };
              files.webhook-secret = { };
              runtimeInputs = [ pkgs.openssl ];
              script = ''
                openssl rand -hex 32 > "$out"/webhook-secret
              '';
              prompts.oauth-id = {
                description = "GitHub OAuth client ID";
                persist = true;
              };
              files.oauth-id.secret = false;
              prompts.oauth-secret = {
                description = "GitHub OAuth client secret";
                type = "hidden";
                persist = true;
              };
            };

            systemd.sockets.nixbot.socketConfig.ListenStream =
              lib.mkForce "${listenAddress}:${toString config.services.nixbot.port}";

            # Binds to the internal (e.g. wireguard) address, which networkd must set up first
            systemd.sockets.nixbot.after = lib.mkIf config.systemd.network.enable [
              "systemd-networkd.service"
            ];
            systemd.sockets.nixbot.wants = lib.mkIf config.systemd.network.enable [
              "systemd-networkd.service"
            ];

            # TEMP: nixbot health check uses 127.0.0.1, so override it with the actual listen address
            # Maybe it should just listen everywhere and filter with the firewall instead?
            systemd.services.nixbot.serviceConfig.ExecStartPost = lib.mkForce (
              pkgs.writeShellScript "nixbot-health" ''
                for _ in $(${pkgs.coreutils}/bin/seq 60); do
                  if ${pkgs.curl}/bin/curl -fsS --max-time 5 \
                    "http://${listenAddress}:${toString config.services.nixbot.port}/health" >/dev/null; then
                    exit 0
                  fi
                  ${pkgs.coreutils}/bin/sleep 1
                done
                echo "nixbot did not become healthy" >&2
                exit 1
              ''
            );

            networking.firewall.allowedTCPPorts = [ config.services.nixbot.port ];

            # TODO: decouple from authelia
            clan.core.vars.generators."authelia-oidc-${clientId}" = oidcVarsGenerator;

            clan.core.vars.generators.nixbot = {
              prompts.api-token = {
                description = "Gitea API token";
                type = "hidden";
                persist = true;
              };
              prompts.oauth-id = {
                description = "OAuth client ID";
                persist = true;
              };
              files.oauth-id.secret = false;
              prompts.oauth-secret = {
                description = "OAuth client secret";
                type = "hidden";
                persist = true;
              };
            };

            # TODO:
            # clan.core.state."nixbot-${instanceName}".folders = [];
          };
      };
  };

  roles.proxy = {
    perInstance =
      {
        roles,
        ...
      }:
      {
        nixosModule =
          { config, ... }:
          let
            nixbotMachineName = builtins.head (builtins.attrNames roles.default.machines);
            nixbotSettings = roles.default.machines.${nixbotMachineName}.settings;
            nixbotConfig = self.nixosConfigurations.${nixbotMachineName}.config;
            internalAddress = lib.head nixbotConfig.clan.core.networking.internalListenAddresses;
            targetAddress =
              if builtins.match ".*:.*:.*" internalAddress != null then
                "[${internalAddress}]"
              else
                internalAddress;
          in
          {
            services.nginx.virtualHosts.${nixbotSettings.domain} = {
              forceSSL = lib.mkIf nixbotSettings.nginx.enableACME true;
              enableACME = lib.mkIf nixbotSettings.nginx.enableACME true;
              locations."/" = {
                proxyPass = "http://${targetAddress}:${toString nixbotConfig.services.nixbot.port}";
                extraConfig = ''
                  client_max_body_size 25m;
                  proxy_connect_timeout 120s;
                  proxy_send_timeout 120s;
                  proxy_read_timeout 3600s;
                  proxy_buffering off;
                '';
              };
            };
          };
      };
  };
}
