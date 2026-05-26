{ self, ... }:
{
  imports = with self.homeModules; [
    chat
    common
    desktop
    dev
    gamedev
    helix
    mail
    minecraft
    desktop
    niri
    vicinae
  ];
}
