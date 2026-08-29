# Support for clan container tests
{
  nix.settings.experimental-features = [
    "auto-allocate-uids"
    "cgroups"
  ];
  nix.settings.auto-allocate-uids = true;
  nix.settings.system-features = [ "uid-range" ];
}
