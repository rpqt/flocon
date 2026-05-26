{ self, ... }: {
  clan.inventory.instances."garage" = {
    module.input = "clan-core";
    module.name = "garage";
    roles.default.tags.garage = { };
    roles.default.extraModules = [ self.nixosModules.garage ];
  };
}
