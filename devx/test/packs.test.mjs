import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { findPacks, unitsOf, verifyLine, gatePacks, run } from "../lib/gate/steps/packs.mjs";
import { mkTmp } from "./tmp.mjs";

function root(packs) {
  const r = mkTmp("tl_packs_test_");
  for (const [name, manifest] of Object.entries(packs)) {
    fs.mkdirSync(path.join(r, name), { recursive: true });
    if (manifest !== undefined) fs.writeFileSync(path.join(r, name, "pack.json"), typeof manifest === "string" ? manifest : JSON.stringify(manifest));
  }
  return r;
}
const line = (ok, extra = {}) => JSON.stringify({ schema: "tl.verify/1", ok, outcome: ok ? "passed" : "failed", frames: 100, metrics: { state_hash: "ab".repeat(32) }, checks: [], ...extra });
const pass = () => ({ code: 0, stdout: "Godot\n" + line(true), stderr: "" });

test("findPacks: every folder with a pack.json, sorted; a folder without one is not a pack", () => {
  const r = root({ b: { tests: [] }, a: { tests: [] }, notes: undefined });
  assert.deepEqual(findPacks([r]).map((p) => path.basename(p)), ["a", "b"]);
  assert.deepEqual(findPacks([path.join(r, "missing")]), []);
});

test("unitsOf: lint, smoke, one bot per test, invariants", () => {
  const r = root({ g: { tests: ["tests/bot_a.gd", "tests/bot_b.gd"] } });
  assert.deepEqual(unitsOf(path.join(r, "g")).map((u) => u.verb), ["lint", "smoke", "bot:bot_a", "bot:bot_b", "invariants"]);
  assert.deepEqual(unitsOf(path.join(r, "g"))[2].args, ["--test=tests/bot_a.gd"]);
});

test("verifyLine: the last tl.verify/1 line wins; none -> null", () => {
  assert.equal(verifyLine(`x\n${line(false)}\n${line(true)}\n`).ok, true);
  assert.equal(verifyLine("no json here\n{broken"), null);
});

// WP-06-06: found counts verb runs (was: games), completed the runs that passed; gatePacks is async; a unit whose only failure
// is a clock check runs once more. The old expectations "found 2 games, completed 2" moved to "found 7 runs, completed 7".
const clockFail = () => ({ code: 1, stdout: line(false, { checks: [{ id: "invariants.many_budget", ok: false, detail: "frame p50 1.33 ms" }], errors: [{ kind: "budget", message: "frame p50 1.33 ms is over the 1.0 ms budget" }] }), stderr: "" });
const busy = async () => ({ quiet: false, util: 0.87, probe: 0.71 });
const quiet = async () => ({ quiet: true, util: 0.2, probe: 0.99 });

test("all verbs pass: found = completed = verb runs, ok, every bot's hash in the summary, every run kept", async () => {
  const r = root({ g: { tests: ["tests/bot_a.gd"] }, h: { tests: [] } });
  const kept = [];
  const res = await gatePacks(findPacks([r]), pass, (n) => kept.push(n));
  assert.equal(res.ok, true); assert.equal(res.games, 2); assert.equal(res.found, 7); assert.equal(res.completed, 7);
  assert.ok(kept.includes("g.bot_bot_a.log") && kept.includes("h.invariants.log"));
  assert.equal(res.summary.find((s) => s.verb === "bot:bot_a").hash, "abababababababab");
});

test("a bot dropped from a manifest lowers found (the count-drop law sees it)", async () => {
  const a = await gatePacks(findPacks([root({ g: { tests: ["tests/bot_a.gd", "tests/bot_b.gd"] } })]), pass);
  const b = await gatePacks(findPacks([root({ g: { tests: ["tests/bot_a.gd"] } })]), pass);
  assert.equal(a.found, 5); assert.equal(b.found, 4);
});

test("a failing verb fails the step and names the pack and the verb", async () => {
  const r = root({ g: { tests: ["tests/bot_a.gd"] } });
  const res = await gatePacks(findPacks([r]), (dir, verb) => (verb === "smoke"
    ? { code: 1, stdout: line(false, { checks: [{ id: "smoke.no_script_errors", ok: false, detail: "1 error" }] }), stderr: "" } : pass()));
  assert.equal(res.ok, false); assert.equal(res.found, 4); assert.equal(res.completed, 3);
  assert.deepEqual(res.failures.map((f) => [f.pack, f.verb]), [["g", "smoke"]]);
  assert.match(res.failures[0].why, /smoke.no_script_errors/);
});

test("a stopped run (exit 0 but no verify line, or ok false with exit 0) is never a pass", async () => {
  const r = root({ g: { tests: ["tests/bot_a.gd"] } });
  const res = await gatePacks(findPacks([r]), (dir, verb, args) => (args[0] === "--test=tests/bot_a.gd" ? { code: 0, stdout: "killed\n", stderr: "" }
    : verb === "lint" ? { code: 0, stdout: line(false), stderr: "" } : pass()));
  assert.equal(res.ok, false); assert.equal(res.completed, 2); assert.equal(res.found, 4);
  assert.deepEqual(res.failures.map((f) => f.verb), ["lint", "bot:bot_a"]);
});

test("a manifest that does not parse is a failed unit, not a skipped pack", async () => {
  const r = root({ g: "{ not json" });
  const res = await gatePacks(findPacks([r]), pass);
  assert.equal(res.ok, false); assert.equal(res.found, 1); assert.equal(res.completed, 0);
  assert.equal(res.failures[0].verb, "manifest");
});

