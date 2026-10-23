{ pkgs, self, ... }:
{
  imports = [
    self.nixosModules.atuin-config
    self.nixosModules.desktop
    self.nixosModules.niri
    self.nixosModules.nix-defaults
    self.nixosModules.steam
    self.nixosModules.support-clan-container-tests
    ../haze/syncthing.nix

    self.inputs.home-manager.nixosModules.home-manager
    {
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.users.rpqt = ../haze/home.nix;
      home-manager.extraSpecialArgs = {
        inherit self;
      };
    }
  ];

  boot.loader.grub.configurationLimit = 10;

  time.timeZone = "Europe/Paris";

  environment.systemPackages = [
    pkgs.llama-cpp-rocm
  ];
}
