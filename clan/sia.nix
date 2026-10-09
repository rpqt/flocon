{
  clan.inventory.instances.walletd = {
    module.input = "self";
    module.name = "@rpqt/walletd";
    roles.default.machines.haze = { };
    roles.default.machines.verso = { };
    roles.default.extraModules = [
      {
        services.walletd.settings.checkpoint = "530000::0000000000000000abb98e3b587fba3a0c4e723ac1e078e9d6a4d13d1d131a2c";
      }
    ];
  };

  clan.inventory.instances.indexd = {
    module.input = "self";
    module.name = "@rpqt/indexd";
    roles.default.machines.renoir = { };
  };

  clan.inventory.instances.s3d = {
    module.input = "self";
    module.name = "@rpqt/s3d";
    roles.default.machines.renoir.settings = {
      indexerURL = "https://indexd-app.val";
      s3Subdomain = "s3d";
      adminSubdomain = "s3d-admin";
    };
  };
}
