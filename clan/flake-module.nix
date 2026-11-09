{
  self,
  lib,
  withSystem,
  ...
}:
{
  imports = [
    ./actual.nix
    ./auth.nix
    ./backups.nix
    ./build.nix
    ./ente.nix
    ./garage.nix
    ./home-assistant.nix
    ./machines.nix
    ./monitoring.nix
    ./network.nix
    # ./punchcard.nix
    ./sia.nix
    ./sshd.nix
    ./syncthing.nix
    ./users.nix
    ./vaultwarden.nix
    ./wakeonlan.nix
  ];

  clan.meta.name = "blossom";
  clan.meta.domain = "val";

  clan.secrets.age.plugins = [
    "age-plugin-yubikey"
  ];

  clan.inventory.instances.common-config = {
    module = {
      input = "clan-core";
      name = "importer";
    };
    roles.default.tags.all = { };
    roles.default.extraModules = [
      self.nixosModules.common
      self.nixosModules.trusted-nix-caches
      (
        { config, ... }:
        {
          nixpkgs.pkgs = withSystem config.nixpkgs.hostPlatform.system ({ pkgs, ... }: pkgs);
        }
      )
    ];
  };

  clan.inventory.instances.server-config = {
    module = {
      input = "clan-core";
      name = "importer";
    };
    roles.default.tags.server = { };
    roles.default.extraModules = [
      {
        nix.gc.automatic = lib.mkDefault true;
        nix.gc.dates = lib.mkDefault "Mon 3:15";
        nix.gc.randomizedDelaySec = lib.mkDefault "30min";
        nix.gc.options = lib.mkDefault "--delete-older-than 30d";
      }
    ];
  };

  # clan.inventory.instances.firefox-syncserver = {
  # module.input = "self";
  # module.name = "@rpqt/firefox-syncserver";
  # roles.server.machines.renoir = { };
  # };

  clan.inventory.instances.webapps = {
    module.input = "clan-community";
    module.name = "webapps";
    roles.default.tags = [ "desktop" ];
  };
}
