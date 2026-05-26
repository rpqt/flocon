{ inputs, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      jail = inputs.jail-nix.lib.init pkgs;
    in
    {
      packages.jailed-claude-code = jail "jailed-claude-code" pkgs.claude-code (
        with jail.combinators;
        [
          network
          time-zone
          no-new-session
          mount-cwd

          (readwrite (noescape "~/.claude"))
          (readwrite (noescape "~/.claude.json"))

          (readwrite (noescape "/nix/var/nix/daemon-socket"))
          (readonly (noescape "/nix"))
          (readonly (noescape "/etc/nix/nix.conf"))

          (add-pkg-deps (
            with pkgs;
            [
              curl
              wget
              jq
              git
              which
              ripgrep
              gnugrep
              gawk
              ps
              findutils
              gzip
              unzip
              gnutar
              diffutils
              fish
              bash
              nix
            ]
          ))
        ]
      );
    };
}
