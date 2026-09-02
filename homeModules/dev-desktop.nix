{
  self,
  pkgs,
  ...
}:
{
  home.packages = with (self.inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}); [
    hermes-agent
    hermes-desktop
    t3code-desktop
  ];
}
