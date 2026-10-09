{
  ...
}:
{
  name = "s3d";

  clan = {
    directory = ./.;
    test.useContainers = false;
    inventory = {
      machines.server = { };

      instances = {
        s3d-test = {
          module.name = "@rpqt/s3d";
          module.input = "self";
          roles.default.machines.server = { };
        };
      };
    };
  };

  nodes.server = { lib, pkgs, ... }: {
    environment.systemPackages = [ pkgs.curl ];
    services.nginx = {
      enable = true;
      recommendedProxySettings = true;
      virtualHosts = {
        "s3.clan".forceSSL = lib.mkForce false;
        "s3d.clan".forceSSL = lib.mkForce false;
      };
    };
  };

  testScript = ''
    start_all()

    server.wait_for_unit("nginx.service")

    # Reject unrelated hosts and hostname suffixes before reaching s3d.
    for host in ["s3.clan.evil", "s3Xclan"]:
        status = server.succeed(
            f"curl --silent --output /dev/null --write-out '%{{http_code}}' "
            f"-H 'Host: {host}' http://127.0.0.1/bucket/key"
        ).strip()
        assert status == "400", (host, status)

    # the daemon loads its config and the credential, passes config
    # validation, and only stops at the missing app key ('s3d login' has
    # not been run inside the test VM)
    server.wait_until_succeeds("journalctl -u s3d.service --no-pager | grep -q 'No app key found'")
    server.fail("journalctl -u s3d.service --no-pager | grep -q 'admin password must be set'")
  '';
}
