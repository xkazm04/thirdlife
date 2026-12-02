// P1: the gate's idea of a clock-only failure knows the new report shapes (a starved run, a processor-time tick_timeout).
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { CLOCK_MARKERS, classify } from "../lib/gate/flaky.mjs";
import { mkTmp } from "./tmp.mjs";

// WP-06-04 moved one expectation: a tick_timeout that carries cpu_ms is processor time, the pack's own runaway
// (contracts/RUNNER.md:122), so it is no longer clock-only and the gate does not retry it.
test("a starved run is clock-only; a tick_timeout with cpu_ms is the pack's failure (not clock-only); a real failure is not", () => {
  const dir = mkTmp("tl_p1_");
  try {
    fs.writeFileSync(path.join(dir, "a.json"), JSON.stringify({ outcome: "not_run", errors: [{ kind: "engine", message: "starved: _pack_tick ran 90 s of wall time and the machine gave it 3 ms (no verdict on the pack)" }] }));
    fs.writeFileSync(path.join(dir, "b.json"), '{"outcome":"watchdog","watchdog":{"reason":"tick_timeout","cpu_ms":251}}');
    fs.writeFileSync(path.join(dir, "c.json"), '{"outcome":"failed","checks":[{"id":"smoke.no_script_errors","ok":false}]}');
    assert.equal(classify("FAIL a: x", dir).clockOnly, true);
    assert.equal(classify("FAIL a: x\nFAIL b: y", dir).clockOnly, false);
    assert.equal(classify("FAIL a: x\nFAIL c: y", dir).clockOnly, false);
    assert.ok(CLOCK_MARKERS.length >= 3);
  } finally { fs.rmSync(dir, { recursive: true, force: true }); }
});
