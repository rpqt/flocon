{ ... }:
{
  _class = "clan.service";
  manifest.name = "actual";
  manifest.description = "Super fast privacy-focused app for managing your finances";
  manifest.exports.out = [ "endpoints" ];

  roles.default = {
    perInstance =
      {
        meta,
        mkExports,
        ...
      }:
      let
        host = "actual.${meta.domain}";
      in
      {
        exports = mkExports {
          endpoints.hosts = [ host ];
        };

        nixosModule = { config, ... }: {
          services.actual = {
            enable = true;
            settings = {
              hostname = "127.0.0.1";
              port = 5555;
            };
          };

          services.nginx.virtualHosts.${host} = {
            forceSSL = true;
            locations."/".proxyPass =
              "http://${toString config.services.actual.settings.hostname}:${toString config.services.actual.settings.port}";
          };

          clan.core.state.actual.folders = [ "/var/lib/actual" ];
        };
      };
  };
}
