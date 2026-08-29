{
  pkgs,
  ...
}:
{
  name = "harmonia";

  clan = {
    directory = ./.;
    test.useContainers = false;
    inventory = {
      # alice is the client and bob the server
      machines.alice = { };
      machines.bob = { };

      instances = {
        harmonia-test = {
          module.name = "harmonia";
          module.input = "self";
          roles.server.machines."bob".settings = {
            port = 5000;
          };
          roles.client.machines."alice" = { };
        };
      };
    };
  };

  nodes = {
    alice = {
      environment.systemPackages = [ pkgs.curl ];
      networking.extraHosts = ''
        192.168.1.2 bob.clan
      '';

    };

    bob = {
      networking.firewall.allowedTCPPorts = [ 5000 ];
    };
  };

  testScript =
    let
      trivialBuild = ''
        nix-build --expr '
          builtins.derivation {
            name = "hi";
            builder = "/bin/sh";
            args = [ "-c" "echo hi > $out" ];
            system = "${pkgs.stdenv.hostPlatform.system}";
          }
        ' 2>&1
      '';
    in
    ''
      start_all()

      # Check that harmonia is accessible from bob. This also starts the
      # service when the pinned NixOS module uses socket activation.
      bob.wait_until_succeeds("curl bob:5000/nix-cache-info")
      bob.wait_for_unit("harmonia")
      bob.succeed("systemctl status harmonia")

      # Check that harmonia is accessible from alice
      alice.wait_until_succeeds("curl bob:5000/nix-cache-info")

      build_log = bob.succeed("""${trivialBuild}""")
      # Ensure Bob is really building the derivation
      assert "building" in build_log

      build_log = alice.succeed("""${trivialBuild}""")
      # Ensure Alice is **not** building the derivation: substitution works
      assert "building" not in build_log
    '';
}
