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
  assert.deepEqual(parseArgs(["--pack", "p", "--seeds=5", "--cells", "a_b,c_d"]), { pack: "p", seeds: 5, from: 1, cells: ["a_b", "c_d"], par: 2 });   // WP-05-01: par 2 by default (was 6)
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
  assert.deepEqual(interval(10, 20), { pct: 50, lo: 30, hi: 70 });   // WP-05-01: Wilson (the normal approximation read 28..72)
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
  assert.equal(cell.draws, 2);   // WP-05-01: seed 1 was won 1:1, not a draw (the old count took equal goals alone)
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
  const dirs = new Set(); let man = null;
  const runBot = async (c, seed, packDir) => { dirs.add(packDir); man = JSON.parse(fs.readFileSync(path.join(packDir, "pack.json"), "utf8")); assert.ok(fs.existsSync(path.join(packDir, "scripts", "main.gd"))); return won(true); };
  await quiet(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(repo), runBot }));
  assert.equal(dirs.size, 1);
  const staged = [...dirs][0], root = path.join(repo, ".tl", "ladder", "gym") + path.sep;
  assert.ok(String(staged).startsWith(root), `${staged} is under ${root}`);
  assert.deepEqual(man.tests, ["tests/bot_gym.gd", "tests/bot_ladder_rookie_idle.gd", "tests/bot_ladder_rookie_newcomer.gd"]);
  assert.equal(man.entry, "scripts/main.gd");
  assert.ok(!fs.existsSync(staged), "WP-05-01: the copy is removed after the run");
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

// WP-05-01 (night of 2 Dec): every pack, counted honestly.
test("WP-05-01 interval: Wilson 95 %, honest at the ends", () => {
  assert.deepEqual(interval(10, 20), { pct: 50, lo: 30, hi: 70 });
  assert.deepEqual(interval(20, 20), { pct: 100, lo: 84, hi: 100 });
  assert.deepEqual(interval(0, 20), { pct: 0, lo: 0, hi: 16 });
  assert.deepEqual(interval(0, 0), { pct: 0, lo: 0, hi: 0 });
});

test("WP-05-01 par: 2 by default, TL_LADDER_PAR sets it, never above 3; --from sets the first seed", () => {
  assert.equal(parseArgs(["--pack", "p"], {}).par, 2);
  assert.equal(parseArgs(["--pack", "p"], { TL_LADDER_PAR: "3" }).par, 3);
  assert.throws(() => parseArgs(["--pack", "p", "--par", "4"], {}), /may not pass 3/);
  assert.throws(() => parseArgs(["--pack", "p"], { TL_LADDER_PAR: "6" }), /may not pass 3/);
  assert.throws(() => parseArgs(["--pack", "p", "--par", "0"], {}), /par/);
  assert.equal(parseArgs(["--pack", "p", "--from", "21"], {}).from, 21);
  assert.throws(() => parseArgs(["--pack", "p", "--from", "0"], {}), /from/);
});

test("WP-05-01 --par 4 is a usage error: exit 2, nothing runs", async () => {
  const dir = fakePack(["tests/bot_ladder_pro_regular.gd"]);
  let ran = 0;
  const code = await quiet(() => execute(["--pack", dir, "--par", "4"], { ctx: fakeCtx(dir), runBot: async () => { ran++; return ""; }, env: {} }));
  assert.equal(code, 2); assert.equal(ran, 0);
});

test("WP-05-01 --from: seeds from..from+n-1 run, and the JSON carries each run's seed, won, frames and hash", async () => {
  const dir = fakePack(["tests/bot_ladder_pro_regular.gd"]);
  const seen = [];
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "2", "--from", "21"], { ctx: fakeCtx(dir), runBot: async (c, seed) => { seen.push(seed); return report(true, { won: seed === 21, goals: 0, against: 0, frames: 700 + seed }); } }));
  assert.equal(code, 0);
  assert.deepEqual(seen.sort(), [21, 22]);
  assert.deepEqual(fakeCtx.last.extra.cells[0].runs, [
    { seed: 21, won: true, gf: 0, ga: 0, frames: 721, hash: "ab".repeat(8) },
    { seed: 22, won: false, gf: 0, ga: 0, frames: 722, hash: "ab".repeat(8) }]);
  assert.match(fakeCtx.last.steps[0].detail, /seeds 21\.\.22/);
});

test("WP-05-01 unread: a finished run without a boolean won fails its cell with the cards' sentence", async () => {
  const dir = fakePack(["tests/bot_ladder_pro_regular.gd"]);
  const code = await quiet(() => execute(["--pack", dir, "--seeds", "3"], { ctx: fakeCtx(dir), runBot: async (c, seed) => report(true, seed === 2 ? { goals: 1 } : seed === 3 ? { won: "yes" } : { won: true }) }));
  assert.equal(code, 1);
  const st = fakeCtx.last.steps[0];
  assert.equal(st.ok, false);
  assert.match(st.detail, /2 run\(s\) have no boolean "won" in their bot result/);
  assert.equal(fakeCtx.last.extra.cells_completed, 0);
  assert.equal(readRun(report(true, { goals: 2 })).won, null);
});

