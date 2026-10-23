{ config, pkgs, ... }:
let
  generator = config.clan.core.vars.generators.renovate;
in
{
  imports = [
    ./vars/forgejo-renovate-token.nix
  ];

  services.renovate = {
    enable = true;
    schedule = "hourly";

    credentials = {
      RENOVATE_TOKEN = config.clan.core.vars.generators.forgejo-renovate-token.files.token.path;
      # Used to fetch changelogs and avoid github.com rate limits
      RENOVATE_GITHUB_COM_TOKEN = generator.files.github-token.path;
    };

    runtimePackages = [
      config.nix.package
    ];

    environment = {
      NIX_CONFIG = "extra-experimental-features = nix-command flakes pipe-operators";
    };

    settings = {
      platform = "forgejo";
      endpoint = "https://git.rpqt.fr";
      gitAuthor = "Renovate <renovate@rpqt.fr>";
      autodiscover = true;
      onboarding = true;
      nix.enabled = true;
      lockFileMaintenance.enabled = true;
    };
  };

  clan.core.vars.generators.renovate = {
    prompts.github-token = {
      description = "GitHub personal access token (read-only, public repos)";
      type = "hidden";
      persist = true;
    };
  };
}
