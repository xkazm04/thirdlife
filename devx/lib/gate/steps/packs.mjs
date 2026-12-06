// House games (H0): every folder under engine/packs/ with a pack.json is a finished game the repo keeps and gates. For each:
// lint, smoke, every bot of its manifest's `tests`, invariants (tl.sh verbs, headless). A unit is one (pack, verb) run; it is
// completed only when the verb printed its tl.verify/1 line with ok true and exited 0. WP-06-06: the step counts verb runs
// (found = units, so a bot dropped from a manifest is a count drop), and a unit whose only failure is a clock check runs once
// more; clock-only again on a busy machine is "could not run" for that unit, on a quiet one a failure.
// The full output of every run is kept in .tl/gate-packs/<pack>.<verb>.log (and .retry.log; gitignored; overwritten next run).
// TL_GATE_PACKS_DIR (path.delimiter-separated) replaces engine/packs as the roots: the seam for the broken-copy test.
import fs from "node:fs";
import path from "node:path";
import { clockOnlyReport } from "../flaky.mjs";
import { judge as judgeQuiet, sample } from "../../perf/quiet.mjs";
import { machineId } from "../../commands/perf.mjs";
import { judgePack, packLine, readLedger, rowsOf, writeObserved } from "../hashes.mjs";

export const id = "packs";
export const tiers = ["full"];
export const paths = ["engine/packs/**", "engine/kernel/**", "engine/kits/**", "engine/rigs/**", "engine/style/**", "engine/tools/tl.sh", "engine/project.godot"];

/** Pack dirs (a pack.json directly inside) under each root, sorted. Nothing is skipped: a house game is gated or it is not one. */
export function findPacks(roots) {
  const out = [];
  for (const r of roots) {
    let ents = [];
    try { ents = fs.readdirSync(r, { withFileTypes: true }); } catch { continue; }
    for (const e of ents.filter((x) => x.isDirectory()).sort((a, b) => a.name.localeCompare(b.name)))
      if (fs.existsSync(path.join(r, e.name, "pack.json"))) out.push(path.join(r, e.name));
  }
  return out;
}

/** The units of one pack: lint, smoke, one bot per manifest test, invariants. A manifest that does not parse is one failed unit. */
export function unitsOf(dir) {
  let tests = [];
  try { tests = JSON.parse(fs.readFileSync(path.join(dir, "pack.json"), "utf8")).tests ?? []; }
  catch (e) { return [{ verb: "manifest", args: [], error: `pack.json does not parse: ${String(e.message).split("\n")[0]}` }]; }
  return [{ verb: "lint", args: [] }, { verb: "smoke", args: [] },
    ...tests.map((t) => ({ verb: `bot:${path.basename(t, ".gd")}`, tl: "bot", args: [`--test=${t}`] })), { verb: "invariants", args: [] }];
}

/** The verify line of a verb's output: the last line that parses as tl.verify/1 JSON. */
export function verifyLine(stdout) {
  const lines = String(stdout).split(/\r?\n/).filter((l) => l.startsWith("{"));
  for (let i = lines.length - 1; i >= 0; i--) { try { const j = JSON.parse(lines[i]); if (j.schema === "tl.verify/1") return j; } catch { /* not JSON */ } }
  return null;
}

/** Why one verb run did not pass, in one short line. */
export function whyOf(r, v) {
  const failed = (v?.checks ?? []).filter((c) => !c.ok).map((c) => `${c.id}: ${String(c.detail ?? "").slice(0, 120)}`);
  if (failed.length) return failed.slice(0, 2).join("; ");
  const e0 = v?.errors?.[0];
  if (v) return `${v.outcome ?? "not ok"}${e0 ? ": " + String(typeof e0 === "object" ? e0.message ?? JSON.stringify(e0) : e0).slice(0, 160) : ""}`;
  return `exit ${r.code}, no tl.verify/1 line: ${(r.stderr || r.stdout || "").trim().split(/\r?\n/).slice(-2).join(" | ").slice(0, 200)}`;
}

/** A clock-only verify line in a few words, figure first: "invariants.many_budget 1.003 ms". */
export function clockWords(v) {
  const failed = (v?.checks ?? []).filter((c) => !c.ok);
  if (failed.length) return failed.map((c) => `${c.id}${(String(c.detail ?? "").match(/\d+(?:\.\d+)? ms/) ?? [""])[0] ? " " + String(c.detail).match(/\d+(?:\.\d+)? ms/)[0] : ""}`).join(", ");
  if (v?.watchdog?.reason) return `watchdog ${v.watchdog.reason}`;
  return v?.outcome ?? "?";
}

const fileOf = (pack, verb) => `${pack}.${verb.replace(/[^A-Za-z0-9_.-]/g, "_")}`;
const logText = (r) => `# exit ${r.code}\n${r.stdout}\n--- stderr\n${r.stderr}`;

