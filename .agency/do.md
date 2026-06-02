# /do config

`/do` reads this file at the steps that need a project-defined command (check, fmt, test, ci) and at the evidence step.

## Check command

`just check` — fast static-correctness gate: `bun run typecheck` across the workspace plus `biome lint`.

## Format command

`just fmt` — `biome format --write` over the workspace (TypeScript/JSON/CSS) plus `nixpkgs-fmt` over `*.nix`. Biome v2 is the sole JS/TS/JSON/CSS formatter; config lives in `biome.jsonc`. CI verifies formatting via the no-write `just fmt-check`.

## Test command

`just test` — `bun test` across every workspace member.

## CI command

Use the `/ci` skill for the runner mechanics (subcommands, flags, modes, retry shape). One smriti-specific operational note layered on top, mirroring kolu:

**Ephemeral linux build host per run.** The linux lane runs on a throwaway [`pu`](../.claude/skills/pu/SKILL.md) box (an Incus container) per CI invocation, so prior runs' nix-store cruft can't poison the verdict. If `pu create` fails (e.g. no egress), drop the `--host` flag and let justci fall back to `hosts.json` resolution rather than blocking the run.

```sh
pr=$(gh pr view --json number --jq .number)
host="smriti-pr-$pr"
if pu create "$host" 2> >(tee /tmp/pu-$host.err >&2); then   # name positional; writes ~/.pu-state/$host/ssh_config
  nix run github:juspay/justci -- run --progress json --host x86_64-linux="$host"
  pu destroy "$host"
else                                                          # provisioning failed — let hosts.json resolve the lane
  nix run github:juspay/justci -- run --progress json
fi
```

**Live failure surfacing — consume the `--progress json` stream.** The runner emits one NDJSON line per node transition (`{node, recipe, platform, status, exit_code?, log?}`). The `/do` skill backgrounds the run; tail its output and react the instant a node turns `failed`/`errored` — read its `log` path (`.ci/<sha>/<platform>/<recipe>.log`) — rather than polling `gh pr checks`. `gh pr checks` remains the source of truth for the final green gate.

```sh
grep -o '{.*}' "$ci_output" | jq -c 'select(.status=="failed" or .status=="errored")'
```

**`pu` misbehaves → comment on the PR with diagnostics.** When `pu` fails to do its job (create errors, a box lands with no egress, retries keep landing on dead hosts), post a PR comment with what the Incus admin needs — box `LOCATION` from `pu list`, the `pu <stage>` stderr (`/tmp/pu-$host.err`), and the box's `resolv.conf`/routes/egress probe — then drop `--host` and continue. A diagnostic comment must never block the run.

## Documentation

Keep `README.md` in sync with user-facing changes.

## PR evidence

When the change has visible UI impact, post a `## Evidence` PR comment with a screenshot of the running app.

**Delegate to a subagent** (`Agent(subagent_type="general-purpose", model="sonnet")`) so the main context stays clear of MCP and screenshot noise. Brief it with: the dev-server URL, what to capture, a `/tmp/smriti-evidence-<slug>.png` filename, and the PR number. Have it return only the markdown body to post — the caller posts it with `gh pr comment`.

### Dev server

For parity with CI, capture off-machine on a `pu` box (`pu connect "$host" -- "nohup … >/tmp/app.log 2>&1 &"` then `scp` the shot back). For a static page a local dev server on a **free random port** is acceptable:

```sh
PORT=$(python3 -c 'import socket; s=socket.socket(); s.bind(("",0)); p=s.getsockname()[1]; s.close(); print(p)')
PORT=$PORT just dev &
DEV_PID=$!
trap 'kill $DEV_PID 2>/dev/null' EXIT
# wait for the server to log "smriti listening on http://localhost:$PORT/" before driving the browser
```

### Capture, host, post

The subagent drives `chrome-devtools` MCP — `new_page` at the server URL, waits for the page to render, `take_screenshot` to `/tmp/smriti-evidence-<slug>.png`.

`gh pr comment` can't attach binaries, so upload to a long-lived `evidence-assets` GitHub release and embed the download URL inline:

```sh
gh release view evidence-assets >/dev/null 2>&1 || \
  gh release create evidence-assets --prerelease \
    --title "Evidence assets (auto-uploaded by /do)" --notes "Do not delete."
gh release upload evidence-assets /tmp/smriti-evidence-<slug>.png --clobber
```

URL pattern: `https://github.com/srid/smriti/releases/download/evidence-assets/<filename>`. Use the single-quoted heredoc pattern (`<<'EOF'`) when posting so backticks and `$` survive unescaped.