test("a unit that fails only invariants.many_budget is run once more and, still over on a busy machine, is not judged", async () => {
  const r = root({ g: { tests: [] } });
  let inv = 0;
  const kept = [];
  const res = await gatePacks(findPacks([r]), (dir, verb) => (verb === "invariants" ? (inv++, clockFail()) : pass()), (n) => kept.push(n), { machine: busy });
  assert.equal(inv, 2); assert.equal(res.ok, false); assert.equal(res.failures.length, 0);
  assert.deepEqual(res.notJudged.map((x) => x.verb), ["invariants"]);
  assert.match(res.notJudged[0].why, /invariants\.many_budget.*machine is busy \(use 87 %, probe 0\.71\)/);
  assert.ok(kept.includes("g.invariants.log") && kept.includes("g.invariants.retry.log"));
  assert.equal(res.found, 3); assert.equal(res.completed, 2);
});

test("clock-only twice on a quiet machine is a failure; green on the second run is done and listed as retried", async () => {
  const r = root({ g: { tests: [] } });
  const q = await gatePacks(findPacks([r]), (dir, verb) => (verb === "invariants" ? clockFail() : pass()), () => {}, { machine: quiet });
  assert.equal(q.ok, false); assert.equal(q.failures[0].verb, "invariants"); assert.match(q.failures[0].why, /quiet machine/);
  let n = 0;
  const g = await gatePacks(findPacks([r]), (dir, verb) => (verb === "invariants" && n++ === 0 ? clockFail() : pass()), () => {}, { machine: busy });
  assert.equal(g.ok, true); assert.equal(g.completed, 3); assert.deepEqual(g.retried.map((x) => x.verb), ["invariants"]);
});

test("a failure that is not clock-only is never rerun", async () => {
  const r = root({ g: { tests: [] } });
  let inv = 0;
  const mixed = () => ({ code: 1, stdout: line(false, { checks: [{ id: "invariants.determinism", ok: false }, { id: "invariants.frame_budget", ok: false }], errors: [{ kind: "budget" }] }), stderr: "" });
  const res = await gatePacks(findPacks([r]), (dir, verb) => (verb === "invariants" ? (inv++, mixed()) : pass()), () => {}, { machine: busy });
  assert.equal(inv, 1); assert.equal(res.failures[0].verb, "invariants"); assert.equal(res.notJudged.length, 0);
});

test("the step: zero house games found is a FAIL, not a pass", async () => {
  const r = root({});
  const old = process.env.TL_GATE_PACKS_DIR; process.env.TL_GATE_PACKS_DIR = r;
  try {
    const res = await run({ ENGINE: r, REPO: r, resolveGodot: () => "godot", bash: () => { throw new Error("must not run"); } });
    assert.equal(res.ok, false); assert.match(res.detail, /found 0/);
  } finally { if (old === undefined) delete process.env.TL_GATE_PACKS_DIR; else process.env.TL_GATE_PACKS_DIR = old; }
});

test("the step through a fake ctx: counts and the failing pack and verb in the detail, output kept under .tl/gate-packs", async () => {
  const r = root({ good: { tests: [] }, bad: { tests: ["tests/bot_x.gd"] } });
  const old = process.env.TL_GATE_PACKS_DIR; process.env.TL_GATE_PACKS_DIR = r;
  try {
    const bash = (script, args) => (args[1].endsWith("bad") && args[0] === "bot" ? { code: 1, stdout: line(false, { checks: [{ id: "bot.completed", ok: false, detail: "not done" }] }), stderr: "" } : pass());
    const res = await run({ ENGINE: r, REPO: r, resolveGodot: () => "godot", bash, machine: busy });
    assert.equal(res.ok, false); assert.equal(res.found, 7); assert.equal(res.completed, 6);
    assert.match(res.detail, /2 games, 6 of 7 verb runs done/);
    assert.match(res.detail, /FAILED bad: bot:bot_x;/);
    assert.match(res.detail, /first: bad bot:bot_x: bot.completed: not done/);
    assert.ok(res.detail.indexOf("FAILED") < 300, "the names fit in the 300 characters check.mjs prints");
    assert.ok(fs.existsSync(path.join(r, ".tl", "gate-packs", "bad.bot_bot_x.log")));
  } finally { if (old === undefined) delete process.env.TL_GATE_PACKS_DIR; else process.env.TL_GATE_PACKS_DIR = old; }
});

test("the step: a clock check over twice on a busy machine is NOT RUN with the figure, the counts still say what ran", async () => {
  const r = root({ hockey: { tests: [] } });
  const old = process.env.TL_GATE_PACKS_DIR; process.env.TL_GATE_PACKS_DIR = r;
  try {
    const bash = (script, args) => (args[0] === "invariants" ? clockFail() : pass());
    const res = await run({ ENGINE: r, REPO: r, resolveGodot: () => "godot", bash, machine: busy });
    assert.equal(res.notRun, true); assert.equal(res.found, 3); assert.equal(res.completed, 2);
    assert.match(res.detail, /^could not run: hockey invariants: invariants\.many_budget 1\.33 ms, first run invariants\.many_budget 1\.33 ms: a clock check and the machine is busy \(use 87 %, probe 0\.71\)/);
  } finally { if (old === undefined) delete process.env.TL_GATE_PACKS_DIR; else process.env.TL_GATE_PACKS_DIR = old; }
});
