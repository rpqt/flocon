{
  config,
  lib,
  pkgs,
  self ? null,
  ...
}:
let
  cfg = config.services.walletd;
  yamlFormat = pkgs.formats.yaml { };
  defaultSettings = {
    autoOpenWebUI = false;
    directory = cfg.dataDir;
  };
  configFile = yamlFormat.generate "walletd.yml" (lib.recursiveUpdate defaultSettings cfg.settings);
in
{
  options.services.walletd = {
    enable = lib.mkEnableOption "the walletd Sia wallet service";

    package = lib.mkOption {
      type = lib.types.package;
      default =
        if self == null then
          throw "services.walletd.package must be set when the module is used outside this flake"
        else
          self.packages.${pkgs.stdenv.hostPlatform.system}.walletd;
      defaultText = lib.literalExpression "self.packages.\${pkgs.stdenv.hostPlatform.system}.walletd";
      description = "The walletd package to use.";
    };

    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/walletd";
      description = "Directory in which walletd stores its persistent state and log file.";
    };

    settings = lib.mkOption {
      type = yamlFormat.type;
      default = { };
      description = ''
        Walletd configuration written to <filename>walletd.yml</filename>.
        Secrets must be supplied through systemd credentials, not this option.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.walletd = { };
    users.users.walletd = {
      isSystemUser = true;
      group = "walletd";
      home = cfg.dataDir;
      createHome = true;
    };

    systemd.services.walletd = {
      description = "Sia wallet service";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      environment = {
        WALLETD_CONFIG_FILE = configFile;
        WALLETD_DATA_DIR = cfg.dataDir;
      };

      serviceConfig = {
        ExecStart = "${cfg.package}/bin/walletd";
        User = "walletd";
        Group = "walletd";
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
