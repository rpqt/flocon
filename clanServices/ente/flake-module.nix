{ lib, ... }:
let
  module = ./default.nix;
  serviceModule = lib.modules.importApply module { };
in
{
  clan.modules."@rpqt/ente" = serviceModule;

  perSystem = { ... }: {
    clan.nixosTests.ente = {
      imports = [ ./tests/vm/default.nix ];

      clan.modules."@rpqt/ente" = serviceModule;
    };
  };
}
