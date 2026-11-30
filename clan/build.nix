{
  clan.inventory.instances.nixbot = {
    module.input = "self";
    module.name = "@rpqt/nixbot";

    roles.default.machines.renoir.settings = {
      oidcDomain = "auth.rpqt.fr";
      domain = "nixbot.rpqt.fr";
      clientId = "nixbot";
      admins = [
        "gitea:rpqt"
        "github:rpqt"
        "oidc:auth.rpqt.fr:rpqt"
      ];
      evalWorkerCount = 2;
      evalMaxMemorySize = 4096;
      buildConcurrency = 4;
      github = {
        enable = true;
        # Create at https://github.com/settings/apps/new, then set its ID here
        appId = null;
        userAllowlist = [ "rpqt" ];
        repoAllowlist = [
          "rpqt/flocon"
        ];
        topic = "build-with-nixbot";
      };
    };
    roles.proxy.machines.verbena = { };
  };

  clan.inventory.instances.tribuchet = {
    module.input = "self";
    module.name = "tribuchet";
    roles.hub.machines."renoir".settings = {
      host = "renoir.val";
    };
    roles.worker.machines = {
    };
  };

  clan.inventory.instances.harmonia = {
    module.input = "self";
    module.name = "harmonia";
    roles.server.machines."renoir" = { };
    roles.client.tags = [ "desktop" ];
  };

  clan.inventory.instances."trusted-nix-caches" = {
    module.input = "clan-core";
    module.name = "trusted-nix-caches";
    roles.default.tags.all = { };
  };
}
