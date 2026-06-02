# Exposes the kolu workspace package(s) smriti consumes as Nix-store sources.
#
# `koluPackages` is the single source of truth for *which* @kolu/* packages
# smriti consumes. Adding a second leaf is a one-line addition to that list:
# `koluPackages = [ "surface" "foo" ];`. The factory keeps the recipe
# single-sourced; env.nix derives the hydration manifest from the same list,
# so adding a package touches exactly this one place.
final: _prev:
let
  mkKoluPackage = import ./packages/kolu-package.nix { pkgs = final; };
  koluPackages = [ "surface" ];
in
{
  inherit koluPackages;
}
  // builtins.listToAttrs (map
  (name: { name = "kolu-${name}"; value = mkKoluPackage name; })
  koluPackages)
