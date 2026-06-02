# smriti build derivation — produces a staged tree under $out/lib/smriti
# ready to be exec'd by the wrapper in `../../../default.nix`.
#
# Dep fetching: `bun2nix.fetchBunDeps` reads the committed `bun.nix` and
# builds a fake Bun cache via per-tarball FODs (hashes from the lockfile,
# no network in the build sandbox). `bun2nix.hook` installs that cache
# into $src via `bun install --ignore-scripts`.
#
# Client bundling: re-uses `packages/app/src/server/build.ts` — the same
# TS code path the dev server invokes when SMRITI_DIST_DIR is unset.
# One bundle pipeline; two callers.
{ stdenv, lib, bun, bun2nix, pkgs, koluPackages }:
let
  # Same Nix-derived (src dest) pairs the dev shell / just install feed the
  # hydration script (see nix/env.nix). Driven off the single `koluPackages`
  # list so adding a @kolu package never touches this derivation.
  koluHydrateArgs = lib.concatMapStringsSep " "
    (name: "${pkgs."kolu-${name}"} @kolu/${name}")
    koluPackages;

  src = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions [
      ../../../package.json
      ../../../bun.lock
      ../../../bunfig.toml
      ../../../tsconfig.base.json
      ../../../bun.nix
      ../../../packages/app
      # `bun install` resolves the whole workspace, so every member must be
      # present — packages/app imports the contract from `smriti-common`.
      ../../../packages/common
      # @kolu/* hydration script — invoked from postBunNodeModulesInstallPhase
      # below. Source path must be inside the fileset for the build to see it.
      ../../../scripts
    ];
  };
in
stdenv.mkDerivation {
  pname = "smriti-built";
  version = "0.1.0";
  inherit src;

  # `bun2nix.hook` propagates its own bun via propagated-build-inputs;
  # listing our npins-pinned `bun` first wins on PATH and produces a
  # reproducible install across platforms.
  nativeBuildInputs = [ bun bun2nix.hook ];

  bunDeps = bun2nix.fetchBunDeps {
    bunNix = ../../../bun.nix;
  };

  # Hoisted linker matches `bunfig.toml`: the @kolu/* packages (hydrated
  # below) need to resolve their transitive deps (@orpc/*, zod, solid-js)
  # from the workspace-root node_modules, not an isolated per-package tree.
  bunInstallFlags = [ "--linker=hoisted" ];

  # The fixupPhase walks node_modules and patches shebangs / ELF. For a
  # Bun app this is pure overhead — Bun runs the source directly, no
  # shebangs we care about, no native binaries.
  dontFixup = true;
  dontPatchShebangs = true;

  # The @kolu/* packages are NOT in bun.lock — they're Nix-store sources
  # supplied by the overlay (same hydration strategy as `shell.nix`'s
  # shellHook and the `just install` recipe). Drop the copies in *after* bun
  # install populates node_modules, otherwise it would overwrite them.
  postBunNodeModulesInstallPhase = ''
    sh scripts/hydrate-kolu-packages.sh ${koluHydrateArgs}
  '';

  # Skip the hook's default `bun build --compile` invocation — that flag
  # set targets single-binary executables, which doesn't fit smriti
  # (server entry + dist tree + node_modules).
  dontUseBunBuild = true;

  buildPhase = ''
    runHook preBuild
    mkdir -p packages/app/dist
    bun packages/app/src/server/build.ts packages/app/dist
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/smriti
    cp -r packages $out/lib/smriti/
    cp -r node_modules $out/lib/smriti/
    cp package.json bunfig.toml tsconfig.base.json $out/lib/smriti/
    # Guards: the wrapper in default.nix hard-codes these entry-point
    # paths. Fail the build (not runtime) if either moves.
    for entry in \
      "$out/lib/smriti/packages/app/src/server/main.ts" \
      "$out/lib/smriti/packages/app/dist/index.html"
    do
      test -e "$entry" || {
        echo "installPhase: $entry missing — update default.nix if the path changed"
        exit 1
      }
    done
    runHook postInstall
  '';

  meta = {
    description = "smriti — built source tree (server + bundled client + node_modules)";
    platforms = lib.platforms.unix;
  };
}
