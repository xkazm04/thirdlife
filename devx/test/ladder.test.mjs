import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execute, findCells, readRun, interval, parseArgs } from "../lib/commands/ladder.mjs";
import { mkTmp } from "./tmp.mjs";

function fakePack(tests) {
  const dir = mkTmp("tl_ladder_test_");
  fs.writeFileSync(path.join(dir, "pack.json"), JSON.stringify({ tests }));
  return dir;
}
const report = (done, b) => JSON.stringify({ schema: "tl.verify/1", ok: done, metrics: { state_hash: "ab".repeat(32) },
  checks: [{ id: "bot.completed", ok: done }], bot: { result: b } });
const fakeCtx = (dir) => ({ REPO: dir, ENGINE: dir, resolveGodot: () => "godot",
  printVerdict: (name, steps, extra) => { const ok = steps.every((s) => s.ok); fakeCtx.last = { name, steps, extra, ok }; return ok ? 0 : 1; } });
async function quiet(fn) { const o = console.log, e = console.error; console.log = () => {}; console.error = () => {}; try { return await fn(); } finally { console.log = o; console.error = e; } }

test("parseArgs: --pack required, numbers checked, inline and spaced forms", () => {
  assert.throws(() => parseArgs([]), /--pack/);
  assert.deepEqual(parseArgs(["--pack", "p", "--seeds=5", "--cells", "a_b,c_d"]), { pack: "p", seeds: 5, cells: ["a_b", "c_d"], par: 6 });
  assert.throws(() => parseArgs(["--pack", "p", "--seeds", "0"]), /seeds/);
});

test("findCells: the bot_ladder_<level>_<hand> tests the manifest names, by file name", () => {
  const dir = fakePack(["tests/bot_hockey.gd", "tests/bot_ladder_pro_regular.gd", "tests/bot_ladder_all_star_sharp.gd"]);
  assert.deepEqual(findCells(dir).map((c) => [c.cell, c.level, c.hand]), [["pro_regular", "pro", "regular"], ["all_star_sharp", "all_star", "sharp"]]);
  assert.deepEqual(findCells(dir, ["pro_regular"]).map((c) => c.cell), ["pro_regular"]);
});

test("readRun and interval", () => {
  assert.equal(readRun("noise\n"), null);
  const r = readRun("x\n" + report(true, { won: true, goals: 3, against: 1, frames: 900, period_reached: 2, passes: 2, passes_reached: 1, down_frames: 9 }));
  assert.equal(r.done, true); assert.equal(r.won, true); assert.equal(r.gf, 3); assert.equal(r.period, 2);
  assert.deepEqual(interval(10, 20), { pct: 50, lo: 28, hi: 72 });
});

test("all cells complete every seed: exit 0, found = completed, wins and interval in the JSON", async () => {
  const dir = fakePack(["tests/bot_ladder_rookie_newcomer.gd", "tests/bot_ladder_pro_regular.gd"]);
  const runBot = async (c, seed) => report(true, { won: c.cell === "rookie_newcomer" || seed === 1, goals: 2, against: 1, frames: 1000 });
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "4"], { ctx: fakeCtx(dir), runBot }));
  assert.equal(code, 0);
  const x = fakeCtx.last.extra;
  assert.equal(x.cells_found, 2); assert.equal(x.cells_completed, 2);
  assert.equal(x.cells.find((c) => c.cell === "rookie_newcomer").wins, 4);
  assert.equal(x.cells.find((c) => c.cell === "pro_regular").wins, 1);
  assert.ok(fakeCtx.last.steps.every((s) => s.found === 4 && s.completed === 4));
});

test("a run that did not finish (or printed no report) is not completed: the cell and the command fail", async () => {
  const dir = fakePack(["tests/bot_ladder_pro_regular.gd"]);
  const runBot = async (c, seed) => (seed === 2 ? "killed\n" : seed === 3 ? report(false, {}) : report(true, { won: false }));
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "3"], { ctx: fakeCtx(dir), runBot }));
  assert.equal(code, 1);
  const st = fakeCtx.last.steps[0];
  assert.equal(st.found, 3); assert.equal(st.completed, 1); assert.match(st.detail, /seeds not completed: 2,3/);
});

