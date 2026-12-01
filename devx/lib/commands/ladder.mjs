// `tl ladder`: a pack's ladder (H5/H6): every bot_ladder_<level>_<hand>.gd test the pack carries, over N seeds, as one table.
// A cell is one test; each seed is one run. A run is completed when the bot finished (tl.verify/1 line, bot.completed true),
// every other check but bot.ok passed (bot.ok false is a lost game, a sample; a script error or a watchdog is not: hunt2 B8)
// and the runner exited 0 or 1 (2 could not run, 3 watchdog).
// Cells found / completed are reported (docs/GATE-HONESTY.md): the command fails when a cell did not complete every seed.
// The manifest has no `ladder` key (contracts/pack.schema.json forbids unknown keys): cells are found by file name, on disk
// as well as in the manifest; a cell the manifest leaves out runs in a staged copy (devx/lib/ladder/cells.mjs). The verdict
// adds the level x hand grid, the inversions in it and, with --against, a before/after (devx/lib/ladder/grid.mjs); every
// run writes .tl/ladder/<pack>/last.json for the next --against last.
export const summary = "a pack's difficulty ladder: `tl ladder --pack <dir> [--seeds N] [--cells a,b] [--par N] [--against last|<file>] [--stage]` (bot_ladder_* tests over N seeds; wins with a 95 % interval, grid, inversions, before/after)";
import fs from "node:fs";
import path from "node:path";
import { spawn } from "node:child_process";
import * as realCtx from "../ctx.mjs";
import { usage, couldNotRun } from "../verdict.mjs";
import { findCells, stagePack, ladderHome } from "../ladder/cells.mjs";
import { gridOf, inversionsOf, readBefore, compareTo, printLadder } from "../ladder/grid.mjs";
export { findCells };

const USAGE = "usage: tl ladder --pack <dir> [--seeds N] [--cells <level_hand>[,..]] [--par N] [--against last|<file>] [--stage]";

export function parseArgs(args) {
  const o = { pack: null, seeds: 20, cells: null, par: 6 };   // against, stage: only when given
  for (let i = 0; i < args.length; i++) {
    const a = args[i], val = () => { const v = args[++i]; if (v === undefined) throw new Error(`${a} needs a value`); return v; };
    const [k, inline] = a.includes("=") ? [a.slice(0, a.indexOf("=")), a.slice(a.indexOf("=") + 1)] : [a, undefined];
    const v = () => (inline !== undefined ? inline : val());
    if (k === "--pack") o.pack = v();
    else if (k === "--seeds") o.seeds = Number(v());
    else if (k === "--cells") o.cells = v().split(",").filter(Boolean);
    else if (k === "--par") o.par = Number(v());
    else if (k === "--against") o.against = v();
    else if (k === "--stage" && inline === undefined) o.stage = true;   // run in a staged copy even when the manifest names every cell
    else throw new Error(`unknown option ${a}`);
  }
  if (!o.pack) throw new Error("--pack is required");
  if (!(o.seeds >= 1)) throw new Error("--seeds must be at least 1");
  if (!(o.par >= 1)) throw new Error("--par must be at least 1");
  return o;
}

/** One run's report -> {done, rejected, won, gf, ga, frames, period, passes, reached, down, hash} or null when there is no verify line.
 *  `code`: the runner's exit code when known. */
export function readRun(stdout, code = null) {
  const line = String(stdout).split(/\r?\n/).filter((l) => l.startsWith("{")).reverse().find((l) => { try { return JSON.parse(l).schema === "tl.verify/1"; } catch { return false; } });
  if (!line) return null;
  const v = JSON.parse(line), b = v.bot?.result ?? {};
  const rejected = (v.checks ?? []).filter((c) => c.ok !== true && c.id !== "bot.ok" && c.id !== "bot.completed").map((c) => c.id);
  if (code !== null && code !== 0 && code !== 1) rejected.push(`exit ${code}`);
  const done = (v.checks ?? []).some((c) => c.id === "bot.completed" && c.ok === true) && rejected.length === 0;
  return { done, rejected, won: b.won === true, gf: Number(b.goals) || 0, ga: Number(b.against) || 0, frames: Number(b.frames) || 0, period: Number(b.period_reached) || 0,
    passes: Number(b.passes) || 0, reached: Number(b.passes_reached) || 0, down: Number(b.down_frames) || 0, taps: Number(b.taps_lost) || 0, shots: Number(b.shots) || 0, hash: v.metrics?.state_hash?.slice(0, 16) };
}

