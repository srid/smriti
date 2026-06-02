# Shared install procedure, imported by both the root justfile and ci/mod.just
# so the local lane and the CI lane can't drift. References `{{ nix_shell }}`,
# which each importing file defines (justfile via justfile_directory(),
# ci/mod.just via its bare form + `set working-directory := '..'`).
#
# The hydrate call is wrapped in `sh -c '...'` so `$SMRITI_KOLU_HYDRATE_ARGS`
# expands *inside* the nix-develop shell that exports it, not by just's outer
# shell (which runs under `set -u`). Unquoted so word-splitting feeds the
# variadic script one (src dest) pair per @kolu package.

# Install bun deps and hydrate @kolu/* from the nix store.
install:
    {{ nix_shell }} bun install
    {{ nix_shell }} sh -c 'sh scripts/hydrate-kolu-packages.sh $SMRITI_KOLU_HYDRATE_ARGS'
