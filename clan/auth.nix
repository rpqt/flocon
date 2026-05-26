{
  clan.inventory.instances.auth0 = {
    module.input = "clan-community";
    module.name = "authelia";

    roles.default.machines.verbena.settings = {
      publicHost = "auth.rpqt.fr";
      domain = "rpqt.fr";
    };
  };
}
