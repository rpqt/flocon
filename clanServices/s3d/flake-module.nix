{ self, lib, ... }:
let
  module = ./default.nix;
  serviceModule = lib.modules.importApply module { inherit self lib; };
in
{
  clan.modules."@rpqt/s3d" = serviceModule;

  perSystem = { ... }: {
    clan.nixosTests.s3d = {
      imports = [ ./tests/vm/default.nix ];

      clan.modules."@rpqt/s3d" = serviceModule;
    };
  };
}
