// The hello-world page. `GREETING` comes from `smriti-common/greeting`,
// proving the app → common workspace dependency resolves end to end. The
// same constant seeds the `greeting` cell in the surface contract, so the
// rendered text and the (not-yet-wired) reactive seam can't drift.
import { GREETING } from "smriti-common/greeting";

export default function App() {
  return (
    <main class="app">
      <h1 class="brand">smriti</h1>
      <p class="greeting">{GREETING}</p>
      <p class="tagline">
        a workspace for hierarchical notes &amp; tasks in LLM-assisted workflows
      </p>
    </main>
  );
}
