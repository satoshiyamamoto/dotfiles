# Packages shared by every host. This list came from the Brewfile, minus
# the ~70 entries that were only there as runtime dependencies -- Nix carries
# those itself, so nothing here names a library another package pulls in.
#
# Split by purpose so that a host can import only the groups it wants.
{ lib, pkgs, ... }:
let
  # Every group filters its list through this, so a package whose
  # meta.platforms leaves out the host -- mas on Linux, container anywhere but
  # Apple Silicon -- drops out on its own instead of failing evaluation.
  # Hand-written gating below is only for what evaluates but is unwanted.
  available = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform);
in
{
  _module.args = { inherit available; };

  imports = [
    ./ai.nix
    ./cloud.nix
    ./core.nix
    ./dev.nix
    ./fun.nix
  ];

  # Gated by `available` (container is Apple Silicon only).
  home.packages = available (
    with pkgs;
    [
      antigravity-cli
      atuin
      codex-security
      container
      grok-build
      herdr
      hunk
      # shortcut: upstream pins pycryptodomex~=3.23.0, nixpkgs has 3.24; drop once nixpkgs relaxes it
      (mycli.overridePythonAttrs (o: {
        pythonRelaxDeps = (o.pythonRelaxDeps or [ ]) ++ [ "pycryptodomex" ];
      }))
    ]
  );
}
