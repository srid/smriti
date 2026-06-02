# Dev shell — shared by `nix develop` (via flake.nix) and `nix-shell`.
{ pkgs ? import ./nix/nixpkgs.nix { } }:
let
  smritiEnv = import ./nix/env.nix { inherit pkgs; };
in
pkgs.mkShell {
  name = "smriti-shell";

  env = smritiEnv;

  shellHook = ''
    # Hydrate node_modules/@kolu/* from the nix store. The (src dest) pairs
    # come from SMRITI_KOLU_HYDRATE_ARGS (derived from pkgs.koluPackages),
    # unquoted so word-splitting feeds the variadic script. Hydration
    # strategy lives in scripts/hydrate-kolu-packages.sh — one script,
    # three callers (this shellHook, the just `install` recipe, and the
    # smriti build derivation's postBunNodeModulesInstallPhase).
    if root=$(git rev-parse --show-toplevel 2>/dev/null); then
      (cd "$root" && sh scripts/hydrate-kolu-packages.sh $SMRITI_KOLU_HYDRATE_ARGS)
    fi
  '';

  packages = with pkgs; [
    just
    jq
    bun
    biome
    nixpkgs-fmt
  ];
}
