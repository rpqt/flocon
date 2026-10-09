{ inputs, ... }:
{
  perSystem =
    {
      inputs',
      system,
      ...
    }:
    {
      packages.jailed-claude-code = inputs.jailed-agents.lib.${system}.makeJailedClaudeCode {
        pkg = inputs'.llm-agents.packages.claude-code;
        enableNix = true;
      };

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
