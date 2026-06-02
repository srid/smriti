/**
 * smriti surface — the typed reactive contract shared between the server
 * and the browser, built on [`@kolu/surface`](https://kolu.dev).
 *
 * This is the **seam** the app grows along. Today it carries a single
 * `greeting` cell — the hello-world payload — so the contract, its
 * support deps (zod, @orpc/contract via `@kolu/surface/define`), and the
 * Nix hydration of `@kolu/surface` are all wired and type-checked end to
 * end. The hierarchical notes/tasks model (a `nodes` collection keyed by
 * id, with parent links) lands here next, as an additive change to this
 * one declaration.
 *
 * The scaffold's client renders the greeting statically (it imports the
 * plain `GREETING` constant from `./greeting`); subscribing to this cell
 * over a live transport is the first behavioural step beyond hello-world.
 */

import { defineSurface, type SurfaceTypes } from "@kolu/surface/define";
import { z } from "zod";
import { GREETING } from "./greeting";

const GreetingSchema = z.object({
  /** The displayed greeting text. */
  text: z.string(),
});

export const surface = defineSurface({
  cells: {
    greeting: {
      schema: GreetingSchema,
      default: { text: GREETING },
    },
  },
});

type SF = SurfaceTypes<typeof surface.spec>;

export type Greeting = SF["cells"]["greeting"]["Value"];
