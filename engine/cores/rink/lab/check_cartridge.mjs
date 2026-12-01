#!/usr/bin/env node
// Third Life rink core, LAB (lane E2 "cartridge"): a measured check of a cartridge before a person plays it.
//   node engine/cores/rink/lab/check_cartridge.mjs <file.cartridge.json> [--rules <file.rules.json>] [--seeds N] [--plan-seeds M] [--json-only] [--against <before.cartridge.json> [--against-rules <file>]]
// 1. thirdjam's validator (engine/cores/rink/schema/validate.mjs): a refused cartridge stops here (exit 1), with its errors.
// 2. the lab (rinklab.exe; rinklab-thirdlife.exe when a rules file is given) plays it headless in a scratch content dir:
//    - thirdjam's REGULAR PLAYTESTER with sprint (the tournament's -player=regular -playersprint) on the human's seat (a scripted hand, AI/JamPlaytester.cpp) against thirdjam's bots,
//      N seeds (default 10) at rookie, pro and all_star;
//    - K8's PLANNING HAND (lab_plan.cpp, a human-limited hand that re-plans) M seeds (default 2) at each level.
// 3. prints what a person will meet, in plain words, and one JSON line {"tool":"tl.rink.check/1", ...} last for the Foreman.
// Figures are per match unless said; every figure names the hand it was read through (CLAUDE.md: a bot's hand measures the game).
// exit 0 = measured (warnings are words, not a failure); 1 = the cartridge is refused or a match did not end; 2 = could not run.
// H1 of 25 Nov (E3g item 5: a job's first lint waited 2.6-3.4 min for two of these checks, each mostly the 16 skate_only
// matches played in a row by one process):
//   - the defect cells' seeds are split into --defect-groups G contiguous ranges (default 4, at most 4), one lab process
//     each, and every run goes through a pool of at most --jobs J lab processes (default 4: one lab process is one core, so 4
//     of a 16-thread machine is 25 %; before the split the check ran 8 at once),
//     so the check never loads the machine more than it did. Each match is played by its own seed, so the per-match lines
//     and the JSON line are the same byte for byte as one process playing all the seeds (only `seconds` differs);
//   - the lab's raw lines are cached in .tl/check-cartridge-cache/ (TL_RINK_CHECK_CACHE overrides; --no-cache skips it),
//     keyed by the cartridge's bytes, the rules file's bytes, the lab exe's bytes, the content dir's bytes and every run's
//     arguments: the house check and an untouched base cartridge are the same in every job. Only a check whose every run
//     completed is kept. A hit says so in words and in the JSON line (`cached`: true).
// TL_RINKLAB_EXE: a stand-in lab (a .mjs file is run with node), for the Foreman's tests.
// cores-B of 1 Dec (a change was told as two figure dumps side by side): --against <before.cartridge.json> also plays the
// cartridge before a change through the same lab and rules (--against-rules <file> for another rules file; it needs
// --rules), reusing its own check from the cache when that was made with these options, and pairs the two sides'
// playtester matches seed by seed (lab/paired.mjs): per level what moved, and whether it could be noise (the toys' sign
// test); an `against` block in the JSON line. Every option is one this file reads: anything else is NOT RUN (exit 2).
import { spawn } from "node:child_process";
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { pair, pairWords, toyClear } from "./paired.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..", "..", "..", "..");
const CONTENT = path.join(ROOT, "engine", "cores", "rink", "native", "content");
const LEVELS = ["rookie", "pro", "all_star"];

function arg(name, def) {
  const i = process.argv.indexOf(name);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : def;
}

function notRun(why) {
  console.log(`NOT RUN  rink check-cartridge: ${why}`);
  console.log(JSON.stringify({ tool: "tl.rink.check/1", ok: false, ran: false, why }));
  process.exit(2);
}

function run(exe, args) {
  return new Promise((resolve) => {
    const p = exe.endsWith(".mjs") ? spawn(process.execPath, [exe, ...args], { stdio: ["ignore", "pipe", "pipe"] }) : spawn(exe, args, { stdio: ["ignore", "pipe", "pipe"] });
    let out = "";
    p.stdout.on("data", (d) => { out += d; });
    p.stderr.on("data", () => {});
    p.on("close", (code) => resolve({ code, lines: out.split(/\r?\n/).filter((l) => l.startsWith("{")).map((l) => { try { return JSON.parse(l); } catch { return null; } }).filter(Boolean) }));
    p.on("error", () => resolve({ code: -1, lines: [] }));
  });
}

