{
  lib,
  ...
}:
{
  _class = "clan.service";
  manifest.name = "clan-core/garage";
  manifest.description = "S3-compatible object store for small self-hosted geo-distributed deployments";
  manifest.categories = [ "System" ];
  manifest.readme = builtins.readFile ./README.md;
  manifest.exports.out = [ "endpoints" ];

  roles.default = {
    description = "Placeholder role to apply the garage service";

    interface.options = {
      s3_port = lib.mkOption {
        type = lib.types.port;
        default = 3900;
      };
      rpc_port = lib.mkOption {
        type = lib.types.port;
        default = 3901;
      };
      web_port = lib.mkOption {
        type = lib.types.port;
        default = 3902;
      };
      admin_port = lib.mkOption {
        type = lib.types.port;
        default = 3903;
      };
    };

    perInstance.nixosModule =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      {
        services.garage.enable = lib.mkDefault true;

        systemd.services.garage.serviceConfig = {
          LoadCredential = [
            "rpc_secret_path:${config.clan.core.vars.generators.garage-shared.files.rpc_secret.path}"
            "admin_token_path:${config.clan.core.vars.generators.garage.files.admin_token.path}"
            "metrics_token_path:${config.clan.core.vars.generators.garage.files.metrics_token.path}"
          ];
          Environment = [
            "GARAGE_ALLOW_WORLD_READABLE_SECRETS=true"
            "GARAGE_RPC_SECRET_FILE=%d/rpc_secret_path"
            "GARAGE_ADMIN_TOKEN_FILE=%d/admin_token_path"
            "GARAGE_METRICS_TOKEN_FILE=%d/metrics_token_path"
          ];
        };

        clan.core.vars.generators.garage = {
          files.admin_token = { };
          files.metrics_token = { };
          runtimeInputs = [
            pkgs.coreutils
            pkgs.openssl
          ];
          script = ''
            openssl rand -base64 -out "$out"/admin_token 32
            openssl rand -base64 -out "$out"/metrics_token 32
          '';
        };

        clan.core.vars.generators.garage-shared = {
          share = true;
          files.rpc_secret = { };
          runtimeInputs = [
            pkgs.coreutils
            pkgs.openssl
          ];
          script = ''
            openssl rand -hex -out "$out"/rpc_secret 32
          '';
        };

        clan.core.state.garage.folders = [ config.services.garage.settings.metadata_dir ];
      };
  };

  roles.proxy = {
    perInstance =
      {
        machine,
        meta,
        mkExports,
        roles,
        ...
      }:
      let
        s3_host = "s3.${meta.domain}";
        web_host = "garage.${meta.domain}";
      in
      {
        exports = mkExports {
          endpoints.hosts = [
            s3_host
            web_host
          ];
        };

        nixosModule =
          {
            config,
            ...
          }:
          {
            services.nginx.virtualHosts.${s3_host} = {
              forceSSL = true;
              locations."/" = {
                # TODO: handle the case of the proxy machine not running garage or not exposing it on 127.0.0.1
                proxyPass = "http://127.0.0.1:${toString roles.default.machines.${machine.name}.settings.s3_port}";
              };
            };

            services.nginx.virtualHosts.${web_host} = {
              forceSSL = true;
              locations."/" = {
                # TODO: handle the case of the proxy machine not running garage or not exposing it on 127.0.0.1
                proxyPass = "http://127.0.0.1:${toString roles.default.machines.${machine.name}.settings.web_port}";
              };
            };
          };
      };
  };
}
