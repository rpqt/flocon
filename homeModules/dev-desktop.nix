{
  self,
  pkgs,
  ...
}:
{
  home.packages =
    let
      llmPkgs = self.inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      t3code = llmPkgs.t3code.override {
        providerPackages = with self.packages.${pkgs.stdenv.hostPlatform.system}; [
          jailed-claude-code
          jailed-opencode2
        ];
      };
      t3code-desktop = llmPkgs.t3code-desktop.override { inherit t3code; };
    in
    [
      t3code-desktop
    ];
}