const file = process.argv[2];
if (!file || file.startsWith("--")) notRun("usage: check_cartridge.mjs <file.cartridge.json> [--rules <file>] [--seeds N] [--plan-seeds M] [--against <file> [--against-rules <file>]]");
if (!fs.existsSync(file)) notRun(`${file} not found`);
const VALUED = ["--rules", "--seeds", "--plan-seeds", "--defect-seeds", "--defect-groups", "--jobs", "--toy-seeds", "--toy-seeds-max", "--against", "--against-rules"];
const FLAGS = ["--json-only", "--defects", "--toys", "--no-cache", "--make-bands"];
for (let i = 3; i < process.argv.length; i++) {
  const a = process.argv[i];
  if (VALUED.includes(a)) i += 1;
  else if (!FLAGS.includes(a)) notRun(a.startsWith("-") ? `unknown option ${a}` : `unknown argument ${a}`);
}
const rulesFile = arg("--rules", "");
if (rulesFile && !fs.existsSync(rulesFile)) notRun(`${rulesFile} not found`);
const againstFile = arg("--against", "");
const againstRules = arg("--against-rules", "");
if (againstFile && !fs.existsSync(againstFile)) notRun(`the cartridge to compare against (--against) ${againstFile} not found`);
if (againstRules && (!againstFile || !rulesFile)) notRun("--against-rules needs --against and --rules: both sides play through the same lab");
if (againstRules && !fs.existsSync(againstRules)) notRun(`${againstRules} (--against-rules) not found`);
const seeds = Math.max(1, Number(arg("--seeds", "10")));
const planSeeds = Math.max(0, Number(arg("--plan-seeds", "2")));
const jsonOnly = process.argv.includes("--json-only");
// E3d of 25 Nov (lane E3, from lane K8's CHECK-CARTRIDGE-NOTE.md): --defects also plays K8's two coarse cells at pro, 16 seeds
// (--defect-seeds N): the hand that never moves (-player=regular -remove=idle) and the planning hand skating only
// (-plan=regular -only=none -plancheck, its copies of the sim checked: clone_mismatch above 0 = the hand is NOT VALID here).
// Their figures go in the tl.rink.check/1 line under `defects`; the Foreman decides what fails.
const defects = process.argv.includes("--defects");
const defectSeeds = Math.max(1, Number(arg("--defect-seeds", "16")));
const say = (s) => { if (!jsonOnly) console.log(s); };

// 1. the validator
const text = fs.readFileSync(file, "utf8");
const { validateCartridgeText } = await import(pathToFileURL(path.join(ROOT, "engine", "cores", "rink", "schema", "validate.mjs")).href);
const v = validateCartridgeText(text);
if (!v.ok) {
  say(`FAIL  rink check-cartridge: ${path.basename(file)} is refused by thirdjam's validator (${v.errors.length} error(s)):`);
  for (const e of v.errors.slice(0, 12)) say(`  - ${e}`);
  console.log(JSON.stringify({ tool: "tl.rink.check/1", ok: false, ran: false, file: path.basename(file), refused: v.errors }));
  process.exit(1);
}
// cores-B: a cartridge to compare against that the validator refuses is no comparison: NOT RUN, naming it (not `refused`:
// that key says the cartridge under check is refused).
const againstText = againstFile ? fs.readFileSync(againstFile, "utf8") : "";
if (againstFile) {
  const va = validateCartridgeText(againstText);
  if (!va.ok) notRun(`${path.basename(againstFile)} (--against, the cartridge to compare against) is refused by thirdjam's validator (${va.errors.length} error(s)): ${va.errors.slice(0, 3).join("; ")}`);
}

