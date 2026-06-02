/**
 * smriti server.
 *
 * Serves the static client bundle over HTTP. In development
 * (`SMRITI_DIST_DIR` unset) it bundles the client on boot via the same
 * `buildClient` the Nix build uses; in a Nix-built deployment the wrapper
 * sets `SMRITI_DIST_DIR` to a prebuilt bundle, so the server only serves.
 */

import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { buildClient } from "./build";
import { makeFetchHandler } from "./serve";

const PORT = Number(process.env.PORT ?? 7721);

const distDir = process.env.SMRITI_DIST_DIR
  ? process.env.SMRITI_DIST_DIR
  : resolve(dirname(fileURLToPath(import.meta.url)), "..", "..", "dist");

if (process.env.SMRITI_DIST_DIR) {
  if (!(await Bun.file(resolve(distDir, "index.html")).exists())) {
    console.error(
      `SMRITI_DIST_DIR=${distDir} is set but index.html is missing — the wrapper points at an unbuilt dist.`,
    );
    process.exit(1);
  }
  console.log(`serving prebuilt client bundle from ${distDir}`);
} else {
  console.log(`building client bundle into ${distDir}`);
  await buildClient(distDir);
}

const server = Bun.serve({
  port: PORT,
  hostname: "0.0.0.0",
  fetch: makeFetchHandler(distDir),
});

console.log(`smriti listening on http://localhost:${server.port}/`);
