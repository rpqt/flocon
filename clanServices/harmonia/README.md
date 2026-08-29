# harmonia

This service serves the Nix store of your build machines across your Clan.
Machines with the `client` role will use the `server` role machines as substituters.

Useful when one or more of your machines serve as a CI that already builds all your derivations.

## Usage

```nix
instances = {
    harmonia = {
        module.name = "harmonia";
        module.input = "clan-community";

        roles.server.machines."ci" = {
          port = 5001; # defaults to 5000
        };

        # Machines that will use the cache
        roles.client.tags = [ "desktop" ];
    };
};
```
