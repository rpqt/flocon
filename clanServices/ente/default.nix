{ ... }:
let
  # Settings of the first machine of a role, or null if the role is empty
  firstSettings =
    role:
    let
      machines = builtins.attrValues (role.machines or { });
    in
    if machines == [ ] then null else (builtins.head machines).settings;

  webHosts = domain: web: {
    photos = "${web.photosSubdomain}.${domain}";
    accounts = "${web.accountsSubdomain}.${domain}";
    albums = "${web.albumsSubdomain}.${domain}";
    cast = "${web.castSubdomain}.${domain}";
  };
in
{
  _class = "clan.service";
  manifest.name = "ente";
  manifest.description = "End-to-end encrypted photo storage";
  manifest.readme = builtins.readFile ./README.md;
  manifest.exports.out = [ "endpoints" ];

  roles.api.description = "Machine hosting museum, the Ente API server";

  roles.api.interface =
    { lib, ... }:
    {
      options = {
        subdomain = lib.mkOption {
          type = lib.types.str;
          default = "api.ente";
          description = "Subdomain exposing the museum API.";
        };
        s3 = {
          endpoint = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "https://s3.example.com";
            description = ''
              S3 endpoint URL of the bucket storing the encrypted files.
              When null, no object storage is configured and uploads fail.
            '';
          };
          bucket = lib.mkOption {
            type = lib.types.str;
            default = "ente";
            description = "S3 bucket storing the encrypted files.";
          };
          region = lib.mkOption {
            type = lib.types.str;
            default = "us-east-1";
            description = "S3 region of the bucket.";
          };
          usePathStyleURLs = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Use path-style URLs instead of virtual-hosted-style URLs.";
          };
        };
        disableRegistration = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Prevent new users from signing up.";
        };
      };
    };

  roles.api.perInstance =
    {
      instanceName,
      meta,
      mkExports,
      roles,
      settings,
      ...
    }:
    let
      host = "${settings.subdomain}.${meta.domain}";
      generator = "ente-${instanceName}";
      useS3 = settings.s3.endpoint != null;
      web = firstSettings roles.web;
    in
    {
      exports = mkExports {
        endpoints.hosts = [ host ];
      };

      nixosModule =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          files = config.clan.core.vars.generators.${generator}.files;
          webHost = webHosts meta.domain web;
        in
        {
          services.ente.api = {
            enable = true;
            enableLocalDB = true;
            nginx.enable = true;
            domain = host;
            settings = lib.mkMerge [
              {
                # museum panics at startup without an s3 section
                s3 = {
                  use_path_style_urls = settings.s3.usePathStyleURLs;
                  # Museum's default hot storage bucket key
                  b2-eu-cen = lib.mkIf useS3 {
                    inherit (settings.s3) endpoint bucket region;
                    key._secret = files.s3-access-key-id.path;
                    secret._secret = files.s3-secret-access-key.path;
                  };
                };
                key = {
                  encryption._secret = files.encryption-key.path;
                  hash._secret = files.hash-key.path;
                };
                jwt.secret._secret = files.jwt-secret.path;
                internal.disable-registration = settings.disableRegistration;
                # Required by museum
                webauthn = {
                  rpid = lib.mkDefault host;
                  rporigins = lib.mkDefault [ "https://${host}" ];
                };
              }
              # Defaults so the web role can live on another machine
              (lib.mkIf (web != null) {
                apps = {
                  accounts = lib.mkDefault "https://${webHost.accounts}";
                  cast = lib.mkDefault "https://${webHost.cast}";
                  public-albums = lib.mkDefault "https://${webHost.albums}";
                };
                webauthn = {
                  rpid = lib.mkOverride 900 webHost.accounts;
                  rporigins = lib.mkOverride 900 [ "https://${webHost.accounts}" ];
                };
              })
            ];
          };

          services.nginx.virtualHosts.${host}.forceSSL = true;

          # The ente role is created by postgresql-setup, not postgresql
          systemd.services.ente = {
            requires = [ "postgresql-setup.service" ];
            after = [ "postgresql-setup.service" ];
          };

          clan.core.postgresql = {
            enable = true;
            databases.ente = {
              # Created by services.ente.api.enableLocalDB
              create.enable = false;
              restore.stopOnRestore = [ "ente" ];
            };
          };

          clan.core.state.ente.folders = [ "/var/lib/ente" ];

          clan.core.vars.generators.${generator} = lib.mkMerge [
            {
              files.encryption-key.owner = "ente";
              files.hash-key.owner = "ente";
              files.jwt-secret.owner = "ente";
              runtimeInputs = [ pkgs.coreutils ];
              # Same encodings as upstream's tools/gen-random-keys
              script = ''
                head -c 32 /dev/urandom | base64 -w0 > "$out"/encryption-key
                head -c 64 /dev/urandom | base64 -w0 > "$out"/hash-key
                head -c 32 /dev/urandom | base64 -w0 | tr '+/' '-_' > "$out"/jwt-secret
              '';
            }
            (lib.mkIf useS3 {
              prompts.s3-access-key-id = {
                description = "S3 access key ID for the Ente bucket";
                persist = true;
              };
              prompts.s3-secret-access-key = {
                description = "S3 secret access key for the Ente bucket";
                type = "hidden";
                persist = true;
              };
              files.s3-access-key-id.owner = "ente";
              files.s3-secret-access-key.owner = "ente";
            })
          ];
        };
    };

  roles.web.description = "Machine serving the Ente web apps (photos, accounts, albums, cast)";

  roles.web.interface =
    { lib, ... }:
    {
      options = {
        photosSubdomain = lib.mkOption {
          type = lib.types.str;
          default = "photos.ente";
          description = "Subdomain serving the photos web app.";
        };
        accountsSubdomain = lib.mkOption {
          type = lib.types.str;
          default = "accounts.ente";
          description = "Subdomain serving the accounts web app (passkeys).";
        };
        albumsSubdomain = lib.mkOption {
          type = lib.types.str;
          default = "albums.ente";
          description = "Subdomain serving shared public albums.";
        };
        castSubdomain = lib.mkOption {
          type = lib.types.str;
          default = "cast.ente";
          description = "Subdomain serving the cast web app.";
        };
      };
    };

  roles.web.perInstance =
    {
      meta,
      mkExports,
      roles,
      settings,
      ...
    }:
    let
      api = firstSettings roles.api;
      hosts = webHosts meta.domain settings;
    in
    {
      exports = mkExports {
        endpoints.hosts = builtins.attrValues hosts;
      };

      nixosModule = {
        assertions = [
          {
            assertion = api != null;
            message = "ente: the web role requires a machine with the api role";
          }
        ];

        services.ente.web = {
          enable = true;
          domains = hosts // {
            api = if api == null then "" else "${api.subdomain}.${meta.domain}";
          };
        };
      };
    };
}
