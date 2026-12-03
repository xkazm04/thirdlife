#!/usr/bin/env node
// Third Life rink core, LAB (WP-01-02, night of 2 Dec 2026): a pack's cartridge through the lab. The ladder and the verb matrix of any
// rink cartridge (a house game's `data/<name>.cartridge.json` and its `<name>.rules.json`), at 100 or more seeds, without Godot.
//
//   node engine/cores/rink/lab/pack_cells.mjs <file.cartridge.json> [--rules <file.rules.json>] --set ladder|matrix|matrix@<level>|<cell ids>, comma-joined
//        [--seeds 1-100] [--jobs 4] [--out .tl/packcells/<name>-<hash>] [--json <file>] [--verbs shoot,pass,...]
//        [--against <before.cartridge.json>] [--against-rules <file>|none] [--against-out <dir of an earlier read>]
//
// The cartridge is validated (engine/cores/rink/schema/validate.mjs), written with its rules beside it into a scratch copy of the
// native content as Cartridges/tlpack.cartridge.json (+ tlpack.rules.json), and played by rinklab.exe (rinklab-thirdlife.exe when a
// rules file is given: the rule-patched core). Cell ids are lane K8's (experiments/run.mjs):
//   <level>.<hand>[.x-<verb>[+verb]][.only-<verb>[+verb]|none][.k-<verb>]   level rookie|pro|all_star; hand novice|regular|good (thirdjam's
//   scripted playtester, with sprint) or plan-novice|plan-regular|plan-good (K8's planning hand, lab_plan.h); x-idle = no input at all.
// One row a cell: wins % with one standard error, goals for and against a match, goals walked in a match (both sides: a carried puck
// over the line), the human's carries that ended in a goal of his side (lab carry_end.goal: K8's human_walk_goals_match, which
// counts a carry ended by a shot that scored too), the human's knockdowns a match, a carry's seconds, takes with and without a key a minute.
// A matrix cell (x- or only-) is also paired, seed by seed, against the full hand of the same level (pro.plan-regular for the planning
// hand's cells): the mean difference in wins (points) and goal difference with one standard error, `*` at two standard errors.
// --against plays the same cells on a second pair (the cartridge before a change) and prints each cell before -> after, paired.
// Raw lines are kept under --out (by default a folder named by the hash of what the lab reads) and reused when complete.
// A cell that did not complete every seed is no result: FAIL, exit 1. exit 2 = could not run (no exe, refused cartridge, bad option).
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { cfg, runAll, readCell, summarize, paired } from "./cells.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..", "..", "..", "..");
const CONTENT = path.join(ROOT, "engine", "cores", "rink", "native", "content");
const LEVELS = ["rookie", "pro", "all_star"];
const NAME = "tlpack";

function notRun(why) { console.log(`NOT RUN  pack_cells: ${why}`); console.log(JSON.stringify({ tool: "tl.rink.packcells/1", ok: false, ran: false, why })); process.exit(2); }

const argv = process.argv.slice(2);
const VALUED = ["--rules", "--set", "--seeds", "--jobs", "--out", "--json", "--verbs", "--against", "--against-rules", "--against-out"];
const opts = {}; const pos = [];
for (let i = 0; i < argv.length; i++) {
  if (VALUED.includes(argv[i])) { if (argv[i + 1] === undefined) notRun(`${argv[i]} needs a value`); opts[argv[i].slice(2)] = argv[++i]; }
  else if (argv[i].startsWith("-")) notRun(`unknown option ${argv[i]}`);
  else pos.push(argv[i]);
}
const file = pos[0];
if (!file || pos.length > 1) notRun("usage: pack_cells.mjs <file.cartridge.json> [--rules <file>] --set ladder|matrix|<ids> [--seeds 1-100] [--jobs 4] [--against <file>]");
if (!fs.existsSync(file)) notRun(`${file} not found`);
if (opts.rules && !fs.existsSync(opts.rules)) notRun(`${opts.rules} not found`);
if (opts.against && !fs.existsSync(opts.against)) notRun(`${opts.against} (--against) not found`);
if (opts["against-rules"] && !opts.against) notRun("--against-rules needs --against");
if (opts["against-out"] && !opts.against) notRun("--against-out needs --against");
const againstRules = opts["against-rules"] === "none" ? "" : opts["against-rules"] ?? opts.rules ?? "";
if (againstRules && !fs.existsSync(againstRules)) notRun(`${againstRules} (--against-rules) not found`);
const SEEDS = opts.seeds || "1-100";
if (!/^\d+(-\d+)?$/.test(SEEDS)) notRun(`--seeds ${SEEDS}: a range a-b`);
const nSeeds = (() => { const [a, b] = SEEDS.split("-").map(Number); return (b ?? a) - a + 1; })();
const JOBS = Math.max(1, Number(opts.jobs || 4));

