{
  clanLib,
  lib,
  directory,
  ...
}:
{
  _class = "clan.service";
  manifest.name = "harmonia";
  manifest.description = "Use harmonia to serve the Nix store between machines in your network";
  manifest.readme = builtins.readFile ./README.md;
  manifest.categories = [ "System" ];

  roles.server = {
    description = "Machine with this role will serve their Nix store over the network";

    interface = {
      options.port = lib.mkOption {
        type = lib.types.port;
        default = 5000;
        description = "The port on which to host the harmonia cache";
      };
    };

    perInstance =
      {
        instanceName,
        settings,
        ...
      }:
      {
        nixosModule = { config, pkgs, ... }: {
          services.harmonia.cache = {
            enable = true;
            settings = {
              bind = "[::]:${toString settings.port}";
            };
            signKeyPaths = [
              config.clan.core.vars.generators."harmonia-${instanceName}".files."key".path
            ];
          };

          networking.firewall.allowedTCPPorts = [ settings.port ];

          clan.core.vars.generators."harmonia-${instanceName}" = {
            files."key".secret = true;
            files."key.pub".secret = false;
            runtimeInputs = [ pkgs.nix ];
            script = ''
              nix-store --generate-binary-cache-key ${instanceName}-1 "$out"/key "$out"/key.pub
            '';
          };
        };
      };
  };

  roles.client = {
    description = "Machines with this role will use the harmonia caches as substituters";
    perInstance =
      {
        instanceName,
        meta,
        roles,
        ...
      }:
      let
        serverNames = lib.attrNames (roles.server.machines or { });
        servers = map (serverName: {
          host = "${serverName}.${meta.domain}";
          port = roles.server.machines.${serverName}.settings.port;

          pubkey = clanLib.getPublicValue {
            flake = directory;
            machine = serverName;
            generator = "harmonia-${instanceName}";
            file = "key.pub";
          };
        }) serverNames;
      in
      {
        nixosModule = {
          nix.settings = {
            substituters = map (server: "http://${server.host}:${toString server.port}?priority=10") servers;
            trusted-public-keys = map (server: server.pubkey) servers;
          };
        };
      };
  };
}
