{ self, ... }:
{
  _class = "clan.service";
  manifest.name = "walletd";
  manifest.description = "Sia wallet service";

  roles.default.perInstance =
    { instanceName, ... }:
    {
      nixosModule = { config, pkgs, ... }: {
        imports = [ self.nixosModules.walletd ];

        services.walletd.enable = true;

        systemd.services.walletd.serviceConfig = {
          LoadCredential = [
            "api_password:${config.clan.core.vars.generators."walletd-${instanceName}".files.api-password.path}"
          ];
          Environment = [
            "WALLETD_API_PASSWORD_FILE=%d/api_password"
          ];
        };

        clan.core.vars.generators."walletd-${instanceName}" = {
          prompts.api-password = {
            description = "Leave empty to generate a walletd API password automatically";
            type = "hidden";
            persist = true;
          };
          runtimeInputs = [
            pkgs.coreutils
            pkgs.xkcdpass
          ];
          script = ''
            prompt_value="$(cat "$prompts"/api-password)"
            if [[ -n "''${prompt_value-}" ]]; then
              printf %s "$prompt_value" > "$out"/api-password
            else
              xkcdpass --numwords 6 --delimiter - --count 1 > "$out"/api-password
            fi
          '';
          files.api-password.owner = "walletd";
        };
      };
    };
}
