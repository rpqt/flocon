{ pkgs, ... }:
{
  # for flakes
  environment.systemPackages = [ pkgs.git ];

  nix.settings = {
    auto-optimise-store = true;
    builders-use-substitutes = true;
    experimental-features = [
      "nix-command"
      "flakes"
      "pipe-operators"
    ];

    trusted-users = [
      "root"
      "@wheel"
    ];
  };

  nixpkgs.config.permittedInsecurePackages = [
    # Private repositories are insecure: traffic between nodes is not encrypted and not authenticated.
    "radicle-node-1.10.3"
  ];
}
