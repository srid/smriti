/**
 * The hello-world greeting — the one user-visible string the scaffold
 * renders. Kept in its own module, free of zod / @kolu/surface imports,
 * so the browser client can import it without pulling the whole wire
 * contract (and its zod/oRPC dependencies) into the client bundle.
 *
 * `surface.ts` re-uses it as the `greeting` cell's default, so the
 * contract's seed value and the rendered text can't drift.
 */
export const GREETING = "Hello, world";