// 2. the lab, in a scratch content dir holding the cartridge as Cartridges/tlcheck.cartridge.json
const exe = process.env.TL_RINKLAB_EXE || path.join(HERE, "bin", rulesFile ? "rinklab-thirdlife.exe" : "rinklab.exe");
if (!fs.existsSync(exe)) notRun(`${path.relative(ROOT, exe)} is not built (bash engine/tools/rink.sh ${rulesFile ? "lab-build-thirdlife" : "lab-build"})`);
const defectGroups = Math.min(4, Math.max(1, Number(arg("--defect-groups", "4"))));
const maxJobs = Math.max(1, Number(arg("--jobs", "4")));
// The runs, in the order their results are read (the JSON line's key order follows it). `pri` 0 runs first: the long cells.
// cores-B: a function of the cartridge, so the cartridge to compare against (--against) is asked exactly as its own check asks.
const C = "<content>";
const toysOn = process.argv.includes("--toys");
const toySeeds = Math.max(1, Number(arg("--toy-seeds", "20")));
function planOf(cartText) {
  const runs = [];
  for (const lv of LEVELS) {
    runs.push({ hand: "playtester", lv, pri: 1, args: ["match", C, "-cartridge=tlcheck", `-seeds=1-${seeds}`, `-difficulty=${lv}`, "-player=regular", "-playersprint"] });
    if (planSeeds > 0) runs.push({ hand: "plan", lv, pri: 1, args: ["match", C, "-cartridge=tlcheck", `-seeds=1-${planSeeds}`, `-difficulty=${lv}`, "-plan=regular"] });
  }
  const main = runs.slice();   // cores-B: what a plain check plays (the playtester and the planning hand)
  /** `n` seeds from 1 in `g` contiguous ranges, as even as they go: 16 in 4 -> 1-4, 5-8, 9-12, 13-16. */
  const ranges = (n, g) => { const out = []; let from = 1; for (let i = 0; i < Math.min(g, n); i++) { const k = Math.floor(n / Math.min(g, n)) + (i < n % Math.min(g, n) ? 1 : 0); out.push(`${from}-${from + k - 1}`); from += k; } return out; };
  if (defects) {
    for (const s of ranges(defectSeeds, defectGroups)) runs.push({ hand: "idle", lv: "pro", pri: 1, args: ["match", C, "-cartridge=tlcheck", `-seeds=${s}`, "-difficulty=pro", "-player=regular", "-playersprint", "-remove=idle"] });
    for (const s of ranges(defectSeeds, defectGroups)) runs.push({ hand: "skate_only", lv: "pro", pri: 0, args: ["match", C, "-cartridge=tlcheck", `-seeds=${s}`, "-difficulty=pro", "-plan=regular", "-playersprint", "-only=none", "-plancheck"] });
  }
  // H1c of 25 Nov (lane G1's Arsenal job: the shield was worth 0 points, pro 8/20 with and without it, and the check said
  // nothing): with --toys, what each toy is worth. A toy is what a person sees as one thing on the ice or under a key:
  //   - the F ability (game.abilities): the same cartridge, the hand without F (-remove=ability);
  //   - the pickups (game.pickups, with the zones they appear on): a copy of the cartridge without them;
  //   - each kind of zone the pickups do not use (fast_ice, slow_ice, ...): a copy without those zones (and the effects
  //     that fire on them).
  // The hand is thirdjam's regular playtester with sprint (it presses F where a player would), --toy-seeds seeds (default 20)
  // at pro, the same seeds with and without, paired. Not the planning hand: it never presses F, and its copies of the game
  // are not valid with zones, pickups or effects (lane K8's CHECK-CARTRIDGE-NOTE.md). A copy the validator refuses is
  // named, not measured. A toy that changes no match, or whose worth is within 5 points of wins and half a goal, is a
  // warning ("toy: ..."); a figure, never a pass or a fail.
  const toys = [];
  const variants = [];
  if (toysOn) {
    const cart = JSON.parse(cartText);
    const g = cart.game ?? {};
    const zones = Array.isArray(g.rink?.zones) ? g.rink.zones : [];
    const pickups = Array.isArray(g.pickups) ? g.pickups : [];
    const pickupZones = new Set(pickups.map((p) => p.zone).filter(Boolean));
    /** A copy of the cartridge without the given zones (and every effect, pickup or other entry under game that names one). */
    const without = (dropZones, dropPickups) => {
      const c = structuredClone(cart);
      const ids = new Set(dropZones.map((z) => z.id).filter(Boolean));
      if (c.game.rink?.zones) c.game.rink.zones = c.game.rink.zones.filter((z) => !ids.has(z.id));
      if (dropPickups) {   // the pickups and what only a pickup grants
        delete c.game.pickups;
        if (Array.isArray(c.game.abilities)) c.game.abilities = c.game.abilities.filter((a) => a.trigger !== "pickup");
      }
      for (const [k, v] of Object.entries(c.game)) if (Array.isArray(v) && k !== "rink") c.game[k] = v.filter((e) => !(e && typeof e === "object" && Object.values(e).some((x) => typeof x === "string" && ids.has(x))));
      for (const k of Object.keys(c.game)) if (Array.isArray(c.game[k]) && c.game[k].length === 0) delete c.game[k];
      if (c.game.rink?.zones?.length === 0) delete c.game.rink.zones;
      return c;
    };
    const kinds = (list) => [...new Set(list.map((x) => x.kind))].join(", ");
    if (Array.isArray(g.abilities) && g.abilities.length > 0) toys.push({ id: "ability", name: `the F ability (${kinds(g.abilities)})`, how: "the same hand without F (-remove=ability)", extra: ["-remove=ability"] });
    if (pickups.length > 0) toys.push({ id: "pickups", name: `the pickups (${kinds(pickups)})`, how: "a copy of the cartridge without the pickups and the spots they appear on", copy: without(zones.filter((z) => pickupZones.has(z.id)), true) });
    for (const k of [...new Set(zones.filter((z) => !pickupZones.has(z.id)).map((z) => z.kind))]) {
      const these = zones.filter((z) => z.kind === k && !pickupZones.has(z.id));
      toys.push({ id: `zones:${k}`, name: `the ${k.replace(/_/g, "-")} zones (${these.length})`, how: `a copy of the cartridge without its ${k} zones and their effects`, copy: without(these, false) });
    }
    for (const t of toys) {
      if (t.copy !== undefined) {
        const v2 = validateCartridgeText(JSON.stringify(t.copy));
        if (!v2.ok) { t.refused = v2.errors.slice(0, 2); continue; }
        t.cartridge = `tlcheck_t${variants.length}`;
        variants.push({ name: t.cartridge, text: JSON.stringify(t.copy, null, 1) + "\n" });
      }
    }
    const hand = ["-difficulty=pro", "-player=regular", "-playersprint"];
    if (toys.length > 0) runs.push({ hand: "toy:base", lv: "pro", pri: 1, args: ["match", C, "-cartridge=tlcheck", `-seeds=1-${toySeeds}`, ...hand] });
    for (const t of toys) if (t.refused === undefined) runs.push({ hand: `toy:${t.id}`, lv: "pro", pri: 1, args: ["match", C, `-cartridge=${t.cartridge ?? "tlcheck"}`, `-seeds=1-${toySeeds}`, ...hand, ...(t.extra ?? [])] });
  }
  return { runs, main, toys, variants };
}
const { runs, toys, variants } = planOf(text);
// The cache key: what the lab reads (the cartridge, the rules, the content dir, the exe) and how it is asked.
const sha = (...parts) => { const h = crypto.createHash("sha256"); for (const p of parts) h.update(p); return h.digest("hex"); };
const contentHash = () => { const h = crypto.createHash("sha256"); const walk = (d, rel) => { for (const n of fs.readdirSync(d).sort()) { const a = path.join(d, n), r = rel ? `${rel}/${n}` : n; if (fs.statSync(a).isDirectory()) walk(a, r); else h.update(`${r}\0`).update(fs.readFileSync(a)).update("\0"); } }; walk(CONTENT, ""); return h.digest("hex"); };
const useCache = !process.argv.includes("--no-cache") && !process.argv.includes("--make-bands");
const cacheDir = process.env.TL_RINK_CHECK_CACHE || path.join(ROOT, ".tl", "check-cartridge-cache");
let contentKey;
/** A side of the check: the cartridge (its file and text), its rules, its toys' copies, and its cache key. cores-B: two with --against. */
const sideOf = (f, t, rules, vars) => ({ file: f, text: t, rules, variants: vars,
  key: useCache ? sha(JSON.stringify({ v: 2, variants: vars }), "\0", t, "\0", rules ? fs.readFileSync(rules) : "", "\0", fs.readFileSync(exe), "\0", (contentKey ??= contentHash())) : "" });