test("a pack without ladder tests: found 0 cells is a FAIL", async () => {
  const dir = fakePack(["tests/bot_hockey.gd"]);
  const code = await quiet(() => execute(["--pack", dir], { ctx: fakeCtx(dir), runBot: async () => "" }));
  assert.equal(code, 1);
  assert.match(fakeCtx.last.steps[0].detail, /found 0 cells/);
});

test("H9 columns: taps lost and his shots are summed per cell from the bot result", async () => {
  const dir = fakePack(["tests/bot_ladder_pro_regular.gd"]);
  const runBot = async (c, seed) => report(true, { won: seed === 1, goals: 1, against: 1, frames: 900, shots: seed, taps_lost: 2 });
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "3"], { ctx: fakeCtx(dir), runBot }));
  assert.equal(code, 0);
  const cell = fakeCtx.last.extra.cells[0];
  assert.equal(cell.taps_lost, 6);
  assert.equal(cell.shots, 6);
  assert.equal(cell.draws, 3);
});

// hunt2 B8: the verifier's other checks decide too. A run whose bot finished but whose report fails a check other than
// bot.ok (a script error, a watchdog, an invariant) is rejected, never a sample; a lost game (bot.ok false only) still counts.
// A run whose runner exited 2 (could not run) or 3 (watchdog) is not completed either, whatever its stdout says.
test("B8: a run the verifier rejected is not a completed sample; a plain loss is", async () => {
  const dir = fakePack(["tests/bot_ladder_pro_regular.gd"]);
  const verify = (checks) => JSON.stringify({ schema: "tl.verify/1", ok: false, metrics: { state_hash: "cd".repeat(32) },
    checks, bot: { result: { won: false, goals: 0, against: 1, frames: 800 } } });
  const runBot = async (c, seed) => seed === 1
    ? verify([{ id: "bot.completed", ok: true }, { id: "bot.ok", ok: false }])
    : seed === 2 ? verify([{ id: "bot.completed", ok: true }, { id: "bot.ok", ok: false }, { id: "smoke.no_script_errors", ok: false }])
      : { stdout: verify([{ id: "bot.completed", ok: true }, { id: "bot.ok", ok: true }]), code: 3 };
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "3"], { ctx: fakeCtx(dir), runBot }));
  assert.equal(code, 1);
  const st = fakeCtx.last.steps[0];
  assert.equal(st.found, 3); assert.equal(st.completed, 1);
  assert.match(st.detail, /seeds not completed: 2,3/);
  assert.match(st.detail, /smoke\.no_script_errors/);
  assert.match(st.detail, /exit 3/);
  assert.equal(readRun(verify([{ id: "bot.completed", ok: true }, { id: "smoke.no_script_errors", ok: false }])).done, false);
});

// challenge-2026-12-01 packs-B: the ladder a house pack carries. Six house packs keep their bot_ladder_* cells out of the
// manifest (the packs gate step would play ~150 more matches); the runner only runs manifest tests (pack_life.gd load_bot),
// so tl ladder finds the cells on disk and stages a copy under .tl/ladder/<pack> whose manifest names them.
function housePack(name, tests, files) {
  const repo = mkTmp("tl_ladder_repo_"), dir = path.join(repo, "engine", "packs", name);
  fs.mkdirSync(path.join(dir, "tests"), { recursive: true });
  fs.mkdirSync(path.join(dir, "scripts"), { recursive: true });
  fs.writeFileSync(path.join(dir, "scripts", "main.gd"), "extends Node\n");
  fs.writeFileSync(path.join(dir, "pack.json"), JSON.stringify({ id: `game.${name}`, entry: "scripts/main.gd", tests }, null, 2));
  for (const f of files) fs.writeFileSync(path.join(dir, "tests", f), "extends Node\n");
  return { repo, dir };
}
const won = (yes) => report(true, { won: yes, goals: yes ? 2 : 0, against: yes ? 0 : 2, frames: 900 });
async function said(fn) {
  const lines = [], o = console.log, e = console.error;
  console.log = (s) => lines.push(String(s)); console.error = () => {};
  try { return { code: await fn(), lines }; } finally { console.log = o; console.error = e; }
}

