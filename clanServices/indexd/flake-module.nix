{ self, lib, ... }:
{
  clan.modules."@rpqt/indexd" = lib.modules.importApply ./default.nix { inherit self lib; };
}
