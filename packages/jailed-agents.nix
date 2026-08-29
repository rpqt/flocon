{ inputs, ... }:
{
  perSystem =
    {
      inputs',
      system,
      ...
    }:
    {
      packages.jailed-copilot = inputs.jailed-agents.lib.${system}.makeJailedAgent {
        name = "copilot";
        pkg = inputs'.llm-agents.packages.copilot-cli;
        configPaths = [
          "~/.copilot"
        ];
        enableNix = true;
        fwdEnv = [ "COLORTERM" ];
      };
    };
}
