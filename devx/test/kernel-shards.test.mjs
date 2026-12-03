// WP-06-05: kernel.selftest runs the suite in shards, judges each against its own trailer, and rereads clock-only cases alone.
// Hermetic: runShards gets fake io (no Godot, no bash); the reports a shard "wrote" are real files in a temp dir.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { capOf, parsePlan, runShards, MIN_CAP_MS } from "../lib/gate/steps/kernel.mjs";
import { mkTmp } from "./tmp.mjs";

const N = 4;
const PLAN = Array.from({ length: N }, (_, k) => `shard ${k + 1}/${N}: ${600 + k} s, 40 blocks: a.sh b.sh`).join("\n");
const clockReport = { outcome: "failed", checks: [{ id: "invariants.many_budget", ok: false }], errors: [{ kind: "budget" }] };
const realReport = { outcome: "failed", checks: [{ id: "invariants.determinism", ok: false }] };

/** shards: i -> {pass, fail:[{name, block, report}], noTrailer?, timedOut?, signal?}; rereads: name -> {pass, clock} */
function fakeIo({ shards = {}, rereads = {}, quiet = true, importCode = 0 } = {}) {
  const root = mkTmp("tl_kshards_");
  const calls = { shards: [], rereads: [], machine: 0, kept: [] };
  const io = {
    importCache: () => ({ code: importCode, stdout: "", stderr: importCode ? "ERROR: import failed" : "" }),
    plan: () => ({ code: 0, stdout: PLAN }),
    mkdir: (i) => { const d = path.join(root, String(i)); fs.mkdirSync(d, { recursive: true }); return d; },
    keep: (i, t) => calls.kept.push(i),
    shard: async (i, n, dir, cap) => {
      calls.shards.push({ i, cap });
      const s = shards[i] ?? { pass: 100, fail: [] };
      const lines = [`[plan] 40 blocks (shard ${i}/${n})`];
      for (let k = 0; k < s.pass; k++) lines.push(`PASS s${i}.case${k}`);
      const rows = [];
      for (const f of s.fail ?? []) {
        lines.push(`FAIL ${f.name}: exit code 1, expected 0`);
        fs.writeFileSync(path.join(dir, f.name + ".json"), JSON.stringify(f.report));
        rows.push(`${f.block}\t${f.name}\n`);
      }
      fs.writeFileSync(path.join(dir, "cases.tsv"), rows.join(""));
      const nf = (s.fail ?? []).length;
      if (!s.noTrailer && !s.timedOut) lines.push(`selftest: ${s.pass} passed, ${nf} failed (shard ${i}/${n}; reports in ${dir})`);
      return { code: s.timedOut || s.signal ? 1 : nf ? 1 : 0, stdout: lines.join("\n") + "\n", stderr: "", ms: 1000 * (600 + i),
        ...(s.timedOut ? { timedOut: true, signal: "SIGTERM" } : {}), ...(s.signal ? { signal: s.signal } : {}) };
    },
    reread: (name, block) => {
      calls.rereads.push({ name, block });
      const r = rereads[name] ?? { pass: true };
      return { code: r.pass ? 0 : 1, stdout: r.pass ? `PASS ${name}\nselftest: 1 passed, 0 failed\n` : `FAIL ${name}: x\n`, clockAgain: !r.pass && r.clock !== false };
    },
    machine: async () => { calls.machine++; return quiet ? { quiet: true, util: 0.2, probe: 0.99 } : { quiet: false, util: 0.87, probe: 0.71 }; },
  };
  return { io, calls, done: () => fs.rmSync(root, { recursive: true, force: true }) };
}

test("the plan line parses; the cap is the larger of 30 minutes and 8 times the shard's seconds", () => {
  assert.deepEqual(parsePlan(PLAN, N).map((p) => p.seconds), [600, 601, 602, 603]);
  assert.equal(parsePlan("shard 1/4: 5 s, 1 blocks: a.sh", N), null);
  assert.equal(capOf(100), MIN_CAP_MS);
  assert.equal(capOf(400), 8 * 400 * 1000);
});

test("four shards pass and the counts add", async () => {
  const f = fakeIo({ shards: { 1: { pass: 210 }, 2: { pass: 200 }, 3: { pass: 205 }, 4: { pass: 207 } } });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, true, r.detail); assert.equal(r.found, 822); assert.equal(r.completed, 822);
    assert.match(r.detail, /^822 cases passed in 4 shards \(601 s, 602 s, 603 s, 604 s\)$/);
    assert.deepEqual(f.calls.shards.map((s) => s.i), [1, 2, 3, 4]); assert.deepEqual(f.calls.kept, [1, 2, 3, 4]);
  } finally { f.done(); }
});

