{ self, lib, ... }:
{
  _class = "clan.service";
  manifest.name = "s3d";
  manifest.description = "S3-compatible gateway for the Sia network";
  manifest.readme = builtins.readFile ./README.md;
  manifest.exports.out = [ "endpoints" ];

  roles.default.description = "Machine hosting the s3d S3 gateway";

  roles.default.interface.options = {
    indexerURL = lib.mkOption {
      type = lib.types.str;
      default = "https://sia.storage";
      description = ''
        Sia indexer URL used by s3d login when registering this instance.
        Existing registrations keep the indexer URL stored in the database.
      '';
    };
    s3Subdomain = lib.mkOption {
      type = lib.types.str;
      default = "s3";
      description = "Subdomain exposing the S3 API.";
    };
    adminSubdomain = lib.mkOption {
      type = lib.types.str;
      default = "s3d";
      description = "Subdomain exposing the password-protected s3d admin API.";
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
      s3Host = "${settings.s3Subdomain}.${meta.domain}";
      adminHost = "${settings.adminSubdomain}.${meta.domain}";
    in
    {
      exports = mkExports {
        endpoints.hosts = [
          s3Host
          adminHost
        ];
      };

      nixosModule = { config, pkgs, ... }: {
        imports = [
          (lib.modules.importApply ../../nixosModules/s3d.nix {
            s3d = self.packages.${pkgs.stdenv.hostPlatform.system}.s3d;
          })
        ];

        services.s3d = {
          enable = true;
          settings = {
            indexerURL = settings.indexerURL;
            apiAddress = "127.0.0.1:8000";
            adminAddress = "127.0.0.1:8001";
          };
        };

        services.nginx.appendHttpConfig = ''
          map $http_host $s3d_host {
            default "";
            ~*^${lib.escapeRegex s3Host}(:[0-9]+)?$ $http_host;
          }
        '';

        services.nginx.virtualHosts = {
          ${s3Host} = {
            forceSSL = true;
            locations."/".proxyPass = "http://127.0.0.1:8000";
            locations."/".recommendedProxySettings = false;
            # Preserve the signed Host header, including its port, only after
            # validating it against this endpoint's hostname.
            locations."/".extraConfig = ''
              if ($s3d_host = "") { return 400; }
              proxy_set_header Host $s3d_host;
              client_max_body_size 0;
            '';
          };
          ${adminHost} = {
            forceSSL = true;
            locations."/".proxyPass = "http://127.0.0.1:8001";
          };
        };

        systemd.services.s3d.serviceConfig = {
          LoadCredential = [
            "admin_password:${config.clan.core.vars.generators."s3d-${instanceName}".files.admin-password.path}"
          ];
          Environment = [
            "S3D_ADMIN_PASSWORD_FILE=%d/admin_password"
          ];
        };

        clan.core.vars.generators."s3d-${instanceName}" = {
          prompts.admin-password = {
            description = "Leave empty to generate a password automatically";
            type = "hidden";
            persist = true;
          };
          runtimeInputs = [
            pkgs.coreutils
            pkgs.xkcdpass
          ];
          script = ''
            prompt_value="$(cat "$prompts"/admin-password)"
            if [[ -n "''${prompt_value-}" ]]; then
              printf %s "$prompt_value" > "$out"/admin-password
            else
              xkcdpass --numwords 6 --delimiter - --count 1 > "$out"/admin-password
            fi
          '';
          files.admin-password.owner = "s3d";
        };
      };
    };
}
