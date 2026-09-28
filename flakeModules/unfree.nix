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
    };
  };
}
