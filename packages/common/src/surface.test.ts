import { describe, expect, test } from "bun:test";
import { GREETING } from "./greeting";
import { surface } from "./surface";

describe("surface contract", () => {
  test("exposes a greeting cell whose default text is the shared GREETING", () => {
    const cell = surface.spec.cells?.greeting;
    expect(cell).toBeDefined();
    expect(cell?.default).toEqual({ text: GREETING });
  });

  test("the greeting cell schema accepts a well-formed value and rejects a malformed one", () => {
    const schema = surface.spec.cells?.greeting.schema;
    expect(schema?.safeParse({ text: "hi" }).success).toBe(true);
    expect(schema?.safeParse({ text: 42 }).success).toBe(false);
  });
});
