{ self, lib, ... }:
{
  clan.modules."@rpqt/walletd" = lib.modules.importApply ./default.nix { inherit self lib; };
}
