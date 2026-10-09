{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  nix-update-script,
}:

buildGo127Module (finalAttrs: {
  pname = "s3d";
  version = "0.2.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "SiaFoundation";
    repo = "s3d";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Mh1637fPwUAJRoduiuyFDhZG7vhV/qjY2ARlTtpzaXQ=";
  };

  vendorHash = "sha256-6ESLx8+6KoXQsaG+zqX/Wa2MmTEenwXb8igPNQ28uGE=";

  patches = [
    ./environment-secrets.patch
    ./indexer-url.patch
  ];

  ldflags = [ "-s" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "A lightweight, S3-compatible renter for the Sia network";
    homepage = "https://github.com/SiaFoundation/s3d";
    changelog = "https://github.com/SiaFoundation/s3d/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ rpqt ];
    mainProgram = "s3d";
  };
})
