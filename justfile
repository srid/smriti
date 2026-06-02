# Use git+file:// (default) instead of path: — path: disables the eval cache
# and re-copies/re-evaluates on every invocation. Caveat: new .nix files must
# be `git add`ed before nix develop sees them.
nix_shell := if env('IN_NIX_SHELL', '') != '' { '' } else { 'nix develop ' + justfile_directory() + ' --accept-flake-config -c' }

mod ci 'ci/mod.just'

# List available recipes
default:
    @just --list

# The hydrate call is wrapped in `sh -c '...'` so `$SMRITI_KOLU_HYDRATE_ARGS`
# expands *inside* the nix-develop shell that exports it, not by just's outer
# shell (which runs under `set -u` and errors on the unset var if the user
# invokes `just install` from a non-direnv terminal). Unquoted so word-
# splitting feeds the variadic script one (src dest) pair per @kolu package.

# Install bun deps and hydrate @kolu/* from the nix store.
install:
    {{ nix_shell }} bun install
    {{ nix_shell }} sh -c 'sh scripts/hydrate-kolu-packages.sh $SMRITI_KOLU_HYDRATE_ARGS'

# Boot the server with hot-reload → http://localhost:7721
dev *args: install
    {{ nix_shell }} bun --cwd packages/app dev {{ args }}

# Static-correctness gate: typecheck every workspace member, then biome lint.
check: install
    {{ nix_shell }} bun run typecheck
    {{ nix_shell }} biome lint .

# Format TypeScript/JSON/CSS (biome) plus *.nix files (nixpkgs-fmt).
fmt:
    {{ nix_shell }} biome format --write .
    {{ nix_shell }} nixpkgs-fmt .

# Verify formatting without modifying files (used by CI).
fmt-check:
    {{ nix_shell }} biome format .
    {{ nix_shell }} nixpkgs-fmt --check .

# Run the test suite (bun test, every workspace member).
test: install
    {{ nix_shell }} bun test

# Regenerate bun.nix from bun.lock (run after `bun install`/`bun add`).
regenerate-bun-nix:
    {{ nix_shell }} sh -c 'nix run .#bun2nix -- -l bun.lock -o bun.nix && nixpkgs-fmt bun.nix'

# Build the wrapped server binary and print its store path.
nix-build:
    nix build .#default --print-out-paths --no-link

# Run the wrapped server binary directly.
nix-run *args:
    nix run .#default -- {{ args }}

# Remove all gitignored files (node_modules, build artifacts, etc.)
clean:
    git clean -fdX