/** Wins of n with a 95 % interval (normal approximation), in whole percent. */
export function interval(w, n) {
  const p = n ? w / n : 0, h = n ? 1.96 * Math.sqrt(p * (1 - p) / n) : 0;
  return { pct: Math.round(p * 100), lo: Math.round(Math.max(0, p - h) * 100), hi: Math.round(Math.min(1, p + h) * 100) };
}

/** Pure core: cells x seeds through runBot(cell, seed, packDir) -> Promise<stdout>. -> rows */
export async function ladder(cells, seeds, par, runBot, packDir = undefined) {
  const jobs = [];
  for (const c of cells) for (let s = 1; s <= seeds; s++) jobs.push({ c, s });
  const got = new Map(cells.map((c) => [c.cell, []]));
  let i = 0;
  await Promise.all(Array.from({ length: Math.min(par, jobs.length) }, async () => {
    while (i < jobs.length) {
      const j = jobs[i++], got1 = await runBot(j.c, j.s, packDir);   // a string (stdout) or {stdout, code}
      got.get(j.c.cell).push({ seed: j.s, r: typeof got1 === "string" ? readRun(got1) : readRun(got1?.stdout ?? "", got1?.code ?? null) });
    }
  }));
  return cells.map((c) => {
    const runs = got.get(c.cell).sort((a, b) => a.seed - b.seed), ok = runs.filter((x) => x.r && x.r.done).map((x) => x.r);
    const n = ok.length, sum = (k) => ok.reduce((a, r) => a + r[k], 0), w = ok.filter((r) => r.won).length;
    return { ...c, found: seeds, completed: n, wins: w, ...interval(w, n), gf: n ? +(sum("gf") / n).toFixed(2) : 0, ga: n ? +(sum("ga") / n).toFixed(2) : 0,
      frames: n ? Math.round(sum("frames") / n) : 0, draws: ok.filter((r) => r.gf === r.ga).length, taps_lost: sum("taps"), shots: sum("shots"), period2: ok.filter((r) => r.period >= 2).length, passes: sum("passes"), reached: sum("reached"),
      down_pct: +(100 * sum("down") / Math.max(1, sum("frames"))).toFixed(2), missing: runs.filter((x) => !x.r || !x.r.done).map((x) => x.seed),
      rejected: runs.filter((x) => x.r && x.r.rejected.length).map((x) => `${x.seed}: ${x.r.rejected.join("+")}`),
      hashes: runs.filter((x) => x.r && x.r.done && x.r.hash).map((x) => x.r.hash) };
  });
}

function realRunBot(ctx) {
  const sh = process.platform === "win32" && fs.existsSync("C:/Program Files/Git/bin/bash.exe") ? "C:/Program Files/Git/bin/bash.exe" : "bash";
  const godot = ctx.resolveGodot();
  return (c, seed, packDir) => new Promise((res) => {
    const p = spawn(sh, [path.join(ctx.ENGINE, "tools", "tl.sh"), "bot", `--pack=${packDir}`, `--test=${c.test}`, `--seed=${seed}`],
      { cwd: ctx.REPO, env: { ...process.env, TL_QUIET: "1", ...(godot ? { TL_GODOT: godot } : {}) } });
    let out = "";
    p.stdout.on("data", (d) => (out += d));
    p.stderr.on("data", () => {});
    p.on("error", () => res({ stdout: "", code: 2 }));
    p.on("close", (code) => res({ stdout: out, code }));
  });
}