/** Pure core. runVerb(dir, tlVerb, args) -> {code, stdout, stderr} or a promise of it; keep(name, text) stores a run's output;
 *  machine() -> promise of {quiet, util, probe}; unitsFor(dir) picks the units (default: all of unitsOf).
 *  -> {ok, found, completed, games, failures:[{pack, verb, why}], notJudged:[...], retried:[...], summary:[{pack, verb, hash, frames}],
 *      observed: {<pack>: {complete, rows, kernelApi?}}}
 *  found = verb runs; completed = verb runs that passed. ok needs every unit passed. WP-06-07: `observed` holds the hash rows
 *  (hashes.mjs rowsOf) of every unit that passed or whose last run failed on clock checks only (the hash does not read the clock);
 *  a pack is complete when all of its units ran (no filter) and none failed for real. */
export async function gatePacks(dirs, runVerb, keep = () => {}, { machine = null, unitsFor = unitsOf } = {}) {
  let found = 0, completed = 0;
  const failures = [], notJudged = [], retried = [], summary = [], observed = {};
  for (const dir of dirs) {
    const name = path.basename(dir);
    const units = unitsFor(dir);
    const obs = observed[name] = { complete: units.length === unitsOf(dir).length, rows: {} };
    const seen = (verb, v) => { Object.assign(obs.rows, rowsOf(verb, v)); if (v.kernelApi && !obs.kernelApi) obs.kernelApi = String(v.kernelApi); };
    for (const u of units) {
      found++;
      if (u.error) { obs.complete = false; failures.push({ pack: name, verb: u.verb, why: u.error }); continue; }
      let r = await runVerb(dir, u.tl ?? u.verb, u.args);
      keep(`${fileOf(name, u.verb)}.log`, logText(r));
      let v = verifyLine(r.stdout);
      const passed = () => r.code === 0 && v && v.ok === true;
      if (!passed() && clockOnlyReport(v)) {
        const first = clockWords(v);
        r = await runVerb(dir, u.tl ?? u.verb, u.args);
        keep(`${fileOf(name, u.verb)}.retry.log`, logText(r));
        v = verifyLine(r.stdout);
        if (passed()) retried.push({ pack: name, verb: u.verb, why: first });
        else if (clockOnlyReport(v)) {
          const m = machine ? await machine() : { quiet: false, util: NaN, probe: NaN };
          const fig = `use ${Math.round(m.util * 100)} %, probe ${m.probe}`;
          const twice = `${clockWords(v)}, first run ${first}`;
          // the verdict words and the machine figure come first: check.mjs shows the start of a detail
          if (v) seen(u.verb, v);
          if (!m.quiet) notJudged.push({ pack: name, verb: u.verb, why: `${twice}: a clock check and the machine is busy (${fig}): not judged` });
          else failures.push({ pack: name, verb: u.verb, why: `${twice}: a clock check over twice on a quiet machine (${fig})` });
          continue;
        }
      }
      if (passed()) { completed++; seen(u.verb, v); summary.push({ pack: name, verb: u.verb, hash: v.metrics?.state_hash?.slice(0, 16), frames: v.frames }); continue; }
      obs.complete = false;
      failures.push({ pack: name, verb: u.verb, why: whyOf(r, v) });
    }
  }
  return { ok: dirs.length > 0 && !failures.length && !notJudged.length && completed === found, found, completed, games: dirs.length, failures, notJudged, retried, summary, observed };
}

/** WP-06-07: write this run's rows to .tl/gate-packs/hashes.observed.json (stamped with this machine) and judge each pack against
 *  devx/hashes/<pack>.json. -> {judged: [{pack, j, line}], moved: [judged with status moved], errors: [text]} */
export function compareHashes(REPO, observed, machine = machineId()) {
  const stamped = Object.fromEntries(Object.entries(observed).map(([k, v]) => [k, { machine, ...v, at: new Date().toISOString().replace(/\.\d+Z$/, "Z") }]));
  writeObserved(REPO, stamped);
  const judged = [], errors = [];
  for (const [pack, obs] of Object.entries(stamped)) {
    let ledger = null;
    try { ledger = readLedger(REPO, pack); } catch (e) { errors.push(e.message); continue; }
    const j = judgePack(pack, obs, ledger);
    judged.push({ pack, j, line: packLine(j, obs) });
  }
  return { judged, moved: judged.filter((x) => x.j.status === "moved"), errors };
}

export const machineNow = async () => judgeQuiet([await sample(1500), await sample(1500)]);

