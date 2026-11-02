{
  ...
}:
{
  name = "ente";

  clan = {
    directory = ./.;
    test.useContainers = false;
    inventory = {
      machines.server = { };

      instances = {
        ente-test = {
          module.name = "@rpqt/ente";
          module.input = "self";
          roles.api.machines.server = { };
          roles.web.machines.server = { };
        };
      };
    };
  };

  nodes.server = { lib, pkgs, ... }: {
    environment.systemPackages = [ pkgs.curl ];
    services.nginx.virtualHosts =
      lib.genAttrs
        [
          "api.ente.clan"
          "photos.ente.clan"
          "accounts.ente.clan"
          "albums.ente.clan"
          "cast.ente.clan"
        ]
        (_: {
          forceSSL = lib.mkForce false;
        });
  };

  testScript = ''
    start_all()

    server.wait_for_unit("ente.service")
    server.wait_for_unit("nginx.service")
    server.wait_for_open_port(8080)

    # Museum answers through nginx
    server.succeed(
        "curl --fail --silent -H 'Host: api.ente.clan' http://127.0.0.1/ping | grep -q pong"
    )

    # Museum ran its migrations against the local database
    server.succeed(
        "runuser -u ente -- psql -tAc \"SELECT to_regclass('public.users')\" ente | grep -qx users"
    )

    # Each web app is served by nginx
    for host in ["photos.ente.clan", "accounts.ente.clan", "albums.ente.clan", "cast.ente.clan"]:
        server.succeed(
            f"curl --fail --silent -H 'Host: {host}' http://127.0.0.1/ | grep -qi '<html'"
        )
  '';
}
