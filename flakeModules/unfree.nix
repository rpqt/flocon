{ self, ... }:
{
  perSystem = { lib, system, ... }: {
    _module.args.pkgs = import self.inputs.nixpkgs {
      inherit system;
      config.allowUnfreePredicate =
        pkg:
        builtins.elem (lib.getName pkg) [
          "claude-code"
          "github-copilot-cli"
          "obsidian"
        ];

      config.permittedInsecurePackages = [
        # Private repositories are insecure: traffic between nodes is not encrypted and not authenticated.
        "radicle-node-1.10.3"
      ];
    };
  };
}
