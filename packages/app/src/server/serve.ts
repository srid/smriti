// Static-file routing for the built client bundle — the pure decision half
// of the server, kept free of port binding and process lifecycle so it can
// be unit-tested with a plain `Request` (see serve.test.ts). `main.ts` wires
// the handler this returns into `Bun.serve`.

import { resolve } from "node:path";

/**
 * Build a fetch handler that serves files from `distDir`:
 *
 *   - `/`            → `index.html`
 *   - a real file    → that file
 *   - anything else  → `index.html` (single-page fallback)
 *
 * `new URL().pathname` is WHATWG-normalized — `..` segments are collapsed
 * before we ever see them — and always begins with `/`, so
 * `resolve(root, "." + pathname)` is provably inside `root`. That's why
 * there's no separate traversal guard; serve.test.ts locks the invariant so
 * a future refactor that reads the raw request target can't regress it.
 */
export function makeFetchHandler(
  distDir: string,
): (req: Request) => Promise<Response> {
  const root = resolve(distDir);
  const indexHtml = resolve(root, "index.html");

  return async (req) => {
    const { pathname } = new URL(req.url);
    const rel = pathname === "/" ? "/index.html" : pathname;
    const file = Bun.file(resolve(root, `.${rel}`));
    if (await file.exists()) return new Response(file);

    // Unknown path → the app shell.
    return new Response(Bun.file(indexHtml), {
      headers: { "content-type": "text/html; charset=utf-8" },
    });
  };
}
