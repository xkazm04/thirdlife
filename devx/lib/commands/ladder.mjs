// `tl ladder`: a pack's ladder (H5/H6): every bot_ladder_<level>_<hand>.gd test the pack carries, over N seeds, as one table.
// A cell is one test; each seed is one run. A run is completed when the bot finished (tl.verify/1 line, bot.completed true),
// every other check but bot.ok passed (bot.ok false is a lost game, a sample; a script error or a watchdog is not: hunt2 B8)
// and the runner exited 0 or 1 (2 could not run, 3 watchdog). A completed run without a boolean `won` is unread: its cell
// fails (the cards' judge says the same, devx/lib/cards/hands.mjs).
// Cells found / completed are reported (docs/GATE-HONESTY.md): the command fails when a cell did not complete every seed.
// The manifest has no `ladder` key (contracts/pack.schema.json forbids unknown keys): cells are found by file name, on disk
// as well as in the manifest; a cell the manifest leaves out runs in a staged copy under .tl/ladder that is removed after
// the run (devx/lib/ladder/cells.mjs). Wins carry a Wilson 95 % interval. The verdict adds the level x hand grid, the
// inversions and order breaks in it and, with --against, a before/after (devx/lib/ladder/grid.mjs); every run writes
// .tl/ladder/<pack>/last.json for the next --against last. A ladder file (tl.ladder/1, devx/lib/ladderfile.mjs) is written
// with --save, extended with --merge, read against with --compare and printed with --print (WP-05-01, WP-05-02).
export const summary = "a pack's difficulty ladder: `tl ladder --pack <dir> [--seeds N] [--from N] [--cells a,b] [--par 1-3] [--against last|<file>] [--save|--merge|--compare <file>] [--stage]`, `tl ladder --pack <dir> --list`, `tl ladder --print <file>` (bot_ladder_* tests over N seeds; wins with a Wilson 95 % interval, grid, order, before/after, ladder files)";
import fs from "node:fs";
import path from "node:path";
import { spawn } from "node:child_process";
import * as realCtx from "../ctx.mjs";
import { usage, couldNotRun, fail, done } from "../verdict.mjs";
import { wilson } from "../cards/hands.mjs";
import { findCells, stagePack, ladderHome, readManifest } from "../ladder/cells.mjs";
import { gridOf, inversionsOf, orderBreaksOf, readBefore, compareTo, printLadder } from "../ladder/grid.mjs";
import * as lf from "../ladderfile.mjs";
export { findCells };

const USAGE = "usage: tl ladder --pack <dir> [--seeds N] [--from N] [--cells <level_hand>[,..]] [--par 1-3] [--against last|<file>] [--save <file> | --merge <file> | --compare <file>] [--stage]\n       tl ladder --pack <dir> --list [--cells ..]\n       tl ladder --print <file>";
export const PAR_MAX = 3;   // the owner's CPU rule: at most 3 Godot a command (docs/shifts/*/tools/slot.sh)

export function parseArgs(args, env = process.env) {
  const o = { pack: null, seeds: 20, from: 1, cells: null, par: env.TL_LADDER_PAR !== undefined ? Number(env.TL_LADDER_PAR) : 2 };   // the rest: only when given
  for (let i = 0; i < args.length; i++) {
    const a = args[i], val = () => { const v = args[++i]; if (v === undefined) throw new Error(`${a} needs a value`); return v; };
    const [k, inline] = a.includes("=") ? [a.slice(0, a.indexOf("=")), a.slice(a.indexOf("=") + 1)] : [a, undefined];
    const v = () => (inline !== undefined ? inline : val());
    if (k === "--pack") o.pack = v();
    else if (k === "--seeds") o.seeds = Number(v());
    else if (k === "--from") o.from = Number(v());
    else if (k === "--cells") o.cells = v().split(",").filter(Boolean);
    else if (k === "--par") o.par = Number(v());
    else if (k === "--against") o.against = v();
    else if (k === "--save" || k === "--merge" || k === "--compare" || k === "--print") o[k.slice(2)] = v();
    else if (k === "--stage" && inline === undefined) o.stage = true;   // run in a staged copy even when the manifest names every cell
    else if (k === "--list" && inline === undefined) o.list = true;     // WP-06-03: the cells and their count; starts no engine
    else throw new Error(`unknown option ${a}`);
  }
  if (["save", "merge", "compare", "print"].filter((k) => o[k] !== undefined).length > 1) throw new Error("--save, --merge, --compare and --print go one at a time");
  if (o.print !== undefined) return o;
  if (!o.pack) throw new Error("--pack is required");
  if (!(Number.isInteger(o.seeds) && o.seeds >= 1)) throw new Error("--seeds must be a whole number of at least 1");
  if (!(Number.isInteger(o.from) && o.from >= 1)) throw new Error("--from must be a whole number of at least 1");
  if (!(Number.isInteger(o.par) && o.par >= 1)) throw new Error("--par (or TL_LADDER_PAR) must be a whole number of at least 1");
  if (o.par > PAR_MAX) throw new Error(`--par (or TL_LADDER_PAR) may not pass ${PAR_MAX} (the machine rule: at most ${PAR_MAX} Godot a command)`);
  return o;
}