/** deps = {ctx, runBot}: the test seam. Returns the exit code. */
export async function execute(args, deps = {}) {
  const ctx = deps.ctx ?? realCtx;
  let o;
  try { o = parseArgs(args); } catch (e) { return usage("ladder", `tl ladder: ${e.message}\n${USAGE}`); }
  const packDir = path.resolve(ctx.REPO, o.pack);
  if (!fs.existsSync(path.join(packDir, "pack.json"))) return couldNotRun("ladder", `tl ladder: no pack.json in ${packDir}`);
  const home = ladderHome(ctx.REPO, packDir);
  let before = null;   // read before anything runs: an --against that cannot be read runs nothing (exit 2)
  if (o.against) {
    const file = o.against === "last" ? path.join(home, "last.json") : path.resolve(ctx.REPO, o.against);
    try { before = readBefore(file); } catch (e) { return couldNotRun("ladder", `tl ladder: --against ${o.against}: ${e.code === "ENOENT" ? `no file ${file}` : e.message}`); }
  }
  const cells = findCells(packDir, o.cells);
  if (!deps.runBot && !ctx.resolveGodot()) return couldNotRun("ladder", "tl ladder: Godot not found (tl doctor)");
  const t0 = Date.now();
  const where = cells.length ? stagePack(ctx.REPO, packDir, cells, o.stage === true) : { dir: packDir, staged: false };
  if (where.staged) console.log(`staged: ${where.dir} (the house manifest names ${cells.filter((c) => c.listed).length} of these ${cells.length} cells)`);
  const rows = cells.length ? await ladder(cells, o.seeds, o.par, deps.runBot ?? realRunBot(ctx), where.dir) : [];
  console.log(`level      hand      wins          win % (95 %)   goals for:against  frames  period 2  passes reached  down %  draws  taps lost  his shots`);
  for (const r of rows) console.log(`${r.level.padEnd(10)} ${r.hand.padEnd(9)} ${String(r.wins).padStart(3)} of ${String(r.completed).padEnd(4)}  ${String(r.pct).padStart(3)} (${r.lo}..${r.hi})`.padEnd(54) +
    `${r.gf.toFixed(2)} : ${r.ga.toFixed(2)}`.padEnd(19) + `${String(r.frames).padStart(6)}  ${String(r.period2).padStart(3)}/${r.completed}   ${r.reached}/${r.passes}`.padEnd(30) + `${String(r.down_pct).padEnd(7)}${String(r.draws).padEnd(7)}${String(r.taps_lost).padEnd(11)}${r.shots}`);
  const steps = rows.map((r) => ({ id: `ladder:${r.cell}`, ok: r.completed === r.found, ms: 0, found: r.found, completed: r.completed,
    detail: `${r.wins} of ${r.completed} won (${r.pct} %, ${r.lo}..${r.hi}) through the ${r.hand} hand${r.missing.length ? `; seeds not completed: ${r.missing.join(",")}` : ""}${r.rejected.length ? ` (rejected by the verifier: ${r.rejected.join("; ")})` : ""}` }));
  if (!steps.length) steps.push({ id: "ladder", ok: false, ms: 0, found: 0, completed: 0, detail: `no bot_ladder_* test in ${path.join(o.pack, "pack.json")} or ${path.join(o.pack, "tests")}: found 0 cells` });
  const cellsDone = rows.filter((r) => r.completed === r.found).length;
  const { grid, other } = gridOf(rows), inversions = inversionsOf(grid), compare = before ? compareTo(before, rows) : null;
  printLadder((s) => console.log(s), { grid, other, inversions, compare });
  if (rows.length) {
    fs.mkdirSync(home, { recursive: true });
    fs.writeFileSync(path.join(home, "last.json"), JSON.stringify({ pack: o.pack, seeds: o.seeds, cells: rows.map((r) => ({ cell: r.cell, wins: r.wins, n: r.completed })) }, null, 2) + "\n");
  }
  return ctx.printVerdict("ladder", steps, { pack: o.pack, seeds: o.seeds, cells_found: rows.length, cells_completed: cellsDone, ms: Date.now() - t0,
    ...(where.staged ? { staged: path.relative(ctx.REPO, where.dir).split(path.sep).join("/") } : {}),
    cells: rows.map(({ missing, rejected, test, listed, ...r }) => r), grid, other, inversions, ...(compare ? { compare } : {}) });
}

export async function run(args, ctx) { return execute(args, { ctx }); }