test("shards may run three at once (TL_SELFTEST_PAR): every shard runs once and the counts still add", async () => {
  const f = fakeIo();
  try {
    const r = await runShards({ n: N, par: 3, io: f.io });
    assert.equal(r.ok, true, r.detail); assert.equal(r.found, 400);
    assert.deepEqual(f.calls.shards.map((s) => s.i).sort(), [1, 2, 3, 4]);
  } finally { f.done(); }
});

test("a shard without a trailer fails the step and is named", async () => {
  const f = fakeIo({ shards: { 3: { pass: 151, noTrailer: true } } });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, false); assert.ok(!r.notRun);
    assert.match(r.detail, /shard 3\/4 stopped before its trailer after 151 cases/);
    assert.ok(r.completed < r.found);
  } finally { f.done(); }
});

test("a shard past its cap fails and is named with the cap", async () => {
  const f = fakeIo({ shards: { 3: { pass: 151, timedOut: true } } });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, false); assert.ok(!r.notRun);
    assert.match(r.detail, /shard 3\/4 timed out after 4816 s after 151 cases/);   // 8 x 602 s recorded
  } finally { f.done(); }
});

test("a shard killed from outside is NOT RUN", async () => {
  const f = fakeIo({ shards: { 2: { pass: 40, noTrailer: true, signal: "SIGKILL" } } });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, false); assert.equal(r.notRun, true);
    assert.match(r.detail, /shard 2\/4: killed by SIGKILL after 40 cases/);
  } finally { f.done(); }
});

test("a clock-only case green on the reread passes with the flaky text, and only it is reread", async () => {
  const f = fakeIo({ shards: { 2: { pass: 99, fail: [{ name: "k2.down_invariants", block: "190-k2b.sh", report: clockReport }] } } });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, true, r.detail); assert.equal(r.found, 400); assert.equal(r.completed, 400);
    assert.match(r.detail, /^flaky-retry-passed: k2\.down_invariants/);
    assert.deepEqual(f.calls.rereads, [{ name: "k2.down_invariants", block: "190-k2b.sh" }]);
    assert.equal(f.calls.machine, 0);
  } finally { f.done(); }
});

test("clock-only twice on a busy machine is NOT RUN", async () => {
  const f = fakeIo({ shards: { 2: { pass: 99, fail: [{ name: "k2.down_invariants", block: "190-k2b.sh", report: clockReport }] } },
    rereads: { "k2.down_invariants": { pass: false } }, quiet: false });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, false); assert.equal(r.notRun, true);
    assert.match(r.detail, /could not run: k2\.down_invariants is a clock check and the machine is busy \(use 87 %, probe 0\.71\): not judged/);
  } finally { f.done(); }
});

test("clock-only twice on a quiet machine is FAIL", async () => {
  const f = fakeIo({ shards: { 2: { pass: 99, fail: [{ name: "k2.down_invariants", block: "190-k2b.sh", report: clockReport }] } },
    rereads: { "k2.down_invariants": { pass: false } }, quiet: true });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, false); assert.ok(!r.notRun);
    assert.match(r.detail, /failed its clock check twice on a quiet machine/);
  } finally { f.done(); }
});

test("a real failure beside a clock failure is FAIL with no reread", async () => {
  const f = fakeIo({ shards: {
    1: { pass: 99, fail: [{ name: "k2.down_invariants", block: "190-k2b.sh", report: clockReport }] },
    4: { pass: 99, fail: [{ name: "walk.hash", block: "280-walk.sh", report: realReport }] } } });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.ok, false); assert.ok(!r.notRun); assert.ok(!r.clockOnly);
    assert.match(r.detail, /walk\.hash \(shard 4\/4, 280-walk\.sh\)/);
    assert.match(r.detail, /rerun one alone: bash engine\/tools\/selftest\.sh --block=280-walk\.sh walk\.hash; shards 601 s, 602 s, 603 s, 604 s/);
    assert.equal(f.calls.rereads.length, 0);
  } finally { f.done(); }
});

test("a failed import is NOT RUN and no shard starts", async () => {
  const f = fakeIo({ importCode: 1 });
  try {
    const r = await runShards({ n: N, io: f.io });
    assert.equal(r.notRun, true); assert.match(r.detail, /the class cache could not be built/);
    assert.equal(f.calls.shards.length, 0);
  } finally { f.done(); }
});
