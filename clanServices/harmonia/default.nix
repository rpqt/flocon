{
  clanLib,
  lib,
  directory,
  ...
}:
{
  _class = "clan.service";
  manifest.name = "harmonia";
  manifest.exports.out = [ "endpoints" ];

  # TODO: support multiple server machines by checking for subdomain overlap
  manifest.constraints.roles.server.maxMachines = 1;
  manifest.constraints.roles.server.minMachines = 1;

  roles.server = {
    interface = {
      options.subdomain = lib.mkOption {
        type = lib.types.str;
        default = "cache";
        example = "harmonia";
        description = "Subdomain of the clan's internal domain used to serve this machine's harmonia cache";
      };
    };

    perInstance =
      {
        meta,
        mkExports,
        ...
      }:
      let
        host = "cache.${meta.domain}";
      in
      {
        exports = mkExports {
          endpoints.hosts = [ host ];
        };

        nixosModule = { config, pkgs, ... }: {
          services.harmonia.cache = {
            enable = true;
            signKeyPaths = [
              config.clan.core.vars.generators.harmonia.files."key".path
            ];
          };

          services.nginx.virtualHosts.${host} = {
            forceSSL = true;

            locations."/".extraConfig = ''
              proxy_pass http://127.0.0.1:5000;
              proxy_set_header Host $host;
              proxy_redirect http:// https://;
              proxy_http_version 1.1;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header Upgrade $http_upgrade;
              proxy_set_header Connection $connection_upgrade;
            '';
          };

          clan.core.vars.generators.harmonia = {
            files."key".secret = true;
            files."key.pub".secret = false;
            runtimeInputs = [ pkgs.nix ];
            script = ''
              nix-store --generate-binary-cache-key ${host}-1 "$out"/key "$out"/key.pub
            '';
          };
        };
      };
  };

  roles.default = {
    perInstance =
      {
        meta,
        roles,
        ...
      }:
      let
        serverNames = lib.attrNames (roles.server.machines or { });
        servers = map (serverName: {
          host = "${roles.server.machines.${serverName}.settings.subdomain}.${meta.domain}";

          pubkey = clanLib.getPublicValue {
            flake = directory;
            machine = serverName;
            generator = "harmonia";
            file = "key.pub";
          };
        }) serverNames;
      in
      {
        nixosModule = {
          nix.settings = {
            substituters = map (server: "https://${server.host}") servers;
            trusted-public-keys = map (server: server.pubkey) servers;
          };
        };
      };
  };
}