test("WP-05-01 draws: not won and (draw: true, or level with at least one goal); 0:0 is not a draw", () => {
  assert.equal(readRun(report(true, { won: false, goals: 1, against: 1 })).draw, true);
  assert.equal(readRun(report(true, { won: false, goals: 0, against: 0 })).draw, false);
  assert.equal(readRun(report(true, { won: false, draw: true })).draw, true);
  assert.equal(readRun(report(true, { won: true, goals: 2, against: 2 })).draw, false);
});

test("WP-05-01 the staged copy is gone after a run and after a thrown error; .godot is not copied", async () => {
  const { repo, dir } = housePack("gym", ["tests/bot_gym.gd"], ["bot_gym.gd", "bot_ladder_rookie_idle.gd"]);
  fs.mkdirSync(path.join(dir, ".godot")); fs.writeFileSync(path.join(dir, ".godot", "cache.bin"), "x");
  let staged = null;
  await quiet(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(repo), runBot: async (c, s, d) => { staged = d; assert.ok(!fs.existsSync(path.join(d, ".godot"))); return won(true); } }));
  assert.ok(staged && !fs.existsSync(staged), "removed after a run");
  await assert.rejects(quiet(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(repo), runBot: async (c, s, d) => { staged = d; throw new Error("boom"); } })), /boom/);
  assert.ok(!fs.existsSync(staged), "removed after a thrown error");
  assert.ok(fs.existsSync(path.join(dir, ".godot", "cache.bin")), "the house pack keeps its own .godot");
});

test("WP-05-01 order breaks: adjacent hands whose wins fall, with overlap or apart; never a FAIL", async () => {
  const { repo, dir } = housePack("ob", [], ["idle", "newcomer", "regular", "sharp"].map((h) => `bot_ladder_pro_${h}.gd`));
  const map = { pro_idle: 0, pro_newcomer: 12, pro_regular: 0, pro_sharp: 10 };
  const r = await said(() => execute(["--pack", dir, "--seeds", "12"], { ctx: fakeCtx(repo), runBot: async (c, seed) => won(seed <= map[c.cell]) }));
  assert.equal(r.code, 0);
  assert.deepEqual(fakeCtx.last.extra.order_breaks, [{ level: "pro", weaker: "newcomer", stronger: "regular", weaker_wins: 12, weaker_n: 12, stronger_wins: 0, stronger_n: 12, intervals: "apart" }]);
  assert.ok(r.lines.some((l) => /^ORDER pro: newcomer 12 of 12 .* -> regular 0 of 12 .*intervals apart/.test(l)), r.lines.join("\n"));
  map.pro_regular = 10; map.pro_sharp = 9;
  await quiet(() => execute(["--pack", dir, "--seeds", "12"], { ctx: fakeCtx(repo), runBot: async (c, seed) => won(seed <= map[c.cell]) }));
  assert.deepEqual(fakeCtx.last.extra.order_breaks.map((b) => [b.weaker, b.stronger, b.intervals]), [["newcomer", "regular"], ["regular", "sharp"]].map((x) => [...x, "overlap"]));
});

test("WP-05-01 table: hockey's columns only when a cell reports one", async () => {
  const dir = fakePack(["tests/bot_ladder_pro_regular.gd"]);
  let r = await said(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(dir), runBot: async () => won(true) }));
  assert.ok(r.lines.some((l) => /^level .*s\/cell$/.test(l)) && !r.lines.some((l) => /period 2/.test(l)), r.lines.join("\n"));
  r = await said(() => execute(["--pack", dir, "--seeds", "1"], { ctx: fakeCtx(dir), runBot: async () => report(true, { won: true, shots: 4 }) }));
  assert.ok(r.lines.some((l) => /period 2 .*his shots/.test(l)));
});

test("WP-06-03 --list: prints the cells and their count, starts no engine; 0 cells is a FAIL", async () => {
  const { repo, dir } = housePack("ls", ["tests/bot_ladder_pro_regular.gd"], ["bot_ladder_pro_regular.gd", "bot_ladder_pro_sharp.gd", "bot_ladder_x_regular.gd"]);
  let ran = 0;
  const ctx = { ...fakeCtx(repo), resolveGodot: () => null };
  const r = await said(() => execute(["--pack", dir, "--list"], { ctx, runBot: async () => { ran++; return ""; } }));
  assert.equal(r.code, 0); assert.equal(ran, 0);
  assert.equal(fakeCtx.last.steps[0].found, 3);
  assert.match(fakeCtx.last.steps[0].detail, /found 3 cells \(1 listed in the manifest, 2 on disk only\)/);
  assert.ok(r.lines.some((l) => /^pro_sharp .* on disk only$/.test(l)), r.lines.join("\n"));
  assert.ok(r.lines.some((l) => /^x_regular .*\(ablation cell\)$/.test(l)));
  const empty = fakePack(["tests/bot_x.gd"]);
  assert.equal(await quiet(() => execute(["--pack", empty, "--list"], { ctx: { ...fakeCtx(empty), resolveGodot: () => null } })), 1);
  assert.match(fakeCtx.last.steps[0].detail, /found 0 cells/);
});
