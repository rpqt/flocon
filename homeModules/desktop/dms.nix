{
  config,
  self,
  pkgs,
  ...
}:
{
  imports = [
    self.homeModules.dotfiles
  ];

  home.packages = [
    self.inputs.dankcalendar.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  xdg.configFile."DankMaterialShell/plugin_settings.json".source =
    "${config.dotfiles.path}/.config/DankMaterialShell/plugin_settings.json";
}