/** One run's report -> {done, rejected, won (true|false|null: unread), draw, gf, ga, frames, period, passes, reached, down, taps, shots, hash}
 *  or null when there is no verify line. `code`: the runner's exit code when known. */
export function readRun(stdout, code = null) {
  const line = String(stdout).split(/\r?\n/).filter((l) => l.startsWith("{")).reverse().find((l) => { try { return JSON.parse(l).schema === "tl.verify/1"; } catch { return false; } });
  if (!line) return null;
  const v = JSON.parse(line), b = v.bot?.result ?? {};
  const rejected = (v.checks ?? []).filter((c) => c.ok !== true && c.id !== "bot.ok" && c.id !== "bot.completed").map((c) => c.id);
  if (code !== null && code !== 0 && code !== 1) rejected.push(`exit ${code}`);
  const done = (v.checks ?? []).some((c) => c.id === "bot.completed" && c.ok === true) && rejected.length === 0;
  const won = typeof b.won === "boolean" ? b.won : null, gf = Number(b.goals) || 0, ga = Number(b.against) || 0;
  // a draw: a finished game not won that the pack calls a draw, or level on goals with at least one goal (a pack that reports no goals has no draws)
  const draw = won === false && (b.draw === true || (gf === ga && gf >= 1));
  return { done, rejected, won, draw, gf, ga, frames: Number(b.frames) || 0, period: Number(b.period_reached) || 0,
    passes: Number(b.passes) || 0, reached: Number(b.passes_reached) || 0, down: Number(b.down_frames) || 0, taps: Number(b.taps_lost) || 0, shots: Number(b.shots) || 0,
    ...(v.metrics?.state_hash ? { hash: v.metrics.state_hash.slice(0, 16) } : {}) };
}

/** Wins of n with a Wilson 95 % interval (devx/lib/cards/hands.mjs), in whole percent: 20 of 20 is 84..100, never 100..100. */
export function interval(w, n) {
  return { pct: n ? Math.round(100 * w / n) : 0, ...wilson(w, n) };
}

const UNREAD = (k) => `${k} run(s) have no boolean "won" in their bot result`;   // the cards' sentence (hands.mjs judgeHand)

