{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  fetchurl,
  nix-update-script,
  postgresql,
  postgresqlTestHook,
}:

buildGo127Module (finalAttrs: {
  pname = "indexd";
  version = "0.5.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "SiaFoundation";
    repo = "indexd";
    tag = "v${finalAttrs.version}";
    hash = "sha256-/2b7xnv3Hv/2y93yZb5OmRVJIQ4iZjLppBugh8JUysI=";
  };

  patches = [
    ./environment-secrets.patch
  ];

  vendorHash = "sha256-vhzJPfrTd/pu2FQtyBMBlYxFva8EDRtmjEbqJ+eR27Y=";

  ldflags = [ "-s" ];

  nativeCheckInputs = [
    postgresql
    postgresqlTestHook
  ];

  postgresqlEnableTCP = 1;

  postgresqlTestUserOptions = "LOGIN SUPERUSER";

  postHook = ''
    export POSTGRES_USER="test_user"
    export POSTGRES_DB="test_db"
  '';

  preCheck = ''
    gzip -dc ${
      fetchurl {
        url = "https://public.sia.tech/indexd/GeoLite2-City.mmdb.gz";
        hash = "sha256-RfCpzPiUQbEpQ1PzHs7NoWEV2FSCeQOT6wnSXhbOSFk=";
      }
    } > GeoLite2-City.mmdb
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "";
    homepage = "https://github.com/SiaFoundation/indexd";
    changelog = "https://github.com/SiaFoundation/indexd/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ rpqt ];
    mainProgram = "indexd";
  };
})
