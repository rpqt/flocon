{
  clan.inventory.instances.nixbot = {
    module.input = "self";
    module.name = "@rpqt/nixbot";

    roles.default.machines.verbena.settings = {
      oidcDomain = "auth.rpqt.fr";
      domain = "nixbot.rpqt.fr";
      admins = [ "oidc:auth.rpqt.fr:rpqt" ];
    };

    roles.default.extraModules = [
      {
        services.nixbot = {
          buildSystems = [ ]; # Don't build, defer to remote builders
          evalWorkerCount = 2;
          evalMaxMemorySize = 2096; # per-worker memory limit in MiB
        };
      }
    ];
  };

  clan.inventory.instances.tribuchet = {
    module.input = "self";
    module.name = "tribuchet";
    roles.hub.machines."verbena".settings = {
      host = "verbena.val";
    };
    roles.worker.machines = {
      renoir = { };
    };
  };

  clan.inventory.instances.harmonia = {
    module.input = "self";
    module.name = "@rpqt/harmonia";
    roles.server.machines."renoir" = { };
    roles.default.tags = [ "desktop" ];
  };

  clan.inventory.instances."trusted-nix-caches" = {
    module.input = "clan-core";
    module.name = "trusted-nix-caches";
    roles.default.tags.all = { };
  };
}
