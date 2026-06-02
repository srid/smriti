# smriti CI pipeline — consumed by github:juspay/justci.
#
# The runner discovers the recipe tagged [metadata("ci")] (exactly one across
# this justfile and its submodules), expands its reachable dependency subgraph,
# and fans every (recipe × platform) pair out into a process-compose node.

set working-directory := '..'

# Re-enter nix devShell when the runner ssh's into a remote that doesn't have
# the project's dev tools on PATH. Skipped when already inside the shell.
nix_shell := if env('IN_NIX_SHELL', '') != '' { '' } else { 'nix develop --accept-flake-config -c' }

# Pipeline root: every recipe in the reachable closure becomes a CI node.
# Single linux lane today; add [macos] once a darwin host is routed.
[linux]
[metadata("ci")]
default: nix check fmt-check test bun-nix-fresh

# Single per-platform `bun install` + @kolu hydrate. Funnel every bun consumer
# through this node so concurrent installs against the same workspace don't
# race. The hydrate call is wrapped in `sh -c '...'` so `$SMRITI_KOLU_HYDRATE_ARGS`
# expands inside the nix-develop shell that exports it; unquoted so word-
# splitting feeds the variadic script one (src dest) pair per @kolu package.
install:
    {{ nix_shell }} bun install
    {{ nix_shell }} sh -c 'sh scripts/hydrate-kolu-packages.sh $SMRITI_KOLU_HYDRATE_ARGS'

# Build the wrapped server (and its transitive flake outputs).
nix:
    nix build .#default -L --no-link --print-out-paths

# Static-correctness: typecheck + biome lint.
check: install
    {{ nix_shell }} bun run typecheck
    {{ nix_shell }} biome lint .

# Formatting gate (biome format + nixpkgs-fmt, no writes).
fmt-check: install
    {{ nix_shell }} biome format .
    {{ nix_shell }} nixpkgs-fmt --check .

# Test suite.
test: install
    {{ nix_shell }} bun test

# bun.nix freshness — regenerate from bun.lock into a tmpdir and diff against
# the committed file. Fails the pipeline if bun.lock moved without
# `just regenerate-bun-nix` being run.
bun-nix-fresh:
    {{ nix_shell }} sh -c '\
      set -eu; \
      tmp=$(mktemp -d); \
      trap "rm -rf $tmp" EXIT; \
      nix run .#bun2nix -- -l bun.lock -o "$tmp/bun.nix"; \
      nixpkgs-fmt "$tmp/bun.nix" >/dev/null; \
      diff -u bun.nix "$tmp/bun.nix" || { \
        echo; \
        echo "bun.nix is stale relative to bun.lock."; \
        echo "Run: just regenerate-bun-nix && git add bun.nix"; \
        exit 1; \
      }'
