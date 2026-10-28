{ self, ... }:
{
  imports = [
    self.nixosModules.atuin-config
    self.nixosModules.nix-defaults
    self.nixosModules.renovate
    # self.nixosModules.repkgs
    self.nixosModules.support-clan-container-tests
    ../haze/syncthing.nix

    {
      services.nginx = {
        enable = true;
        # recommendedProxySettings = true;
        # recommendedTlsSettings = true;
      };

      networking.firewall.interfaces."ygg".allowedTCPPorts = [
        80
        443
      ];
    }

    self.inputs.home-manager.nixosModules.home-manager
    {
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.users.rpqt = ./home.nix;
      home-manager.extraSpecialArgs = {
        inherit self;
      };
    }

    {
      security.acme.acceptTerms = true;
    }

    ({ config, pkgs, ... }: {
      services.nixbot.effects.perRepoSecretFiles = {
        "gitea:rpqt/corner" = config.clan.core.vars.generators."rpqt-website-s3".files."nixbot.json".path;
      };

      clan.core.vars.generators."rpqt-website-s3" = {
        prompts.access-key = {
          description = "S3 access key ID";
        };
        prompts.secret-key = {
          description = "S3 secret access key";
          type = "hidden";
        };
        files."nixbot.json" = { };
        runtimeInputs = [ pkgs.jq ];
        script = ''
          jq -n \
            --rawfile access_key "$prompts"/access-key \
            --rawfile secret_key "$prompts"/secret-key \
            '{ aws: { data: {
              aws_access_key_id: ($access_key | rtrimstr("\n")),
              aws_secret_access_key: ($secret_key | rtrimstr("\n"))
            } } }' > "$out"/nixbot.json
        '';
      };
    })
  ];

  users.users.rpqt.extraGroups = [ "dialout" ]; # Arduino

  time.timeZone = "Europe/Paris";
}
