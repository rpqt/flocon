{
  config,
  lib,
  pkgs,
  self,
  ...
}:
let
  s3_port = 3900;
  rpc_port = 3901;
  web_port = 3902;
  admin_port = 3903;
in
{
  services.garage = {
    package = pkgs.garage_2;
    settings = {
      metadata_dir = "/var/lib/garage/meta";
      data_dir = lib.mkDefault "/var/lib/garage/data";
      db_engine = "sqlite";

      replication_factor = 3;

      rpc_bind_addr = "[::]:${toString rpc_port}";
      rpc_public_addr = "[::]:${toString rpc_port}";

      s3_api = {
        api_bind_addr = "[::]:${toString s3_port}";
        s3_region = "garage";
        root_domain = ".s3.garage.val";
        public_endpoint = "https://s3.rpqt.fr";
      };

      s3_web = {
        bind_addr = "127.0.0.1:${toString web_port}";
        root_domain = ".web.garage.val";
      };

      admin = {
        api_bind_addr = "[::]:${toString admin_port}";
      };
    };
  };

  networking.firewall.interfaces.ygg.allowedTCPPorts = [
    s3_port
    rpc_port
    admin_port
  ];
}
