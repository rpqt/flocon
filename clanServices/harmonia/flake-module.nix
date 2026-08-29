{ ... }:
let
  module = ./default.nix;
in
{
  clan.modules.harmonia = module;

  perSystem = { ... }: {
    clan.nixosTests.harmonia = {
      imports = [ ./tests/vm/default.nix ];

      clan.modules."harmonia" = module;
    };
  };
}
