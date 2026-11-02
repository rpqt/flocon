{
  self,
  pkgs,
  ...
}:
{
  home.packages = with (self.inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}); [
    t3code-desktop
  ];
}
