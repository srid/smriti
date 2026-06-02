# Root composer for smriti Nix derivations.
#
# The dev shell consumes `kolu-surface` (via `nix/env.nix`); the wrappers
# below feed `nix run` / `nix build`.
#
#   smriti-client — the static client bundle ($out is the dist dir).
#                    The server wrapper bakes SMRITI_DIST_DIR to this.
#
#   smriti        — the server (default attr). Wraps bun →
#                    packages/app/src/server/main.ts and bakes
#                    SMRITI_DIST_DIR (smriti-client). meta.mainProgram is
#                    "smriti" so `nix run` resolves cleanly.
#
# `b2n` carries the bun2nix helpers; passed in from flake.nix via
# `lib.mkBun2nix { inherit pkgs; }` (juspay/bun2nix rawflake standalone API).
{ pkgs ? null
, b2n ? null
}:
let
  resolvedPkgs =
    if pkgs != null
    then pkgs
    else import ./nix/nixpkgs.nix { };

  # b2n is required for the `smritiBuilt` derivation. When `default.nix`
  # is imported without it (e.g. `nix-build -A kolu-surface`), only the
  # overlay attrs are realizable. The build derivation throws on access
  # if needed without bun2nix wired up.
  smritiBuilt =
    if b2n != null
    then resolvedPkgs.callPackage ./nix/packages/smriti { bun2nix = b2n; }
    else throw "smriti build derivation needs `b2n` (lib.mkBun2nix output) — invoke via flake.nix";

  smriti-client = resolvedPkgs.runCommand "smriti-client"
    {
      meta.description = "smriti browser bundle (static assets)";
    } ''
    cp -r ${smritiBuilt}/lib/smriti/packages/app/dist $out
  '';

  smriti = resolvedPkgs.runCommand "smriti"
    {
      nativeBuildInputs = [ resolvedPkgs.makeWrapper ];
      meta.mainProgram = "smriti";
    } ''
    mkdir -p $out/bin
    makeWrapper ${resolvedPkgs.bun}/bin/bun $out/bin/smriti \
      --add-flags "${smritiBuilt}/lib/smriti/packages/app/src/server/main.ts" \
      --set SMRITI_DIST_DIR "${smriti-client}"
  '';
in
{
  inherit smriti smriti-client smritiBuilt;
  inherit (resolvedPkgs) kolu-surface;
}
