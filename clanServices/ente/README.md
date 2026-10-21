# ente

[Ente](https://ente.io) is an end-to-end encrypted photo storage platform.
This service has two roles:

- `api` runs [museum](https://github.com/ente-io/ente/tree/main/server)
  (`pkgs.museum`) through the NixOS `services.ente.api` module, with a local
  PostgreSQL database and an nginx reverse proxy on `api.ente.<domain>`.
- `web` serves the web apps (`pkgs.ente-web`) through `services.ente.web`:
  photos on `photos.ente.<domain>`, accounts on `accounts.ente.<domain>`, public
  albums on `albums.ente.<domain>` and cast on `cast.ente.<domain>`.

Each role derives the other's URLs from the first machine of that role, so
they can run on different machines.

## Usage

```nix
instances = {
  ente = {
    module.name = "@rpqt/ente";
    module.input = "self";

    roles.api.machines."server".settings = {
      s3.endpoint = "https://s3.example.com";
      s3.bucket = "ente";
    };
    roles.web.machines."server" = { };
  };
};
```

Encrypted files are stored in an S3-compatible bucket. The access key ID and
secret access key are prompted for by the clan vars generator. The
encryption, hash and JWT keys are generated automatically. Without
`s3.endpoint`, museum runs but uploads fail.

Mobile and desktop clients must be pointed to `https://api.ente.<domain>` as
a custom server endpoint. The web apps are built with that endpoint.

## Registering users

The first registered account is the admin account. Without SMTP configured,
verification codes are written to the server logs:

```sh
journalctl -eu ente | grep 'Verification code'
```

Once all users are registered, set `disableRegistration = true;` on the api
role.
