# Local copy of https://git.clan.lol/clan/clan-core/pulls/8303 (fixes clan-core#8302).
#
# With userborn/sysusers, vars secrets are installed by a systemd unit instead of
# an activation script. systemd-networkd has DefaultDependencies=no and loads
# WireGuard keys via LoadCredential=, so nothing stops it from starting before
# the keys exist.
#
# Only adds to list options, so it merges with clan-core's own definitions and
# keeps working when the input is bumped. Delete this file once the PR is merged.
{ config, lib, ... }:
{
  # Same guard as the PR (and sops-nix itself), so no stub unit gets created.
  systemd.services.sops-install-secrets =
    lib.mkIf
      (
        config.clan.core.vars.settings.secretStore == "sops"
        && config.sops.useSystemdActivation
        && lib.filterAttrs (_: secret: !secret.neededForUsers) config.sops.secrets != { }
      )
      {
        before = [ "systemd-networkd.service" ];
      };
}
