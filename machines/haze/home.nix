{ self, ... }:
{
  imports = with self.homeModules; [
    chat
    common
    desktop
    dev
    dev-desktop
    gamedev
    helix
    mail
    minecraft
    desktop
    niri
    vicinae
  ];
}
