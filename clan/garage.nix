{ self, ... }: {
  clan.inventory.instances."garage" = {
    module.input = "self";
    module.name = "garage";
    roles.default.tags.garage = { };
    roles.default.extraModules = [ self.nixosModules.garage ];
    roles.proxy.machines = {
      verbena = { };
    };
  };
}
