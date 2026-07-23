{ self, lib, ... }:
{
  clan.modules."@rpqt/actual" = lib.modules.importApply ./default.nix { inherit self; };
}
