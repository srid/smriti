import { afterAll, beforeAll, describe, expect, test } from "bun:test";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { makeFetchHandler } from "./serve";

// `serve.ts` is pure file-routing, so the fixtures are plain files — no need
// to invoke the real bundler (that path is covered by build.test.ts). Keeping
// them independent also avoids two concurrent `Bun.build` runs racing on the
// same source.
const dist = mkdtempSync(resolve(tmpdir(), "smriti-serve-"));
const SHELL = '<!doctype html><html><body><div id="root"></div></body></html>';
const MAIN_JS = 'console.log("hello");';
let handler: (req: Request) => Promise<Response>;

beforeAll(() => {
  writeFileSync(resolve(dist, "index.html"), SHELL);
  writeFileSync(resolve(dist, "main.js"), MAIN_JS);
  writeFileSync(resolve(dist, "styles.css"), ".app{}");
  handler = makeFetchHandler(dist);
});
afterAll(() => rmSync(dist, { recursive: true, force: true }));

describe("makeFetchHandler", () => {
  test("serves the app shell at /", async () => {
    const res = await handler(new Request("http://localhost/"));
    expect(res.status).toBe(200);
    expect(await res.text()).toContain('<div id="root">');
  });

  test("serves a real asset verbatim", async () => {
    const res = await handler(new Request("http://localhost/main.js"));
    expect(res.status).toBe(200);
    expect(await res.text()).toBe(MAIN_JS);
  });

  test("falls back to the app shell for unknown paths", async () => {
    const res = await handler(new Request("http://localhost/no/such/route"));
    expect(res.status).toBe(200);
    expect(await res.text()).toContain('<div id="root">');
  });

  test("a traversal-looking path cannot escape distDir", async () => {
    // A sibling of dist that must never be served.
    const secret = resolve(dist, "..", "smriti-secret.txt");
    writeFileSync(secret, "TOP SECRET");
    try {
      const res = await handler(
        new Request("http://localhost/../smriti-secret.txt"),
      );
      const body = await res.text();
      expect(body).not.toContain("TOP SECRET");
      expect(body).toContain('<div id="root">');
    } finally {
      rmSync(secret, { force: true });
    }
  });
});
