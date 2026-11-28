{ self, ... }:
{
  perSystem =
    { lib, system, ... }:
    {
      _module.args.pkgs = import self.inputs.nixpkgs {
        inherit system;
        overlays = [
          self.inputs.llm-agents.overlays.shared-nixpkgs
        ];
        config = {
          allowUnfreePredicate =
            pkg:
            builtins.elem (lib.getName pkg) [
              "anytype"
              "anytype-heart"
              "aseprite"
              "beeper"
              "claude-code"
              "discord"
              "discord-unwrapped"
              "github-copilot-cli"
              "obsidian"
              "steam"
              "steam-unwrapped"
            ];
          permittedInsecurePackages = [
            # Private repositories are insecure: traffic between nodes is not encrypted and not authenticated.
            "radicle-node-1.10.3"
          ];
        };
      };
    };
}
