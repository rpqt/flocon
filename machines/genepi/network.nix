{ lib, ... }:
{
  # Tailscale seems to break when not using resolved
  # services.resolved.enable = true;
  networking.useDHCP = true;
  networking.interfaces.tailscale0.useDHCP = false;

  # mDNS, for Home Assistant's HomeKit discovery and IP address tracking.
  networking.firewall.interfaces =
    lib.genAttrs
      [
        "end0"
        "enp1s0u2"
        "wlan0"
      ]
      (_: {
        allowedUDPPorts = [ 5353 ];
      });
}
