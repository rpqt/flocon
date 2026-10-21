{ self, lib, ... }:
{
  _class = "clan.service";
  manifest.name = "indexd";
  manifest.description = "Sia network indexer";
  manifest.exports.out = [ "endpoints" ];

  roles.default.interface.options = {
    adminSubdomain = lib.mkOption {
      type = lib.types.str;
      default = "indexd";
      description = "Subdomain exposing the password-protected indexd admin API.";
    };
    applicationSubdomain = lib.mkOption {
      type = lib.types.str;
      default = "indexd-app";
      description = "Subdomain exposing the public indexd application API.";
    };
  };

  roles.default.perInstance =
    {
      instanceName,
      meta,
      mkExports,
      settings,
      ...
    }:
    let
      adminHost = "${settings.adminSubdomain}.${meta.domain}";
      applicationHost = "${settings.applicationSubdomain}.${meta.domain}";
    in
    {
      exports = mkExports {
        endpoints.hosts = [
          adminHost
          applicationHost
        ];
      };

      nixosModule = { config, pkgs, ... }: {
        imports = [ self.nixosModules.indexd ];

        services.indexd = {
          enable = true;
          instantSync = true;
          settings = {
            adminAPI.address = "127.0.0.1:9980";
            applicationAPI = {
              address = "127.0.0.1:9982";
              advertiseURL = "https://${applicationHost}";
            };
            database = {
              host = "/run/postgresql";
              user = "indexd";
              database = "indexd";
              sslmode = "disable";
            };
          };
        };

        services.nginx.virtualHosts = {
          ${adminHost} = {
            forceSSL = true;
            locations."/".proxyPass = "http://127.0.0.1:9980";
          };
          ${applicationHost} = {
            forceSSL = true;
            locations."/".proxyPass = "http://127.0.0.1:9982";
            locations."/".recommendedProxySettings = true;
          };
        };

        # indexd requires PostgreSQL 18
        services.postgresql.package = pkgs.postgresql_18;

        clan.core.postgresql = {
          enable = true;
          users.indexd = { };
          databases.indexd = {
            create.options.OWNER = "indexd";
            restore.stopOnRestore = [ "indexd" ];
          };
        };

        systemd.services.postgresql.postStart = lib.mkAfter ''
          psql --port=${toString config.services.postgresql.settings.port} -d postgres \
            -c 'ALTER DATABASE "indexd" OWNER TO "indexd";'
          psql --port=${toString config.services.postgresql.settings.port} -d indexd \
            -c 'ALTER SCHEMA public OWNER TO "indexd";'
        '';

        systemd.services.indexd = {
          requires = [ "postgresql.service" ];
          after = [ "postgresql.service" ];
        };

        systemd.services.indexd.serviceConfig = {
          LoadCredential = [
            "recovery_phrase:${
              config.clan.core.vars.generators."indexd-${instanceName}".files.recovery-phrase.path
            }"
            "admin_password:${
              config.clan.core.vars.generators."indexd-${instanceName}".files.admin-password.path
            }"
          ];
          Environment = [
            "INDEXD_RECOVERY_PHRASE_FILE=%d/recovery_phrase"
            "INDEXD_ADMIN_PASSWORD_FILE=%d/admin_password"
          ];
        };

        clan.core.vars.generators."indexd-${instanceName}" = {
          prompts.recovery-phrase = {
            description = "Leave empty to generate an indexd wallet recovery phrase automatically";
            type = "hidden";
            persist = true;
          };
          prompts.admin-password = {
            description = "Leave empty to generate a password automatically";
            type = "hidden";
            persist = true;
          };
          runtimeInputs = [
            pkgs.coreutils
            pkgs.gnused
            pkgs.xkcdpass
          ];
          script = ''
            if [[ -s "$prompts"/recovery-phrase ]]; then
              cat "$prompts"/recovery-phrase > "$out"/recovery-phrase
            else
              ${config.services.indexd.package}/bin/indexd seed \
                | sed -n 's/^Recovery Phrase: //p' > "$out"/recovery-phrase
            fi

            prompt_value="$(cat "$prompts"/admin-password)"
            if [[ -n "''${prompt_value-}" ]]; then
              printf %s "$prompt_value" > "$out"/admin-password
            else
              xkcdpass --numwords 6 --delimiter - --count 1 > "$out"/admin-password
            fi
          '';
          files.recovery-phrase.owner = "indexd";
          files.admin-password.owner = "indexd";
        };
      };
    };
}