// The cells. The matrix: K8's planning hand (regular) at pro without one verb, and with that verb only (skating plus it), against the full hand.
const VERBS = (opts.verbs || "shoot,pass,check,poke,lift,sprint,stop,deke,spin,lift+check+poke").split(",").map((v) => v.trim()).filter(Boolean);
// An only-cell keeps the verbs a key needs to act at all: the planning hand's shots also need `tap` or `charge`, and its deke
// needs `tap` (lab_plan.cpp Allowed: -only=shoot alone removes every shot intent and plays only-none match for match).
const ONLY_GROUP = { shoot: "shoot+tap+charge", deke: "deke+tap" };
function setIds(name) {
  if (name.includes(",")) return name.split(",").map((s) => s.trim()).filter(Boolean).flatMap(setIds);
  if (name === "ladder") return LEVELS.flatMap((l) => [`${l}.regular.x-idle`, `${l}.novice`, `${l}.regular`, `${l}.good`, `${l}.plan-novice`, `${l}.plan-regular`, `${l}.plan-good`]);
  const m = /^matrix(?:@(rookie|pro|all_star))?$/.exec(name);   // matrix = matrix@pro; matrix@all_star where pro is saturated
  if (m) { const l = m[1] || "pro"; return [`${l}.plan-regular`, ...VERBS.map((v) => `${l}.plan-regular.x-${v}`), `${l}.plan-regular.only-none`, ...VERBS.filter((v) => !v.includes("+")).map((v) => `${l}.plan-regular.only-${ONLY_GROUP[v] ?? v}`)]; }
  return [name];
}
const HANDS = new Set(["novice", "regular", "good"]);
function cellOf(id) {
  const [level, hand, ...rest] = id.split(".");
  if (!LEVELS.includes(level) || !hand) notRun(`cell ${id}: <level>.<hand>[.x-..|.only-..|.k-..] (levels ${LEVELS.join(", ")})`);
  const c = { id, level, player: "regular", plan: "", remove: "", only: "", signal: "" };
  if (hand.startsWith("plan-")) { c.plan = hand.slice(5); if (!HANDS.has(c.plan)) notRun(`cell ${id}: unknown planning hand ${c.plan}`); }
  else { if (!HANDS.has(hand)) notRun(`cell ${id}: unknown hand ${hand}`); c.player = hand; }
  for (const r of rest) {
    if (r.startsWith("x-")) c.remove = r.slice(2).replace(/\+/g, ",");
    else if (r.startsWith("only-")) c.only = r.slice(5).replace(/\+/g, ",");
    else if (r.startsWith("k-")) { c.remove = r.slice(2).replace(/\+/g, ","); c.extra = ["-plankeep"]; }
    else notRun(`cell ${id}: unknown part ${r}`);
  }
  return c;
}
/** The full hand a matrix cell is paired against: the same level and hand with nothing taken away; undefined for a full hand. */
const refOf = (c) => (c.remove || c.only) && c.remove !== "idle" ? `${c.level}.${c.plan ? "plan-" + c.plan : c.player}` : undefined;

const ids = [...new Set(setIds(opts.set || "ladder"))];
const cells = ids.map(cellOf);
for (const c of cells) { const ref = refOf(c); if (ref && !ids.includes(ref)) { ids.push(ref); cells.push(cellOf(ref)); } }

const { validateCartridgeText } = await import(pathToFileURL(path.join(ROOT, "engine", "cores", "rink", "schema", "validate.mjs")).href);
const sha = (...parts) => { const h = crypto.createHash("sha1"); for (const p of parts) h.update(p).update("\0"); return h.digest("hex").slice(0, 12); };

