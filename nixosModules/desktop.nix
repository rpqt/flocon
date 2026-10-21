{ self, pkgs, ... }:
{
  imports = [
    self.nixosModules.chat
  ];

  environment.systemPackages = [
    pkgs.mpv # video player
    pkgs.amberol # music player
    pkgs.alacritty
    pkgs.ente-desktop
    pkgs.ghostty
    pkgs.gimp
    pkgs.nautilus
    pkgs.loupe
    pkgs.evince
    # self.inputs.helix-notes.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  fonts.packages = [
    pkgs.inter
  ];

  programs.firefox = {
    enable = true;
    languagePacks = [ "fr" ];
  };

  programs.thunderbird.enable = true;

  programs.nautilus-open-any-terminal = {
    enable = true;
    terminal = "ghostty";
  };

  # services.yubikey-agent.enable = true;
  programs.gnupg.agent.pinentryPackage = pkgs.pinentry-gnome3;

  services.pcscd.enable = true;

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  hardware.bluetooth.enable = true;

  services.displayManager = {
    dms-greeter = {
      enable = true;
      compositor.name = "niri";
      configHome = "/home/rpqt";
    };
  };

  # Display manager keyboard layout
  services.xserver = {
    enable = true;
    xkb.layout = "fr";
  };

  programs.kdeconnect.enable = true;

  networking.networkmanager = {
    enable = true;
  };
}
