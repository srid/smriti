# Env vars whose values are Nix-store paths — used by the dev shell and
# the build derivation. This file is strictly for store-path env.
#
#   SMRITI_KOLU_HYDRATE_ARGS — the `<src> <dest>` pairs for every @kolu/*
#     package smriti consumes (derived from `pkgs.koluPackages`), in the
#     variadic shape scripts/hydrate-kolu-packages.sh accepts. Word-split
#     (unquoted) by each caller to feed the script.
#
# Hydrated into node_modules/@kolu/<name> by
# scripts/hydrate-kolu-packages.sh (three callers: shell.nix shellHook,
# the justfile install recipe, and the build derivation's
# postBunNodeModulesInstallPhase).
{ pkgs }:
{
  SMRITI_KOLU_HYDRATE_ARGS = pkgs.lib.concatMapStringsSep " "
    (name: "${pkgs."kolu-${name}"} @kolu/${name}")
    pkgs.koluPackages;
}