/** One side: a cartridge and its rules in a scratch content folder, its exe; raw lines under <out>/raw. */
function sideOf(cartFile, rulesFile, outOpt) {
  const text = fs.readFileSync(cartFile, "utf8");
  const v = validateCartridgeText(text);
  if (!v.ok) { console.log(`FAIL  pack_cells: ${path.basename(cartFile)} is refused by thirdjam's validator: ${v.errors.slice(0, 3).join("; ")}`); process.exit(2); }
  const exe = path.join(HERE, "bin", rulesFile ? "rinklab-thirdlife.exe" : "rinklab.exe");
  if (!fs.existsSync(exe)) notRun(`${path.relative(ROOT, exe)} is not built (bash engine/tools/rink.sh ${rulesFile ? "lab-build-thirdlife" : "lab-build"})`);
  const rulesText = rulesFile ? fs.readFileSync(rulesFile, "utf8") : "";
  const key = sha(text, rulesText, fs.readFileSync(exe));
  const base = path.basename(cartFile).replace(/\.cartridge\.json$/, "");
  const dir = path.resolve(ROOT, outOpt || path.join(".tl", "packcells", `${base}-${key}`));
  const content = path.join(dir, "content");
  const cdir = path.join(content, "Cartridges");
  if (!fs.existsSync(path.join(cdir, `${NAME}.cartridge.json`))) {
    fs.rmSync(content, { recursive: true, force: true });
    fs.cpSync(CONTENT, content, { recursive: true });
    fs.writeFileSync(path.join(cdir, `${NAME}.cartridge.json`), text);
    if (rulesFile) fs.writeFileSync(path.join(cdir, `${NAME}.rules.json`), rulesText);
    fs.writeFileSync(path.join(dir, "what.json"), JSON.stringify({ cartridge: path.relative(ROOT, path.resolve(cartFile)).replace(/\\/g, "/"), rules: rulesFile ? path.relative(ROOT, path.resolve(rulesFile)).replace(/\\/g, "/") : undefined, exe: path.basename(exe), key }, null, 1) + "\n");
  }
  return { file: cartFile, rules: rulesFile, exe, key, dir, content, raw: path.join(dir, "raw") };
}

async function play(side) {
  cfg.exe = side.exe; cfg.content = side.content; cfg.cartridge = NAME; cfg.extra = [];
  const complete = (c) => { const rows = readCell(path.join(side.raw, `${c.id}.${SEEDS}.jsonl`)); return rows.size === nSeeds && [...rows.values()].every((x) => x.pt && x.lab); };
  const todo = cells.filter((c) => !complete(c));
  if (todo.length) {
    console.log(`play  ${path.basename(side.file)}${side.rules ? " + " + path.basename(side.rules) : ""}: ${todo.length} of ${cells.length} cells x ${nSeeds} seeds (${JOBS} lab processes)`);
    const res = await runAll(todo, SEEDS, side.raw, JOBS);
    const bad = res.filter((r) => r.code !== 0);
    if (bad.length) { console.log(`FAIL  pack_cells: ${bad.length} cells exited non-zero (${bad.map((b) => b.cell.id).join(", ")}): a stopped run is never a pass`); process.exit(1); }
  } else console.log(`cached  ${path.basename(side.file)}: all ${cells.length} cells (${path.relative(ROOT, side.dir)})`);
  const out = {};
  for (const c of cells) {
    const rows = readCell(path.join(side.raw, `${c.id}.${SEEDS}.jsonl`));
    const s = summarize(rows);
    if (s.n !== nSeeds) { console.log(`FAIL  pack_cells: cell ${c.id} has ${s.n} of ${nSeeds} matches: a stopped run is never a pass`); process.exit(1); }
    const v = [...rows.values()];
    // goals_walk and the takes are counted by the thirdlife lab only (rinklab-thirdlife.exe): absent = not measured, never 0
    s.walked_match = v.every((x) => x.lab.goals_walk) ? Number((v.reduce((t, x) => t + x.lab.goals_walk[0] + x.lab.goals_walk[1], 0) / v.length).toFixed(3)) : null;
    s.gf_match = Number((v.reduce((t, x) => t + x.pt.goals[0], 0) / v.length).toFixed(2));
    s.ga_match = Number((v.reduce((t, x) => t + x.pt.goals[1], 0) / v.length).toFixed(2));
    out[c.id] = { rows, s };
  }
  return out;
}

const win = (x) => (x.pt.result === "win" ? 100 : 0);
const gdf = (x) => x.pt.goals[0] - x.pt.goals[1];
const star = (p) => (p.se > 0 && Math.abs(p.d) >= 2 * p.se ? "*" : "");
const pw = (p) => `${p.d >= 0 ? "+" : ""}${p.d.toFixed(1)}${star(p)} (±${p.se.toFixed(1)})`;
const pg = (p) => `${p.d >= 0 ? "+" : ""}${p.d.toFixed(2)}${star(p)} (±${p.se.toFixed(2)})`;

function rowOf(res, id) {
  const s = res[id].s;
  return { win_pct: s.win_pct, win_se: s.win_se, gf: s.gf_match, ga: s.ga_match, walked_match: s.walked_match, carries_to_goal_match: s.human_walk_goals_match,
    human_knockdowns_match: s.human_knockdowns_match, carry_s: s.carry_s, takes_key_min: s.takes_key_min, takes_nokey_min: s.takes_nokey_min,
    shots_min: s.shots_min, passes_min: s.passes_min, match_s: s.match_s };
}
const nm = (x, d) => (x === null || x === undefined || Number.isNaN(x) ? "-" : Number(x).toFixed(d));
const fmt = (r) => `${String(r.win_pct.toFixed(1)).padStart(5)} ±${r.win_se.toFixed(1).padEnd(4)} | ${r.gf.toFixed(2)} - ${r.ga.toFixed(2)} | ${nm(r.walked_match, 2).padStart(5)} | ${String(r.carries_to_goal_match).padStart(5)} | ${String(r.human_knockdowns_match).padStart(5)} | ${String(r.carry_s).padStart(5)} | ${nm(r.takes_key_min, 2)} / ${nm(r.takes_nokey_min, 2)}`;

