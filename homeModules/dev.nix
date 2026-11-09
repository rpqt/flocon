{
  self,
  config,
  pkgs,
  system,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
in
{
  imports = [
    ./cli.nix
    ./helix.nix
    self.homeModules.dotfiles
    self.inputs.direnv-instant.homeModules.direnv-instant
    self.homeModules.atuin-config
  ];

  home.packages = with pkgs; [
    delta
    hut
    jujutsu
    nix-output-monitor
    python3
    # radicle-desktop
    # radicle-node
    # radicle-tui
    typescript-language-server
    nil # Nix language server
    nixd
    nixfmt
    nixpkgs-review

    self.inputs.llm-agents.packages.${system}.omp

    self.packages.${system}.jailed-claude-code
    self.packages.${system}.jailed-copilot
    self.packages.${system}.jailed-opencode2
  ];

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  programs.direnv-instant.enable = true;

  xdg.configFile."direnv/direnv.toml".source = "${config.dotfiles.path}/.config/direnv/direnv.toml";

  programs.gh.enable = true;

  xdg.configFile."hut/config".source = "${config.dotfiles.path}/.config/hut/config";
  home.file.".ssh/config".source = "${config.dotfiles.path}/.ssh/config";
}
