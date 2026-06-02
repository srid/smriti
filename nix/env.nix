# Env vars whose values are Nix-store paths — used by the dev shell and
# the build derivation. This file is strictly for store-path env.
#
#   SMRITI_KOLU_SURFACE — /nix/store path to @kolu/surface source.
#
# Hydrated into node_modules/@kolu/surface by
# scripts/hydrate-kolu-packages.sh (three callers: shell.nix shellHook,
# the justfile install recipe, and the build derivation's
# postBunNodeModulesInstallPhase).
{ pkgs }:
{
  SMRITI_KOLU_SURFACE = pkgs.kolu-surface;
}