const self = sideOf(file, text, rulesFile, variants);
/**
 * Plays a list of runs through the pool of maxJobs lab processes, or reads them from the cache (keyed by what the lab
 * reads and the runs' arguments). Returns one result per cell (the groups of a cell joined in seed order) and whether it
 * was read from the cache. H1f: a function, so the toys' second stage (more seeds) is cached and pooled the same way.
 * cores-B: `side` says which cartridge; with `cacheOnly`, undefined when the cache does not hold the list (nothing is played).
 */
async function playRuns(list, side = self, cacheOnly = false) {
  const key = useCache ? sha(side.key, "\0", JSON.stringify(list.map((r) => [r.hand, r.lv, r.args]))) : "";
  const cacheFile = useCache ? path.join(cacheDir, `${key}.json`) : "";
  try {
    if (useCache) {
      const c = JSON.parse(fs.readFileSync(cacheFile, "utf8"));
      if (c.tool === "tl.rink.check.cache/1" && Array.isArray(c.done) && c.done.length === new Set(list.map((r) => `${r.hand} ${r.lv}`)).size) return { done: c.done, cached: true };
    }
  } catch { /* not cached */ }
  if (cacheOnly) return undefined;
  const scratch = path.join(ROOT, ".tl", "check-cartridge", String(process.pid));
  fs.rmSync(scratch, { recursive: true, force: true });
  fs.cpSync(CONTENT, scratch, { recursive: true });
  fs.writeFileSync(path.join(scratch, "Cartridges", "tlcheck.cartridge.json"), side.text);
  if (side.rules) fs.copyFileSync(side.rules, path.join(scratch, "Cartridges", "tlcheck.rules.json"));
  for (const v of side.variants) {   // H1c: the toys' copies, each with the same rules
    fs.writeFileSync(path.join(scratch, "Cartridges", `${v.name}.cartridge.json`), v.text);
    if (side.rules) fs.copyFileSync(side.rules, path.join(scratch, "Cartridges", `${v.name}.rules.json`));
  }
  const content = scratch.replace(/\\/g, "/");
  // A pool of at most maxJobs lab processes: the long cells first, every result kept at its run's place.
  const out = new Array(list.length);
  const order = list.map((r, i) => i).sort((a, b) => list[a].pri - list[b].pri || a - b);
  const worker = async () => { while (order.length) { const i = order.shift(); const r = list[i]; out[i] = { hand: r.hand, lv: r.lv, r: await run(exe, r.args.map((a) => (a === C ? content : a))) }; } };
  await Promise.all(Array.from({ length: Math.min(maxJobs, list.length) }, worker));
  fs.rmSync(scratch, { recursive: true, force: true });
  // The groups of a cell, joined in seed order: one result per cell, as one process playing every seed gives.
  const done = [];
  for (const x of out) {
    const same = done.find((d) => d.hand === x.hand && d.lv === x.lv);
    if (same === undefined) done.push({ hand: x.hand, lv: x.lv, r: { code: x.r.code, lines: [...x.r.lines] } });
    else { same.r.code = same.r.code !== 0 ? same.r.code : x.r.code; same.r.lines.push(...x.r.lines); }
  }
  if (useCache && done.every((d) => d.r.code === 0)) {
    try {
      fs.mkdirSync(cacheDir, { recursive: true });
      const tmp = `${cacheFile}.${process.pid}.tmp`;
      fs.writeFileSync(tmp, JSON.stringify({ tool: "tl.rink.check.cache/1", file: path.basename(side.file), runs: list.length, done }) + "\n");
      fs.renameSync(tmp, cacheFile);
    } catch { /* a cache that cannot be written is only slower */ }
  }
  return { done, cached: false };
}
const t0 = Date.now();
const first = await playRuns(runs);
let done = first.done;
let cached = first.cached;
const seconds = (Date.now() - t0) / 1000;
// cores-B: the cartridge to compare against, asked as its own check with these options asks it. That check is read whole
// when the cache holds it (the Foreman checks the cartridge before a change just before the one after); else only the
// cells a plain check plays (the playtester and the planning hand) are played, and cached as a plain check of it.
let againstDone;
if (againstFile) {
  const plan = planOf(againstText);
  const rules = againstRules || rulesFile;
  const got = (await playRuns(plan.runs, sideOf(againstFile, againstText, rules, plan.variants), true)) ?? (await playRuns(plan.main, sideOf(againstFile, againstText, rules, [])));
  againstDone = got.done;
  cached = cached && got.cached;
}

