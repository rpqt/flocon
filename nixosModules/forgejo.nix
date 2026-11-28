{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.forgejo;
  renovateToken = config.clan.core.vars.generators.forgejo-renovate-token.files;
in
{
  imports = [
    ./vars/forgejo-renovate-token.nix
  ];

  services.forgejo = {
    enable = true;
    lfs.enable = true;

    settings = {
      # storage = {
      # };

      server = {
        ROOT_URL = "https://${cfg.settings.server.DOMAIN}";
        DOMAIN = "git.rpqt.fr";
        HTTP_PORT = 3001;
        LANDING_PAGE = "explore";
      };

      session.PROVIDER = "db";
      session.COOKIE_SECURE = true;

      service.DISABLE_REGISTRATION = true;

      # Create a repository by pushing to it
      repository.ENABLE_PUSH_CREATE_USER = true;

      "markup.djot" = {
        ENABLED = true;
        FILE_EXTENSIONS = ".dj,.djot";
        RENDER_COMMAND = "${pkgs.jotdown}/bin/jotdown";
      };
    };
  };

  systemd.services.forgejo.environment = {
    FORGEJO__storage__STORAGE_TYPE = "minio";
    FORGEJO__storage__MINIO_ENDPOINT = "localhost:3900";
    FORGEJO__storage__MINIO_BUCKET = "forgejo";
    FORGEJO__storage__MINIO_LOCATION = "garage";
    FORGEJO__storage__MINIO_USE_SSL = "false";
  };

  systemd.services.forgejo.serviceConfig = {
    LoadCredential = [
      "minio_access_key_id:${config.clan.core.vars.generators.forgejo-s3-storage.files.access-key-id.path}"
      "minio_secret_access_key:${config.clan.core.vars.generators.forgejo-s3-storage.files.access-key-secret.path}"
    ];
    Environment = [
      "FORGEJO__storage__MINIO_ACCESS_KEY_ID__FILE=%d/minio_access_key_id"
      "FORGEJO__storage__MINIO_SECRET_ACCESS_KEY__FILE=%d/minio_secret_access_key"
    ];
  };

  clan.core.vars.generators.forgejo-s3-storage = {
    prompts.access-key-id = {
      description = "s3 access key id";
      type = "line";
      persist = true;
    };
    prompts.access-key-secret = {
      description = "s3 access key secret";
      type = "hidden";
      persist = true;
    };
  };

  # Declaratively create the renovate user and import its pre-generated token
  systemd.services.forgejo-renovate-user = {
    description = "Provision the renovate Forgejo user";
    after = [ "forgejo.service" ];
    requires = [ "forgejo.service" ];
    wantedBy = [ "multi-user.target" ];
    restartTriggers = [ renovateToken.hash.value ];
    path = [
      cfg.package
      pkgs.coreutils
      pkgs.gawk
      pkgs.sqlite
    ];
    environment = {
      USER = cfg.user;
      HOME = cfg.stateDir;
      FORGEJO_WORK_DIR = cfg.stateDir;
      FORGEJO_CUSTOM = cfg.customDir;
    };
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = cfg.user;
      Group = cfg.group;
    };
    script = ''
      if ! forgejo admin user list | awk 'NR > 1 { print $2 }' | grep -qx renovate; then
        forgejo admin user create \
          --username renovate \
          --email renovate@rpqt.fr \
          --random-password \
          --must-change-password=false \
          > /dev/null # don't leak the random password in the journal
      fi

      # Replace any previous renovate token with the one from clan vars
      sqlite3 -bail ${cfg.database.path} <<'EOF'
      .timeout 10000
      BEGIN;
      DELETE FROM access_token
        WHERE name = 'renovate'
          AND uid = (SELECT id FROM user WHERE lower_name = 'renovate')
          AND token_hash != '${renovateToken.hash.value}';
      INSERT INTO access_token
        (uid, name, token_hash, token_salt, token_last_eight, scope,
         created_unix, updated_unix, resource_all_repos)
        SELECT id, 'renovate', '${renovateToken.hash.value}', '${renovateToken.salt.value}',
               '${renovateToken.last-eight.value}', 'write:repository,write:issue,read:user,read:organization',
               unixepoch(), unixepoch(), 1
        FROM user
        WHERE lower_name = 'renovate'
          AND NOT EXISTS (SELECT 1 FROM access_token WHERE token_hash = '${renovateToken.hash.value}');
      COMMIT;
      EOF
    '';
  };

  assertions = [
    {
      assertion = cfg.database.type == "sqlite3";
      message = "forgejo-renovate-user only knows how to import tokens into a sqlite3 database";
    }
  ];

  clan.core.state.forgejo.folders = [ config.services.forgejo.stateDir ];

  services.nginx.virtualHosts."git.rpqt.fr" = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://localhost:${toString (cfg.settings.server.HTTP_PORT)}";
    };
  };

  security.acme.certs."git.rpqt.fr" = {
    email = "admin@rpqt.fr";
  };
}
