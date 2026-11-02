{
  self,
  pkgs,
  config,
  ...
}:
{
  imports = [ self.inputs.dms-plugin-registry.nixosModules.default ];

  programs.niri.enable = true;

  environment.systemPackages = with pkgs; [
    pavucontrol
    playerctl
    xwayland-satellite
  ];

  services.gnome.gnome-keyring.enable = true;

  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  programs.dux-shell = {
    enable = true;
    plugins = {
      dankHooks.enable = true;
      dankKDEConnect.enable = true;
    };
  };

  programs.dux-calendar.enable = true;

  programs.dux-files = {
    enable = true;
    portal.enable = true;
  };

  xdg.portal.config.common."org.freedesktop.impl.portal.FileChooser" = [ "dfiles" ];

  services.udisks2.enable = true;
  services.gvfs.enable = true;
}
