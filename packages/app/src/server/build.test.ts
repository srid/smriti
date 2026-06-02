import { afterAll, beforeAll, describe, expect, test } from "bun:test";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { GREETING } from "smriti-common/greeting";
import { buildClient } from "./build";

const dist = mkdtempSync(resolve(tmpdir(), "smriti-build-"));

beforeAll(async () => {
  await buildClient(dist);
});
afterAll(() => rmSync(dist, { recursive: true, force: true }));

describe("buildClient", () => {
  test("emits index.html wired to the bundled entry (.tsx → .js)", async () => {
    const html = await Bun.file(resolve(dist, "index.html")).text();
    expect(html).toContain(`src="./main.js"`);
    expect(html).not.toContain("main.tsx");
  });

  test("bundles the greeting into the client JS", async () => {
    const js = await Bun.file(resolve(dist, "main.js")).text();
    expect(js).toContain(GREETING);
  });

  test("ships the stylesheet", async () => {
    expect(await Bun.file(resolve(dist, "styles.css")).exists()).toBe(true);
  });
});