export async function run(ctx) {
  const roots = process.env.TL_GATE_PACKS_DIR ? process.env.TL_GATE_PACKS_DIR.split(path.delimiter).filter(Boolean) : [path.join(ctx.ENGINE, "packs")];
  const dirs = findPacks(roots);
  if (!dirs.length) return { ok: false, found: 0, completed: 0, detail: `found 0 house games under ${roots.join(", ")}, completed 0: nothing gated is not a pass` };
  const units = dirs.reduce((a, d) => a + unitsOf(d).length, 0);
  if (!ctx.resolveGodot()) return { ok: false, notRun: true, found: units, completed: 0, detail: `${dirs.length} games, ${units} verb runs, 0 done: no Godot found: set TL_GODOT or .tl/local.json (tl doctor)` };
  const logDir = path.join(ctx.REPO, ".tl", "gate-packs");
  fs.mkdirSync(logDir, { recursive: true });
  for (const f of fs.readdirSync(logDir)) if (f.endsWith(".log")) fs.rmSync(path.join(logDir, f));   // this run's output only
  const tl = path.join(ctx.ENGINE, "tools", "tl.sh");
  const res = await gatePacks(dirs,
    (dir, verb, args) => ctx.bash(tl, [verb, `--pack=${dir}`, ...args], { cwd: ctx.REPO, timeout: 20 * 60 * 1000 }),
    (name, text) => fs.writeFileSync(path.join(logDir, name), text),
    { machine: ctx.machine ?? machineNow });
  const counts = `${res.games} games, ${res.completed} of ${res.found} verb runs done`;
  const logs = `output: ${path.relative(ctx.REPO, logDir).replace(/\\/g, "/")}/`;
  const flaky = res.retried.length ? `flaky-retry-passed: ${res.retried.map((x) => `${x.pack} ${x.verb} (${x.why})`).join(", ")}; ` : "";
  // WP-06-07: every bot's hash against the committed ledger (devx/hashes/<pack>.json); a moved row fails the step
  const h = compareHashes(ctx.REPO, res.observed, ctx.machineId);
  const hashWords = hashSummary(h);
  // check.mjs prints 300 characters of a detail: the failing pack and verb names come first, one reason, then where the output is
  if (res.failures.length) {
    const byPack = [...new Set(res.failures.map((f) => f.pack))].map((p) => `${p}: ${res.failures.filter((f) => f.pack === p).map((f) => f.verb).join(", ")}`);
    const f0 = res.failures[0];
    return { ok: false, found: res.found, completed: res.completed, detail: `${counts}; FAILED ${byPack.join("; ")}; ${logs}; first: ${f0.pack} ${f0.verb}: ${f0.why}; ${hashWords}` };
  }
  if (h.moved.length || h.errors.length) {
    const head = h.errors.length ? `hash ledger unreadable: ${h.errors[0]}` : movedWords(h.moved);
    return { ok: false, found: res.found, completed: res.completed, detail: `${head}; ${counts}; ${logs}` };
  }
  if (res.notJudged.length) {
    const n0 = res.notJudged[0];
    return { ok: false, notRun: true, found: res.found, completed: res.completed, detail: `could not run: ${n0.pack} ${n0.verb}: ${n0.why}${res.notJudged.length > 1 ? ` (+${res.notJudged.length - 1} more)` : ""}; ${counts}; ${hashWords}; ${logs}` };
  }
  return { ok: true, found: res.found, completed: res.completed, detail: `${flaky}${counts}; ${hashWords}; ${logs}` };
}

/** "hashes moved: hockey bot:bot_match 1a2b3c4d..@600 -> 3c4d5e6f..@600 (+3 more); if intended: node devx/bin/tl.mjs hashes accept ..." */
export function movedWords(moved) {
  const m = moved[0], n = moved.reduce((a, x) => a + x.j.moved.length, 0) - 1;
  const packs = moved.map((x) => x.pack);
  const sh = (row) => `${row.slice(0, 8)}..${row.slice(row.indexOf("@"))}`;
  return `hashes moved: ${m.pack} ${m.j.moved[0].key} ${sh(m.j.moved[0].was)} -> ${sh(m.j.moved[0].now)}${n > 0 ? ` (+${n} more${packs.length > 1 ? ` in ${packs.join(", ")}` : ""})` : ""}; ` +
    `if intended: node devx/bin/tl.mjs hashes accept --pack ${packs.join(",")} --why "<the reason>", and say why in the commit (tl hashes diff shows every row)`;
}

/** The ledger's word on a run that moved nothing: "hashes: 227 of 227 rows as recorded (10 ledgers)" plus notes. */
export function hashSummary(h) {
  const cmp = h.judged.filter((x) => ["same", "moved"].includes(x.j.status));
  const same = cmp.reduce((a, x) => a + x.j.same, 0), total = cmp.reduce((a, x) => a + x.j.total, 0);
  const notes = [];
  const none = h.judged.filter((x) => x.j.status === "no-ledger").map((x) => x.pack);
  const other = h.judged.filter((x) => x.j.status === "other-machine").map((x) => x.pack);
  const nw = h.judged.reduce((a, x) => a + (cmp.includes(x) ? x.j.new.length : 0), 0), gone = h.judged.reduce((a, x) => a + x.j.gone.length, 0);
  if (none.length) notes.push(`no ledger: ${none.join(", ")}`);
  if (other.length) notes.push(`not compared (ledger of another machine): ${other.join(", ")}`);
  if (nw) notes.push(`${nw} new row(s)`);
  if (gone) notes.push(`${gone} gone row(s)`);
  return `hashes: ${same} of ${total} rows as recorded (${cmp.length} ledgers)${notes.length ? `, ${notes.join(", ")}` : ""}`;
}
