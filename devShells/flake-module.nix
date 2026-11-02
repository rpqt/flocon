{
  perSystem =
    {
      inputs',
      pkgs,
      ...
    }:
    {
      devShells.default = pkgs.mkShellNoCC {
        packages = [
          # Nix
          inputs'.clan-core.packages.clan-cli
          pkgs.flake-edit
          pkgs.nil
          pkgs.nixfmt

          # CI
          inputs'.nixbot.packages.nixbot-cli

          # Infra
          pkgs.awscli2
          pkgs.garage_2
          pkgs.opentofu
          pkgs.selfci
          pkgs.terraform-ls

          # VCS
          pkgs.difftastic
          pkgs.jjui
          pkgs.jujutsu
        ];

        NIXBOT_URL = "https://nixbot.rpqt.fr";
      };
    };
}
