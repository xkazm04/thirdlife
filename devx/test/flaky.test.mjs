// WP-06-04: a clock-only verdict means only clock checks failed. The classifier reads the report as JSON; it knows all four
// frame-time checks; a failure that mixes a clock check with a real one is real; a processor-time tick_timeout is the pack's.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { CLOCK_CHECKS, classify, clockOnlyReport } from "../lib/gate/flaky.mjs";
import { mkTmp } from "./tmp.mjs";

const failedWith = (ids, errors = ids.map(() => ({ kind: "budget", message: "frame p50 1.33 ms is over the 1.0 ms budget" }))) =>
  ({ schema: "tl.verify/1", ok: false, outcome: "failed", checks: [{ id: "invariants.determinism", ok: true }, ...ids.map((id) => ({ id, ok: false }))], errors });

test("CLOCK_CHECKS holds the four frame-time checks", () => {
  assert.deepEqual([...CLOCK_CHECKS].sort(), ["invariants.frame_budget", "invariants.many_budget", "invariants.solo_budget", "invariants.solo_frame_budget"]);
});

test("only invariants.many_budget failed: clock-only", () => {
  assert.equal(clockOnlyReport(failedWith(["invariants.many_budget"])), true);
  assert.equal(clockOnlyReport(failedWith(["invariants.solo_budget", "invariants.solo_frame_budget"])), true);
});

test("invariants.determinism and invariants.frame_budget failed: not clock-only", () => {
  assert.equal(clockOnlyReport(failedWith(["invariants.determinism", "invariants.frame_budget"])), false);
});

test("a clock check beside an error of another kind is not clock-only", () => {
  assert.equal(clockOnlyReport(failedWith(["invariants.frame_budget"], [{ kind: "budget" }, { kind: "script", message: "SCRIPT ERROR" }])), false);
  // the nodes/bodies and fall-out budgets share the "budget" error kind but have their own checks: those are real
  assert.equal(clockOnlyReport(failedWith(["invariants.frame_budget", "invariants.bodies"])), false);
});

test("tick_timeout with cpu_ms is the pack's failure: not clock-only; without cpu_ms (no process clock) it is", () => {
  assert.equal(clockOnlyReport({ outcome: "watchdog", watchdog: { reason: "tick_timeout", cpu_ms: 251 } }), false);
  assert.equal(clockOnlyReport({ outcome: "watchdog", watchdog: { reason: "tick_timeout" } }), true);
});

test("a starved run (not_run, starved: ...) is clock-only; another not_run is not", () => {
  assert.equal(clockOnlyReport({ outcome: "not_run", errors: [{ kind: "engine", message: "starved: _pack_tick ran 90 s of wall time and the machine gave it 3 ms" }] }), true);
  assert.equal(clockOnlyReport({ outcome: "not_run", errors: [{ kind: "engine", message: "no pack.json" }] }), false);
});

test("a passed report, a failure with no failed check, and a non-object are not clock-only", () => {
  assert.equal(clockOnlyReport({ outcome: "passed", checks: [] }), false);
  assert.equal(clockOnlyReport({ outcome: "failed", checks: [{ id: "invariants.frame_budget", ok: true }], errors: [] }), false);
  assert.equal(clockOnlyReport(null), false);
  assert.equal(clockOnlyReport("x"), false);
});

test("classify parses each failed case's report; a report that does not parse, or is missing, is real", () => {
  const dir = mkTmp("tl_flaky_");
  try {
    fs.writeFileSync(path.join(dir, "hockey.inv.json"), JSON.stringify(failedWith(["invariants.many_budget"])));
    fs.writeFileSync(path.join(dir, "mixed.json"), JSON.stringify(failedWith(["invariants.determinism", "invariants.frame_budget"])));
    fs.writeFileSync(path.join(dir, "broken.json"), '{"outcome":"failed","checks":[{"id":"invariants.many_budget","ok":false}');
    assert.deepEqual(classify("PASS a\nFAIL hockey.inv: exit code 1, expected 0\n", dir), { failed: ["hockey.inv"], clockOnly: true });
    assert.equal(classify("FAIL hockey.inv: x\nFAIL mixed: y\n", dir).clockOnly, false);
    assert.equal(classify("FAIL broken: x\n", dir).clockOnly, false);
    assert.equal(classify("FAIL nope: x\n", dir).clockOnly, false);
    assert.equal(classify("PASS all\n", dir).clockOnly, false);
  } finally { fs.rmSync(dir, { recursive: true, force: true }); }
});
