{
  config,
  lib,
  pkgs,
  self ? null,
  ...
}:
let
  cfg = config.services.indexd;
  yamlFormat = pkgs.formats.yaml { };
  defaultSettings = {
    autoOpenWebUI = false;
    directory = cfg.dataDir;
  };
  configFile = yamlFormat.generate "indexd.yml" (lib.recursiveUpdate defaultSettings cfg.settings);
in
{
  options.services.indexd = {
    enable = lib.mkEnableOption "the indexd Sia network indexer";
    package = lib.mkOption {
      type = lib.types.package;
      default =
        if self == null then
          throw "services.indexd.package must be set when the module is used outside this flake"
        else
          self.packages.${pkgs.stdenv.hostPlatform.system}.indexd;
      defaultText = lib.literalExpression "self.packages.\${pkgs.stdenv.hostPlatform.system}.indexd";
      description = "The indexd package to use.";
    };

    instantSync = lib.mkEnableOption "indexd's experimental instant sync mode";

    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/indexd";
      description = "Directory in which indexd stores its persistent state and log file.";
    };

    settings = lib.mkOption {
      type = yamlFormat.type;
      default = { };
      description = ''
        Indexd configuration written to <filename>indexd.yml</filename>.
        Secrets must be supplied through systemd credentials, not this option.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.indexd = { };
    users.users.indexd = {
      isSystemUser = true;
      group = "indexd";
      home = cfg.dataDir;
      createHome = true;
    };

    systemd.services.indexd = {
      description = "Sia network indexer";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      environment = {
        INDEXD_CONFIG_FILE = configFile;
        INDEXD_DATA_DIR = cfg.dataDir;
      };

      serviceConfig = {
        ExecStart = "${cfg.package}/bin/indexd${lib.optionalString cfg.instantSync " -instant"}";
        User = "indexd";
        Group = "indexd";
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
