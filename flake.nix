{
  description = "rpqt's Nix configs";

  outputs =
    inputs@{
      clan-core,
      flake-parts,
      self,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        clan-core.flakeModules.default
        clan-core.flakeModules.testModule
        inputs.home-manager.flakeModules.home-manager
        inputs.pkgs-by-name-for-flake-parts.flakeModule
        ./clan/flake-module.nix
        ./clanServices/flake-module.nix
        ./devShells/flake-module.nix
        ./homeModules/flake-module.nix
        ./infra/flake-module.nix
        ./nixosModules/flake-module.nix
        ./packages/flake-module.nix
        ./flakeModules/flake-module.nix
        ./flakeModules/treefmt.nix
      ];

      systems = [
        "x86_64-linux"
        # "aarch64-linux"
      ];

      perSystem =
        {
          self',
          lib,
          system,
          ...
        }:
        {
          pkgsDirectory = ./pkgs;

          checks =
            let
              nixosMachines =
                lib.mapAttrs' (name: config: lib.nameValuePair "nixos-${name}" config.config.system.build.toplevel)
                  (
                    (lib.filterAttrs (_: config: config.pkgs.stdenv.hostPlatform.system == system))
                      self.nixosConfigurations
                  );
              blacklistPackages = [
                "genepi-installer-sd-image"
              ];
              packages = lib.mapAttrs' (n: lib.nameValuePair "package-${n}") (
                lib.filterAttrs (n: _v: !(builtins.elem n blacklistPackages)) self'.packages
              );
              devShells = lib.mapAttrs' (n: lib.nameValuePair "devShell-${n}") self'.devShells;
              homeConfigurations = lib.mapAttrs' (
                name: config: lib.nameValuePair "home-manager-${name}" config.activation-script
              ) (self'.legacyPackages.homeConfigurations or { });
            in
            nixosMachines // packages // devShells // homeConfigurations;
        };
    };

  inputs = {
    buildbot-nix.url = "github:nix-community/buildbot-nix";
    buildbot-nix.inputs.nixpkgs.follows = "nixpkgs";
    buildbot-nix.inputs.treefmt-nix.follows = "treefmt-nix";

    clan-community.url = "https://git.clan.lol/clan/clan-community/archive/main.tar.gz";
    clan-community.inputs.clan-core.follows = "clan-core";
    clan-community.inputs.flake-parts.follows = "flake-parts";
    clan-community.inputs.treefmt-nix.follows = "treefmt-nix";

    clan-core.url = "git+https://git.clan.lol/clan/clan-core";
    clan-core.inputs.flake-parts.follows = "flake-parts";
    clan-core.inputs.nixpkgs.follows = "nixpkgs";
    clan-core.inputs.treefmt-nix.follows = "treefmt-nix";

    direnv-instant.url = "github:Mic92/direnv-instant";
    direnv-instant.inputs.flake-parts.follows = "flake-parts";
    direnv-instant.inputs.nixpkgs.follows = "nixpkgs";
    direnv-instant.inputs.treefmt-nix.follows = "treefmt-nix";

    dms-plugin-registry.url = "github:AvengeMedia/dms-plugin-registry";
    dms-plugin-registry.inputs.nixpkgs.follows = "nixpkgs";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    helix-notes.url = "gitlab:ArkHost/HelixNotes";
    helix-notes.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    jailed-agents.url = "github:andersonjoseph/jailed-agents";
    jailed-agents.inputs.jail-nix.follows = "jail-nix";
    jailed-agents.inputs.llm-agents.follows = "llm-agents";
    jailed-agents.inputs.nixpkgs.follows = "nixpkgs";

    jail-nix.url = "sourcehut:~alexdavid/jail.nix";

    lanzaboote.url = "github:nix-community/lanzaboote/v1.1.0";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";

    llm-agents.url = "github:numtide/llm-agents.nix";
    llm-agents.inputs.flake-parts.follows = "flake-parts";
    llm-agents.inputs.nixpkgs.follows = "nixpkgs";
    llm-agents.inputs.treefmt-nix.follows = "treefmt-nix";

    nixbot.url = "github:Mic92/nixbot";
    nixbot.inputs.nixpkgs.follows = "nixpkgs";
    nixbot.inputs.treefmt-nix.follows = "treefmt-nix";

    nix-grpc-store.url = "github:Mic92/nix-grpc-store";
    nix-grpc-store.inputs.nixpkgs.follows = "nixpkgs";
    nix-grpc-store.inputs.niks3.inputs.treefmt-nix.follows = "treefmt-nix";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixos-generators.inputs.nixpkgs.follows = "nixpkgs";
    nixos-generators.url = "github:nix-community/nixos-generators";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";

    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    outl.url = "github:outlmd/outl";
    outl.inputs.home-manager.follows = "home-manager";
    outl.inputs.nixpkgs.follows = "nixpkgs";

    pkgs-by-name-for-flake-parts.url = "github:drupol/pkgs-by-name-for-flake-parts";

    repkgs.url = "github:Mic92/repkgs";
    repkgs.inputs.nixpkgs.follows = "nixpkgs";

    srvos.url = "github:nix-community/srvos";
    srvos.inputs.nixpkgs.follows = "nixpkgs";

    terranix.url = "github:terranix/terranix";
    terranix.inputs.flake-parts.follows = "flake-parts";
    terranix.inputs.nixpkgs.follows = "nixpkgs";

    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";

    tribuchet.url = "github:Mic92/tribuchet";
    tribuchet.inputs.nixpkgs.follows = "nixpkgs";
    tribuchet.inputs.treefmt-nix.follows = "treefmt-nix";
  };
}
