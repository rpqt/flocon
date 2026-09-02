{
  clan.inventory.instances = {
    punchcard = {
      module.input = "clan-community";
      module.name = "punchcard";
      roles.default.machines.renoir.settings = {
        publicHost = "punchcard.val";
        oidcIssuerUrl = "https://auth.rpqt.fr";
      };
    };
  };
}