const t0 = Date.now();
const self = sideOf(file, opts.rules || "", opts.out);
const after = await play(self);
// --against-out <dir>: the before side's raw lines from a named folder (a read kept from an earlier exe build). Said aloud when
// the folder was made from other bytes than this side would key: the reader decides whether that read still stands.
let againstSide;
if (opts.against) {
  againstSide = sideOf(opts.against, againstRules, opts["against-out"]);
  const w = path.join(againstSide.dir, "what.json");
  const was = fs.existsSync(w) ? JSON.parse(fs.readFileSync(w, "utf8")).key : undefined;
  if (opts["against-out"] && was !== undefined && was !== againstSide.key) console.log(`note  --against-out ${path.relative(ROOT, againstSide.dir)} was made with key ${was} (cartridge, rules and exe bytes); this read keys ${againstSide.key}: its cells are read as they are`);
}
const before = againstSide ? await play(againstSide) : undefined;

const json = { tool: "tl.rink.packcells/1", ok: true, cartridge: path.basename(file), rules: opts.rules ? path.basename(opts.rules) : undefined, exe: path.basename(self.exe), seeds: SEEDS, key: self.key,
  against: opts.against ? { cartridge: path.basename(opts.against), rules: againstRules ? path.basename(againstRules) : undefined } : undefined, cells: {} };
console.log(`\n${path.basename(file)}${opts.rules ? " + " + path.basename(opts.rules) : ""}, ${path.basename(self.exe)}, seeds ${SEEDS} (${nSeeds} a cell)`);
console.log("hands: novice/regular/good = thirdjam's scripted playtester with sprint; plan-* = K8's planning hand (lab_plan.h); x-idle = no input");
console.log(`${"cell".padEnd(34)} | win % ±se    | gf - ga a match | walked in a match (both sides) | his carries ending in a goal | human knockdowns | carry s | takes key / no key a min | vs full hand: wins pp, goal diff`);
for (const id of ids) {
  const c = cellOf(id);
  const a = rowOf(after, id);
  const row = { ...a };
  let tail = "";
  const ref = refOf(c);
  if (ref) { const p = paired(after[id].rows, after[ref].rows, win), q = paired(after[id].rows, after[ref].rows, gdf); row.vs = { cell: ref, wins_pp: p.d, wins_se: p.se, gd: q.d, gd_se: q.se }; tail = `${pw(p)}, ${pg(q)}`; }
  console.log(`${id.padEnd(34)} | ${fmt(a)} | ${tail}`);
  if (before) {
    const b = rowOf(before, id);
    const p = paired(after[id].rows, before[id].rows, win), q = paired(after[id].rows, before[id].rows, gdf);
    row.before = b; row.change = { wins_pp: p.d, wins_se: p.se, gd: q.d, gd_se: q.se };
    let bt = "";
    if (ref) { const p2 = paired(before[id].rows, before[ref].rows, win), q2 = paired(before[id].rows, before[ref].rows, gdf); row.before.vs = { cell: ref, wins_pp: p2.d, wins_se: p2.se, gd: q2.d, gd_se: q2.se }; bt = `${pw(p2)}, ${pg(q2)}`; }
    console.log(`${"  before".padEnd(34)} | ${fmt(b)} | ${bt}`);
    console.log(`${"  after - before (paired)".padEnd(34)} | wins ${pw(p)} pp, goal diff ${pg(q)}`);
  }
  json.cells[id] = row;
}
console.log(`PASS  pack_cells: ${ids.length} cells x ${nSeeds} seeds${before ? " on both sides" : ""}, every match reported (${((Date.now() - t0) / 1000).toFixed(0)} s; raw ${path.relative(ROOT, self.raw).replace(/\\/g, "/")})`);
if (opts.json) { fs.mkdirSync(path.dirname(path.resolve(ROOT, opts.json)), { recursive: true }); fs.writeFileSync(path.resolve(ROOT, opts.json), JSON.stringify(json, null, 1) + "\n"); }
console.log(JSON.stringify({ tool: json.tool, ok: true, cartridge: json.cartridge, rules: json.rules, seeds: SEEDS, cells: ids.length, key: self.key }));