test("packs-B 1: cells on disk the manifest does not name are found and run", async () => {
  const { repo, dir } = housePack("gym", ["tests/bot_gym.gd"], ["bot_gym.gd", "bot_ladder_rookie_idle.gd", "bot_ladder_rookie_newcomer.gd"]);
  const ran = [];
  const runBot = async (c, seed) => { ran.push(`${c.cell}:${seed}`); return won(false); };
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "2"], { ctx: fakeCtx(repo), runBot }));
  assert.equal(code, 0);
  assert.equal(fakeCtx.last.extra.cells_found, 2);
  assert.deepEqual(ran.sort(), ["rookie_idle:1", "rookie_idle:2", "rookie_newcomer:1", "rookie_newcomer:2"]);
});

test("packs-B 2: a staged run gets .tl/ladder/<pack>/ with house tests + cells; the house manifest is untouched", async () => {
  const { repo, dir } = housePack("gym", ["tests/bot_gym.gd"], ["bot_gym.gd", "bot_ladder_rookie_idle.gd", "bot_ladder_rookie_newcomer.gd"]);
  const before = fs.readFileSync(path.join(dir, "pack.json"));
  const dirs = new Set();
  const runBot = async (c, seed, packDir) => { dirs.add(packDir); return won(true); };
  await quiet(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(repo), runBot }));
  assert.equal(dirs.size, 1);
  const staged = [...dirs][0], root = path.join(repo, ".tl", "ladder", "gym") + path.sep;
  assert.ok(String(staged).startsWith(root), `${staged} is under ${root}`);
  const man = JSON.parse(fs.readFileSync(path.join(staged, "pack.json"), "utf8"));
  assert.deepEqual(man.tests, ["tests/bot_gym.gd", "tests/bot_ladder_rookie_idle.gd", "tests/bot_ladder_rookie_newcomer.gd"]);
  assert.equal(man.entry, "scripts/main.gd");
  assert.ok(fs.existsSync(path.join(staged, "scripts", "main.gd")));
  assert.ok(fs.readFileSync(path.join(dir, "pack.json")).equals(before), "house pack.json byte-identical");
});

test("packs-B 3 GUARD: a pack whose manifest names every cell runs in place, no staged copy", async () => {
  const { repo, dir } = housePack("hockey", ["tests/bot_ladder_pro_regular.gd", "tests/bot_ladder_pro_sharp.gd"], ["bot_ladder_pro_regular.gd", "bot_ladder_pro_sharp.gd"]);
  const dirs = new Set();
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(repo), runBot: async (c, s, d) => { dirs.add(d ?? dir); return won(true); } }));
  assert.equal(code, 0);
  assert.deepEqual([...dirs], [dir]);
  assert.ok(!fs.existsSync(path.join(repo, ".tl", "ladder", "hockey", "hockey")), "no staged copy");
});

const ALL = ["idle", "newcomer", "regular", "sharp", "perfect"];
test("packs-B 4: grid rows are levels, columns TLHand order; a one-hand level is an ablation cell in `other`", async () => {
  const cells = [...["rookie", "pro"].flatMap((l) => ALL.map((h) => `${l}_${h}`)), "pronoboost_regular", "ablnobash_regular"];
  const { repo, dir } = housePack("rs", [], cells.map((c) => `bot_ladder_${c}.gd`));
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(repo), runBot: async () => won(false) }));
  assert.equal(code, 0);
  const x = fakeCtx.last.extra;
  assert.deepEqual(x.grid?.columns, ALL);
  assert.deepEqual(x.grid.rows.map((r) => r.level), ["rookie", "pro"]);
  for (const r of x.grid.rows) assert.deepEqual(r.hands.map((h) => h.hand), ALL);
  assert.deepEqual(x.other.map((o) => o.cell).sort(), ["ablnobash_regular", "pronoboost_regular"]);
});