// 3. what a person meets
const mean = (a) => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0);
const r1 = (x) => Math.round(x * 10) / 10;
const r2 = (x) => Math.round(x * 100) / 100;
const levels = {};
const problems = [];
const defectCells = {};
const toyCells = {};
for (const { hand, lv, r } of done) {
  if (hand.startsWith("toy:")) { toyCells[hand.slice(4)] = r; continue; }
  if (hand === "idle" || hand === "skate_only") {
    const play = r.lines.filter((l) => l.tool === "thirdjam.playtest/1");
    const plan = r.lines.filter((l) => l.tool === "rinklab.cell/1").map((l) => l.planstats).filter(Boolean);
    if (r.code !== 0 || play.length !== defectSeeds) { problems.push(`${hand} at ${lv}: ${play.length} of ${defectSeeds} matches reported (exit ${r.code})`); continue; }
    defectCells[hand] = { matches: play.length, wins: play.filter((p) => p.result === "win").length, not_over: play.filter((p) => !p.over).length,
      ...(hand === "skate_only" ? { clone_checked: plan.reduce((s, x) => s + (x.clone_checked ?? 0), 0), clone_mismatch: plan.reduce((s, x) => s + (x.clone_mismatch ?? 0), 0) } : {}) };
    continue;
  }
  const play = r.lines.filter((l) => l.tool === "thirdjam.playtest/1");
  const cell = r.lines.filter((l) => l.tool === "rinklab.cell/1").map((l) => l.stats);
  const want = hand === "plan" ? planSeeds : seeds;
  if (r.code !== 0 || play.length !== want || cell.length !== want) {
    problems.push(`${hand} at ${lv}: ${play.length} of ${want} matches reported (exit ${r.code})`);
    continue;
  }
  const notOver = play.filter((p) => !p.over).length;
  const m = {
    matches: play.length,
    wins: play.filter((p) => p.result === "win").length,
    not_over: notOver,
    goals_for: r1(mean(play.map((p) => p.goals[0]))),
    goals_against: r1(mean(play.map((p) => p.goals[1]))),
    minutes: r1(mean(play.map((p) => p.frames / 3600))),
    play_minutes: r1(mean(cell.map((c) => (c.play_frames ?? 0) / 3600))),   // H1h: live play, without the pauses after goals
    shots: r1(mean(cell.map((c) => c.shots[0] + c.shots[1]))),
    carry_s: r1(mean(cell.map((c) => (c.carries ? c.carry_frames / c.carries / 60 : 0)))),
    loose_share: r2(mean(cell.map((c) => (c.play_frames ? c.loose_frames / c.play_frames : 0)))),
    knockdowns: r1(mean(play.map((p) => p.knockdowns_all ?? 0))),
    passes_completed: r1(mean(cell.map((c) => c.passes_completed))),
    human_touches_min: r1(mean(play.map((p) => p.touches_per_min ?? 0))),
    max_no_touch_s: r1(Math.max(...play.map((p) => (p.max_no_touch ?? 0) / 60))),
    speed_mean: r1(mean(cell.map((c) => c.human_mean))),
    speed_max: r1(Math.max(...cell.map((c) => c.human_max))),
    changes_min: r1(mean(cell.map((c) => (c.play_frames ? c.changes / (c.play_frames / 3600) : 0)))),
    walked_goals: cell.reduce((s, c) => s + (c.goals_walk ? c.goals_walk[0] + c.goals_walk[1] : 0), 0),
  };
  (levels[lv] ??= {})[hand] = m;
  if (notOver) problems.push(`${hand} at ${lv}: ${notOver} match(es) did not end`);
}
const warnings = [];
const pt = (lv) => levels[lv]?.playtester;
if (pt("rookie") && pt("rookie").wins === 0) warnings.push("unwinnable at rookie: thirdjam's regular playtester won none of its matches");
if (pt("all_star") && pt("all_star").wins === pt("all_star").matches) warnings.push("trivial at all_star: thirdjam's regular playtester won every match");
for (const lv of LEVELS) {
  const m = pt(lv);
  if (!m) continue;
  if (m.goals_for + m.goals_against < 1) warnings.push(`almost no goals at ${lv} (${r1(m.goals_for + m.goals_against)} a match)`);
  if (m.goals_for + m.goals_against > 15) warnings.push(`a goal flood at ${lv} (${r1(m.goals_for + m.goals_against)} a match)`);
  if (m.minutes > 10) warnings.push(`long matches at ${lv} (${m.minutes} min)`);
  if (m.minutes < 1) warnings.push(`very short matches at ${lv} (${m.minutes} min)`);
  if (m.loose_share > 0.6) warnings.push(`the puck is loose most of the time at ${lv} (${Math.round(m.loose_share * 100)} %)`);
  if (m.carry_s > 6) warnings.push(`long carries at ${lv} (${m.carry_s} s each): the puck rarely changes hands`);
  if (m.knockdowns > 40) warnings.push(`a knockdown fest at ${lv} (${m.knockdowns} a match)`);
  if (m.human_touches_min < 3) warnings.push(`the person rarely touches the puck at ${lv} (${m.human_touches_min} a minute for the scripted hand)`);
}
// Outside thirdjam's own range: lab/check_cartridge.bands.json holds, per figure, the lowest and highest value over every cartridge
// thirdjam ships (made by --make-bands); a figure beyond a quarter past that span is told in words (not a failure).
const BANDS = path.join(HERE, "check_cartridge.bands.json");
const WORDS = {
  speed_mean: "the skaters' mean speed (m/s)", speed_max: "the top speed (m/s)", minutes: "a match's length (min)", play_minutes: "a match's live play, without the pauses after goals (min)", carry_s: "a carry's length (s)",
  changes_min: "possession changes a minute", shots: "shots a match", knockdowns: "knockdowns a match", loose_share: "the share of play the puck is loose",
};
if (fs.existsSync(BANDS) && !process.argv.includes("--make-bands")) {
  const bands = JSON.parse(fs.readFileSync(BANDS, "utf8")).bands;
  for (const [k, w] of Object.entries(WORDS)) {
    const b = bands[k];
    if (!b) continue;
    const span = Math.max(b.max - b.min, 1e-9);
    for (const lv of LEVELS) {
      const x = pt(lv)?.[k];
      if (x === undefined) continue;
      if (x > b.max + span * 0.25) warnings.push(`${w} at ${lv} is ${x}, above anything thirdjam ships (${b.min}..${b.max})`);
      else if (x < b.min - span * 0.25) warnings.push(`${w} at ${lv} is ${x}, below anything thirdjam ships (${b.min}..${b.max})`);
    }
  }
}
// H1c: each toy's worth, paired by seed against the full game with the same hand.
const toyFigures = [];
if (toysOn) {
  const byseed = (r) => new Map((r?.lines ?? []).filter((l) => l.tool === "thirdjam.playtest/1").map((l) => [l.seed, l]));
  const cellsOf = (r) => (r?.lines ?? []).filter((l) => l.tool === "rinklab.cell/1");
  /** One toy's paired figures over the seeds both cells played; undefined when a cell is missing or incomplete. */
  const pairOf = (t) => {
    const base = byseed(toyCells.base), other = byseed(toyCells[t.id]), n = other.size;
    if (toyCells.base === undefined || toyCells.base.code !== 0 || toyCells[t.id] === undefined || toyCells[t.id].code !== 0 || n < toySeeds || [...other.keys()].some((k) => !base.has(k))) return { n, ok: false };
    let gd = 0, changed = 0, onlyWith = 0, onlyWithout = 0, wWith = 0, wWithout = 0;
    for (const [seed, b] of other) {
      const a = base.get(seed);
      gd += (a.goals[0] - a.goals[1]) - (b.goals[0] - b.goals[1]);
      if (a.result !== b.result || a.goals[0] !== b.goals[0] || a.goals[1] !== b.goals[1] || a.frames !== b.frames) changed += 1;
      if (a.result === "win") wWith += 1;
      if (b.result === "win") wWithout += 1;
      if (a.result === "win" && b.result !== "win") onlyWith += 1;
      if (a.result !== "win" && b.result === "win") onlyWithout += 1;
    }
    const points = Math.round((100 * (wWith - wWithout)) / n);
    return { ok: true, n, gd, changed, onlyWith, onlyWithout, wWith, wWithout, points, clear: toyClear(n, changed, onlyWith, onlyWithout, points) };
  };
  // H1f (the Director's answer to H1e): a toy still unclear at --toy-seeds is played again on more seeds, up to
  // --toy-seeds-max (default 80), inside the pool and the cache; "not clear yet" only if it is still unclear there.
  const toySeedsMax = Math.max(toySeeds, Number(arg("--toy-seeds-max", "80")));
  const unclear = toys.filter((t) => t.refused === undefined && pairOf(t).ok && pairOf(t).clear === "not_clear");
  if (unclear.length > 0 && toySeedsMax > toySeeds) {
    const hand = ["-difficulty=pro", "-player=regular", "-playersprint"];
    const more = [];
    for (let a = toySeeds + 1; a <= toySeedsMax; a += 20) {
      const b = Math.min(toySeedsMax, a + 19);
      more.push({ hand: "toy:base", lv: "pro", pri: 1, args: ["match", C, "-cartridge=tlcheck", `-seeds=${a}-${b}`, ...hand] });
      for (const t of unclear) more.push({ hand: `toy:${t.id}`, lv: "pro", pri: 1, args: ["match", C, `-cartridge=${t.cartridge ?? "tlcheck"}`, `-seeds=${a}-${b}`, ...hand, ...(t.extra ?? [])] });
    }
    const second = await playRuns(more);
    cached = cached && second.cached;
    for (const d of second.done) {
      const id = d.hand.slice(4);
      if (toyCells[id] === undefined) continue;
      toyCells[id] = { code: toyCells[id].code !== 0 ? toyCells[id].code : d.r.code, lines: [...toyCells[id].lines, ...d.r.lines] };
    }
  }
  const fPress = r1(mean(cellsOf(toyCells.base).filter((c) => c.seed <= toySeeds).map((c) => c.stats?.press?.ability ?? 0)));
  for (const t of toys) {
    const row = { toy: t.name, how: t.how };
    if (t.refused !== undefined) { toyFigures.push({ ...row, measured: false, why: `the copy without it is refused by thirdjam's validator: ${t.refused.join("; ")}` }); continue; }
    const p = pairOf(t);
    if (!p.ok) { toyFigures.push({ ...row, measured: false, why: `${p.n} of ${toySeeds} matches reported` }); continue; }
    const fig = { ...row, measured: true, matches: p.n, wins_with: p.wWith, wins_without: p.wWithout, points: p.points, goal_diff: r2(p.gd / p.n), changed: p.changed, won_only_with: p.onlyWith, won_only_without: p.onlyWithout, clear: p.clear, ...(t.id === "ability" ? { f_presses: fPress } : {}) };
    toyFigures.push(fig);
    const said = `pro ${p.wWith} of ${p.n} wins with it, ${p.wWithout} without (${p.points >= 0 ? "+" : ""}${p.points} points; won only with it ${p.onlyWith}, only without it ${p.onlyWithout}), paired goal difference ${fig.goal_diff >= 0 ? "+" : ""}${fig.goal_diff}${t.id === "ability" ? `, F pressed ${fPress} times a match` : ""} (thirdjam's regular playtester)`;
    if (p.clear === "nothing") warnings.push(`toy: ${t.name}: changes nothing, not one of ${p.n} matches at pro plays differently without it; ${said}`);
    else if (p.clear === "little") warnings.push(`toy: ${t.name}: worth about nothing, ${said}`);
  }
}
// cores-B: the cartridge under check against the one before, the playtester's matches paired by seed at each level
// (lab/paired.mjs: the change is the toy; "helps" = the cartridge under check wins more).
let against;
if (againstDone !== undefined) {
  const playOf = (d, lv) => d.find((x) => x.hand === "playtester" && x.lv === lv)?.r;
  const plays = (r) => (r?.lines ?? []).filter((l) => l.tool === "thirdjam.playtest/1");
  const name = path.basename(againstFile);
  const paired = {};
  for (const lv of LEVELS) {
    const b = playOf(againstDone, lv);
    if (b === undefined || b.code !== 0 || plays(b).length !== seeds) { problems.push(`${name} (--against): playtester at ${lv}: ${plays(b).length} of ${seeds} matches reported (exit ${b?.code})`); continue; }
    if (pt(lv) === undefined) continue;   // the side under check did not complete: already a problem
    const p = pair(plays(b), plays(playOf(done, lv)));
    if (p === undefined) problems.push(`${name} (--against): the matches at ${lv} do not pair by seed`);
    else paired[lv] = p;
  }
  const all = Object.values(paired);
  against = { file: name, ...(againstRules ? { rules: path.basename(againstRules) } : {}), hand: `thirdjam regular playtester with sprint, seeds 1-${seeds} a level, paired by seed`,
    matches: all.reduce((s, p) => s + p.matches, 0), changed: all.reduce((s, p) => s + p.changed, 0), levels: paired };
}
const ok = problems.length === 0;
say(`rink check-cartridge: ${path.basename(file)}${rulesFile ? " + " + path.basename(rulesFile) : ""} (validator: accepted; ${done.length} runs in ${r1((Date.now() - t0) / 1000)} s${cached ? ", read from the cache: this cartridge, rules, lab and content were measured before" : ""})`);
for (const lv of LEVELS) {
  const m = pt(lv), p = levels[lv]?.plan;
  if (!m) continue;
  say(`  ${lv.padEnd(8)} thirdjam's regular playtester wins ${m.wins} of ${m.matches}${p ? `, the planning hand ${p.wins} of ${p.matches}` : ""}; ` +
    `${r1(m.goals_for + m.goals_against)} goals a match (${m.goals_for}:${m.goals_against}), ${m.minutes} min; a carry lasts ${m.carry_s} s, ` +
    `the puck is loose ${Math.round(m.loose_share * 100)} % of play; ${m.knockdowns} knockdowns, ${m.shots} shots, ${m.passes_completed} completed passes; ` +
    `skaters average ${m.speed_mean} m/s (top ${m.speed_max}), the puck changes hands ${m.changes_min} times a minute; ` +
    `the hand touches the puck ${m.human_touches_min} times a minute${m.walked_goals ? `; ${m.walked_goals} goals walked in` : ""}`);
}
if (against !== undefined) {
  const hand = `thirdjam's regular playtester, seeds 1-${seeds} a level`;
  if (against.changed === 0 && Object.keys(against.levels).length === LEVELS.length) say(`  against ${against.file}: the change plays no match differently (0 of ${against.matches}, ${hand})`);
  else {
    say(`  against ${against.file} (before -> after, paired by seed; ${hand}):`);
    for (const lv of LEVELS) if (against.levels[lv] !== undefined) say(`    ${lv.padEnd(8)} ${pairWords(against.levels[lv])}`);
  }
}
for (const w of warnings) say(`  WARN ${w}`);
for (const p of problems) say(`  FAIL ${p}`);
say(ok ? `PASS  rink check-cartridge: measured${warnings.length ? ` (${warnings.length} warning(s))` : ""}` : `FAIL  rink check-cartridge: ${problems.length} run(s) did not complete`);
console.log(JSON.stringify({ tool: "tl.rink.check/1", ok, ran: true, file: path.basename(file), rules: rulesFile ? path.basename(rulesFile) : undefined,
  hands: { playtester: `thirdjam regular playtester with sprint, ${seeds} seeds a level`, plan: planSeeds ? `planning hand (lab_plan regular), ${planSeeds} seeds a level` : undefined },
  levels, ...(defects ? { defects: defectCells, defect_hands: { idle: `thirdjam regular playtester with every input removed, ${defectSeeds} seeds at pro`, skate_only: `planning hand (lab_plan regular) skating only, ${defectSeeds} seeds at pro, its sim copies checked` } } : {}), ...(toysOn ? { toys: toyFigures, toy_hand: `thirdjam regular playtester with sprint, ${toySeeds} seeds at pro (a toy still unclear there: up to ${Math.max(toySeeds, Number(arg("--toy-seeds-max", "80")))}), each toy with and without it, paired by seed` } : {}), ...(against !== undefined ? { against } : {}), warnings, problems, seconds: r1((Date.now() - t0) / 1000), ...(cached ? { cached: true } : {}) }));
process.exit(ok ? 0 : 1);
