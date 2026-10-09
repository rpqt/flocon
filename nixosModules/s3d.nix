{ s3d }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.s3d;
  yamlFormat = pkgs.formats.yaml { };
  defaultSettings = {
    directory = cfg.dataDir;
  };
  configFile = yamlFormat.generate "s3d.yml" (lib.recursiveUpdate defaultSettings cfg.settings);
in
{
  options.services.s3d = {
    enable = lib.mkEnableOption "the s3d Sia S3 gateway";
    package = lib.mkOption {
      type = lib.types.package;
      default = s3d;
      defaultText = lib.literalExpression "s3d";
      description = "The s3d package to use.";
    };

    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/s3d";
      description = "Directory in which s3d stores its persistent state and log file.";
    };

    settings = lib.mkOption {
      type = yamlFormat.type;
      default = { };
      description = ''
        s3d configuration written to <filename>s3d.yml</filename>.
        Secrets must be supplied through systemd credentials, not this option.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.s3d = { };
    users.users.s3d = {
      isSystemUser = true;
      group = "s3d";
      home = cfg.dataDir;
      createHome = true;
    };

    systemd.services.s3d = {
      description = "Sia S3 gateway";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      environment = {
        S3D_CONFIG_FILE = configFile;
        S3D_DATA_DIR = cfg.dataDir;
      };

      serviceConfig = {
        ExecStart = "${cfg.package}/bin/s3d";
        User = "s3d";
        Group = "s3d";
        Restart = "on-failure";
        RestartSec = "5s";
        UMask = "0077";

        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ReadWritePaths = [ cfg.dataDir ];
      };
    };
  };
}