/** Pure core: cells x seeds [from, from+seeds) through runBot(cell, seed, packDir) -> Promise<stdout | {stdout, code}>. -> rows */
export async function ladder(cells, seeds, par, runBot, packDir = undefined, from = 1, now = Date.now) {
  const jobs = [];
  for (const c of cells) for (let s = from; s < from + seeds; s++) jobs.push({ c, s });
  const got = new Map(cells.map((c) => [c.cell, []])), ms = new Map(cells.map((c) => [c.cell, 0]));
  let i = 0;
  await Promise.all(Array.from({ length: Math.min(par, jobs.length) }, async () => {
    while (i < jobs.length) {
      const j = jobs[i++], t0 = now(), got1 = await runBot(j.c, j.s, packDir);
      ms.set(j.c.cell, ms.get(j.c.cell) + (now() - t0));
      got.get(j.c.cell).push({ seed: j.s, r: typeof got1 === "string" ? readRun(got1) : readRun(got1?.stdout ?? "", got1?.code ?? null) });
    }
  }));
  return cells.map((c) => {
    const runs = got.get(c.cell).sort((a, b) => a.seed - b.seed), okx = runs.filter((x) => x.r && x.r.done), ok = okx.map((x) => x.r);
    const n = ok.length, sum = (k) => ok.reduce((a, r) => a + r[k], 0), w = ok.filter((r) => r.won === true).length;
    return { ...c, found: seeds, completed: n, wins: w, ...interval(w, n), unread: ok.filter((r) => r.won === null).length,
      gf: n ? +(sum("gf") / n).toFixed(2) : 0, ga: n ? +(sum("ga") / n).toFixed(2) : 0, frames: n ? Math.round(sum("frames") / n) : 0,
      draws: ok.filter((r) => r.draw).length, taps_lost: sum("taps"), shots: sum("shots"), period2: ok.filter((r) => r.period >= 2).length, passes: sum("passes"), reached: sum("reached"),
      down_pct: +(100 * sum("down") / Math.max(1, sum("frames"))).toFixed(2), ms: ms.get(c.cell), seconds: +(ms.get(c.cell) / 1000).toFixed(2),
      missing: runs.filter((x) => !x.r || !x.r.done).map((x) => x.seed),
      rejected: runs.filter((x) => x.r && x.r.rejected.length).map((x) => `${x.seed}: ${x.r.rejected.join("+")}`),
      runs: okx.filter((x) => x.r.won !== null).map((x) => ({ seed: x.seed, won: x.r.won, gf: x.r.gf, ga: x.r.ga, frames: x.r.frames, ...(x.r.hash ? { hash: x.r.hash } : {}) })) };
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

/** The cell table: hockey's four columns only when some cell reports one of them. */
function printTable(log, rows) {
  const hockey = rows.some((r) => r.period2 || r.passes || r.reached || r.down_pct || r.shots);
  log(`level      hand      wins          win % (Wilson 95 %)  draws  for:against   frames  taps lost  s/cell${hockey ? "  period 2  passes reached  down %  his shots" : ""}`);
  for (const r of rows) log(`${r.level.padEnd(10)} ${r.hand.padEnd(9)} ${String(r.wins).padStart(3)} of ${String(r.completed).padEnd(4)}  ${String(r.pct).padStart(3)} (${r.lo}..${r.hi})`.padEnd(60) +
    `${String(r.draws).padEnd(7)}${`${r.gf.toFixed(2)} : ${r.ga.toFixed(2)}`.padEnd(14)}${String(r.frames).padStart(6)}  ${String(r.taps_lost).padEnd(11)}${String(r.seconds).padEnd(8)}` +
    (hockey ? `${String(r.period2).padStart(3)}/${r.completed}`.padEnd(10) + `${r.reached}/${r.passes}`.padEnd(16) + `${String(r.down_pct).padEnd(8)}${r.shots}` : ""));
}

/** deps = {ctx, runBot, git, env}: the test seams. Returns the exit code. */
export async function execute(args, deps = {}) {
  const ctx = deps.ctx ?? realCtx;
  let o;
  try { o = parseArgs(args, deps.env ?? process.env); } catch (e) { return usage("ladder", `tl ladder: ${e.message}\n${USAGE}`); }
  if (o.print !== undefined) {
    const file = path.resolve(ctx.REPO, o.print);
    let lad;
    try { lad = lf.readFile(file); } catch (e) { return couldNotRun("ladder", `tl ladder: --print ${o.print}: ${e.code === "ENOENT" ? `no file ${file}` : e.message}`); }
    console.log(lf.printTable(lad));
    return done("ladder", { print: o.print, pack: lad.pack, cells: lad.cells.length });
  }
  const packDir = path.resolve(ctx.REPO, o.pack);
  if (!fs.existsSync(path.join(packDir, "pack.json"))) return couldNotRun("ladder", `tl ladder: no pack.json in ${packDir}`);
  const home = ladderHome(ctx.REPO, packDir), manifest = readManifest(packDir), folder = path.relative(ctx.REPO, packDir).split(path.sep).join("/");
  const git = (deps.git ?? lf.gitInfo)(ctx.REPO, packDir);
  // everything that can refuse is read before anything runs: a refusal runs nothing
  let before = null, old = null;
  if (o.against) {
    const file = o.against === "last" ? path.join(home, "last.json") : path.resolve(ctx.REPO, o.against);
    try { before = readBefore(file); } catch (e) { return couldNotRun("ladder", `tl ladder: --against ${o.against}: ${e.code === "ENOENT" ? `no file ${file}` : e.message}`); }
  }
  const fileArg = o.merge ?? o.compare;
  if (fileArg !== undefined) {
    try { old = lf.readFile(path.resolve(ctx.REPO, fileArg)); } catch (e) { return couldNotRun("ladder", `tl ladder: ${o.merge !== undefined ? "--merge" : "--compare"} ${fileArg}: ${e.code === "ENOENT" ? "no such file" : e.message}`); }
  }
  const cells = findCells(packDir, o.cells);
  if (o.list) {   // WP-06-03: what tl ladder would run, from the files alone
    for (const c of cells) console.log(`${c.cell.padEnd(28)} ${c.level.padEnd(14)} ${c.hand.padEnd(9)} ${c.listed ? "listed" : "on disk only"}${c.rung ? "" : "  (ablation cell)"}`);
    const n = cells.length, listed = cells.filter((c) => c.listed).length;
    return ctx.printVerdict("ladder", [{ id: "ladder:list", ok: n > 0, ms: 0, found: n, completed: n,
      detail: n ? `found ${n} cells (${listed} listed in the manifest, ${n - listed} on disk only)` : `no bot_ladder_* test in ${path.join(o.pack, "pack.json")} or ${path.join(o.pack, "tests")}: found 0 cells` }],
      { pack: o.pack, cells_found: n, list: cells.map((c) => ({ cell: c.cell, level: c.level, hand: c.hand, listed: c.listed, rung: c.rung })) });
  }
  if (o.merge !== undefined) {
    const why = lf.mergeRefusal(old, { manifest, git });
    if (why) return fail("ladder", `tl ladder: --merge refused: ${why}`);
    const twice = lf.overlaps(old, cells.map((c) => ({ cell: c.cell, runs: Array.from({ length: o.seeds }, (_, k) => ({ seed: o.from + k })) })));
    if (twice.length) return fail("ladder", `tl ladder: --merge refused: seeds already in the file (${twice.slice(0, 6).join(", ")}${twice.length > 6 ? ", ..." : ""}); start after them with --from`);
  }
  if (!deps.runBot && !ctx.resolveGodot()) return couldNotRun("ladder", "tl ladder: Godot not found (tl doctor)");
  const runBot = deps.runBot ?? realRunBot(ctx);
  const t0 = Date.now();
  let where = { dir: packDir, staged: false, drop: () => {} }, rows = [], recheck = [];
  try {
    if (cells.length) where = stagePack(ctx.REPO, packDir, cells, o.stage === true);
    if (where.staged) console.log(`ladder: ${cells.filter((c) => !c.listed).length} cells are not in the manifest; running on a copy at ${where.dir}`);
    if (o.merge !== undefined) {   // the kernel, a kit or a rig may have changed under an unchanged pack: one stored seed a cell must hash as stored
      for (const c of cells) {
        const s = old.cells.find((x) => x.cell === c.cell)?.runs.find((r) => r.hash);
        if (!s) continue;
        const [r] = await ladder([c], 1, 1, runBot, where.dir, s.seed);
        const now = r.runs[0]?.hash;
        if (now !== s.hash) recheck.push(`${c.cell} seed ${s.seed}: ${s.hash} then, ${now ?? "no completed run"} now`);
      }
    }
    if (!recheck.length) rows = cells.length ? await ladder(cells, o.seeds, o.par, runBot, where.dir, o.from) : [];
  } finally { where.drop(); }
  if (recheck.length) return fail("ladder", `tl ladder: --merge refused: a stored seed no longer hashes as stored (something outside the pack changed): ${recheck.join("; ")}`);
  printTable((s) => console.log(s), rows);
  const steps = rows.map((r) => ({ id: `ladder:${r.cell}`, ok: r.completed === r.found && r.unread === 0, ms: r.ms, found: r.found, completed: r.completed,
    detail: `${r.wins} of ${r.completed} won (${r.pct} %, Wilson 95 % ${r.lo}..${r.hi}) through the ${r.hand} hand, seeds ${o.from}..${o.from + o.seeds - 1}${r.unread ? `; ${UNREAD(r.unread)}` : ""}${r.missing.length ? `; seeds not completed: ${r.missing.join(",")}` : ""}${r.rejected.length ? ` (rejected by the verifier: ${r.rejected.join("; ")})` : ""}` }));
  if (!steps.length) steps.push({ id: "ladder", ok: false, ms: 0, found: 0, completed: 0, detail: `no bot_ladder_* test in ${path.join(o.pack, "pack.json")} or ${path.join(o.pack, "tests")}: found 0 cells` });
  const complete = rows.filter((r) => r.completed === r.found && r.unread === 0);
  const { grid, other } = gridOf(rows), inversions = inversionsOf(grid), orderBreaks = orderBreaksOf(grid), compare = before ? compareTo(before, rows) : null;
  printLadder((s) => console.log(s), { grid, other, inversions, compare, orderBreaks });
  if (rows.length) {
    fs.mkdirSync(home, { recursive: true });
    fs.writeFileSync(path.join(home, "last.json"), JSON.stringify({ pack: o.pack, seeds: o.seeds, cells: rows.map((r) => ({ cell: r.cell, wins: r.wins, n: r.completed })) }, null, 2) + "\n");
  }
  const extra = {};
  if (o.save !== undefined || o.merge !== undefined) {   // a stopped run is never a pass: an incomplete ladder is never written
    const which = o.save !== undefined ? "--save" : "--merge", file = path.resolve(ctx.REPO, o.save ?? o.merge);
    if (!rows.length || complete.length < rows.length) steps.push({ id: "ladder:file", ok: false, ms: 0, detail: `${which} refused: ${rows.length - complete.length} of ${rows.length} cells incomplete; ${file} not written` });
    else {
      const lad = o.save !== undefined ? lf.build({ manifest, folder, git, par: o.par, rows }) : lf.merge(old, rows, git);
      lf.writeFile(file, lad);
      steps.push({ id: "ladder:file", ok: true, ms: 0, detail: `${which} ${path.relative(ctx.REPO, file).split(path.sep).join("/")}: ${lad.cells.length} cells, ${lad.cells.map((c) => c.completed).join("/")} seeds` });
      extra.file = path.relative(ctx.REPO, file).split(path.sep).join("/");
    }
  }
  if (old && o.compare !== undefined) {
    const cmp = lf.compare(old, rows), word = lf.compareWord(cmp);
    for (const c of cmp) console.log(`${c.cell.padEnd(26)} ${c.before.wins} of ${c.before.n} (${c.before.lo}..${c.before.hi}) -> ${c.now.wins} of ${c.now.n} (${c.now.lo}..${c.now.hi})  ${c.delta >= 0 ? "+" : ""}${c.delta} wins; seeds in both ${c.seeds_both}, same hash ${c.same_hash}, same result ${c.same_result}${c.moved ? "; moved" : ""}${c.word ? `; ${c.word}` : ""}`);
    console.log(`compare ${o.compare}: ${cmp.length} cells in both${word ? `; ${word}` : ""}`);
    extra.compare_file = { file: o.compare, cells: cmp, ...(word ? { word } : {}) };
  }
  return ctx.printVerdict("ladder", steps, { pack: o.pack, seeds: o.seeds, from: o.from, par: o.par, cells_found: rows.length, cells_completed: complete.length, ms: Date.now() - t0,
    ...(where.staged ? { staged: path.relative(ctx.REPO, where.dir).split(path.sep).join("/") } : {}),
    cells: rows.map(({ missing, rejected, test, listed, ms, ...r }) => r), grid, other, inversions, order_breaks: orderBreaks, ...(compare ? { compare } : {}), ...extra });
}

export async function run(args, ctx) { return execute(args, { ctx }); }
