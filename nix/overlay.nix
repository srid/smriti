# Exposes the kolu workspace package(s) smriti consumes as Nix-store sources.
#
# One leaf today (surface). A second arrival is a one-line addition:
# `kolu-foo = mkKoluPackage "foo";`. The factory keeps the recipe
# single-sourced; the per-leaf overlay entry keeps each package's
# volatility axis independently encapsulated.
final: _prev:
let
  mkKoluPackage = import ./packages/kolu-package.nix { pkgs = final; };
in
{
  kolu-surface = mkKoluPackage "surface";
}
