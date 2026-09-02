{ self, pkgs, ... }:
{
  nix.package = self.inputs.repkgs.packages.${pkgs.system}.nix;
  nix.settings = {
    experimental-features = [
      "nix-command"
      "ca-derivations"
      "dynamic-derivations"
      "recursive-nix"
    ];
    system-features = [
      "builder-rpc-v0"
      "big-parallel"
      "kvm"
      "nixos-test"
      "benchmark"
    ];
  };
}
