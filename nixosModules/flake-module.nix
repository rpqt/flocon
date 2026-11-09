{ lib, self, ... }:
{
  flake.nixosModules =
    (
      (builtins.readDir ./.)
      |> lib.filterAttrs (path: type: type == "regular" && (lib.hasSuffix ".nix" path))
      |> lib.mapAttrs' (
        path: _: {
          name = lib.removeSuffix ".nix" path;
          value = {
            imports = [ ./${path} ];
          };
        }
      )
    )
    // {
      s3d = { pkgs, ... }: {
        imports = [
          (lib.modules.importApply ./s3d.nix {
            s3d = self.packages.${pkgs.stdenv.hostPlatform.system}.s3d;
          })
        ];
      };

      server.imports = [
        ./motd.nix
      ];

      common.imports = [
        ./vars-secrets-before-networkd.nix
        {
          users.mutableUsers = lib.mkDefault false;
          services.userborn.enable = lib.mkDefault true;
        }
      ];
    };
}
