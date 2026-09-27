{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "walletd";
  version = "2.15.2";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "SiaFoundation";
    repo = "walletd";
    tag = "v${finalAttrs.version}";
    hash = "sha256-VaaedriPqaxkNL6oKSNzqm49j8nX+YmnLxoUQYdNd/4=";
  };

  vendorHash = "sha256-KIM2GWNsAaNX8E15fVpQorwIgiu3fm74VrG3iJniXC0=";

  patches = [
    ./environment-secrets.patch
  ];

  ldflags = [ "-s" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "A new Sia wallet";
    homepage = "https://github.com/SiaFoundation/walletd";
    changelog = "https://github.com/SiaFoundation/walletd/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ rpqt ];
    mainProgram = "walletd";
  };
})
