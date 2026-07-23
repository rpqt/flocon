{ self, lib, ... }: {
  clan.modules."tribuchet" = lib.modules.importApply ./default.nix { inherit self; };
}
