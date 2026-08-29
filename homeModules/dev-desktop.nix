{
  self,
  pkgs,
  ...
}:
{
  home.packages = [
    self.inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.t3code-desktop
  ];
}