test("packs-B 5: a weaker hand beating a stronger one with disjoint intervals is an INVERSION; overlap is not; exit unchanged", async () => {
  const { repo, dir } = housePack("inv", [], ALL.flatMap((h) => [`bot_ladder_pro_${h}.gd`, `bot_ladder_rookie_${h}.gd`]));
  const wins = (map) => async (c, seed) => won(seed <= (map[c.cell] ?? 0));
  let r = await said(() => execute(["--pack", dir, "--seeds", "6"], { ctx: fakeCtx(repo), runBot: wins({ pro_newcomer: 6, pro_regular: 3, pro_sharp: 0, pro_perfect: 3 }) }));
  assert.equal(r.code, 0);
  assert.deepEqual(fakeCtx.last.extra.inversions, [{ level: "pro", weaker: "newcomer", stronger: "sharp" }]);
  assert.ok(r.lines.some((l) => /^INVERSION .*pro.*newcomer.*sharp/.test(l)), r.lines.join("\n"));
  r = await said(() => execute(["--pack", dir, "--seeds", "6"], { ctx: fakeCtx(repo), runBot: wins({ pro_newcomer: 3, pro_sharp: 2, pro_regular: 2, pro_perfect: 2 }) }));
  assert.equal(r.code, 0);
  assert.deepEqual(fakeCtx.last.extra.inversions, []);
  assert.ok(!r.lines.some((l) => /^INVERSION/.test(l)));
});

test("packs-B 6: last.json, then --against last|<file>: before -> after, moved only on disjoint intervals, new cells", async () => {
  const { repo, dir } = housePack("ba", [], ["bot_ladder_pro_newcomer.gd", "bot_ladder_pro_sharp.gd", "bot_ladder_pro_regular.gd"]);
  const by = (map) => async (c, seed) => won(seed <= (map[c.cell] ?? 0));
  await quiet(() => execute(["--pack", dir, "--seeds", "6", "--cells", "pro_newcomer,pro_sharp"], { ctx: fakeCtx(repo), runBot: by({ pro_newcomer: 0, pro_sharp: 3 }) }));
  const last = path.join(repo, ".tl", "ladder", "ba", "last.json");
  assert.ok(fs.existsSync(last), "a run writes last.json");
  const keep = path.join(repo, "before.json"); fs.copyFileSync(last, keep);
  const r = await said(() => execute(["--pack", dir, "--seeds", "6", "--against", "last"], { ctx: fakeCtx(repo), runBot: by({ pro_newcomer: 6, pro_sharp: 2, pro_regular: 1 }) }));
  assert.equal(r.code, 0);
  const cmp = Object.fromEntries(fakeCtx.last.extra.compare.map((x) => [x.cell, x]));
  assert.deepEqual(cmp.pro_newcomer, { cell: "pro_newcomer", before: { wins: 0, n: 6 }, after: { wins: 6, n: 6 }, moved: true });
  assert.deepEqual(cmp.pro_sharp, { cell: "pro_sharp", before: { wins: 3, n: 6 }, after: { wins: 2, n: 6 }, moved: false });
  assert.equal(cmp.pro_regular.new, true); assert.equal(cmp.pro_regular.before, undefined); assert.equal(cmp.pro_regular.moved, false);
  assert.ok(r.lines.some((l) => /pro_newcomer .*0 of 6 .*-> 6 of 6 .*moved/.test(l)), r.lines.join("\n"));
  assert.ok(r.lines.some((l) => /pro_regular .*new/.test(l)));
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "6", "--cells", "pro_newcomer", "--against", keep], { ctx: fakeCtx(repo), runBot: by({ pro_newcomer: 6 }) }));
  assert.equal(code, 0);
  assert.equal(fakeCtx.last.extra.compare[0].moved, true);
});

test("packs-B 7 GUARD: a staged run keeps found/completed honesty; --against a missing file could not run, nothing runs", async () => {
  const { repo, dir } = housePack("h", ["tests/bot_gym.gd"], ["bot_gym.gd", "bot_ladder_pro_regular.gd"]);
  let code = await quiet(() => execute(["--pack", dir, "--seeds", "3"], { ctx: fakeCtx(repo), runBot: async (c, seed) => (seed === 2 ? "killed\n" : won(true)) }));
  assert.equal(code, 1);
  const st = fakeCtx.last.steps[0];
  assert.equal(st.found, 3); assert.equal(st.completed, 2); assert.match(st.detail, /seeds not completed: 2/);
  let ran = 0;
  code = await quiet(() => execute(["--pack", dir, "--seeds", "1", "--against", path.join(repo, "nope.json")], { ctx: fakeCtx(repo), runBot: async () => { ran++; return won(true); } }));
  assert.equal(code, 2); assert.equal(ran, 0);
});
