// `tl ledger [--json]`: read-only cost/outcome ledger of Foreman jobs, derived from each job's job.jsonl (contracts/JOB.md).
// Field sources (every figure is read from events, nothing is estimated; an unreadable field prints "-"):
//   outcome   last `job_state` event's state                        wall      last event ts - `job_created` ts
//   run       last event ts - first `job_state` running ts (the job log's own "started"); job 1 of the marble record used this, job 2 used wall
//   packages  distinct `package_state`.package                      rounds    sum over packages of the highest `package_state`.round
//   tokens    sums of `builder_run`.tokensIn / tokensOut / tokensCacheRead (tokensIn INCLUDES the cache-read part)
//   weighted  (in - cacheRead) + 0.1 * cacheRead + out, the JOB.md budget weighting; "-" unless in, out and cacheRead are all known
//   replans   count of `replan` events                              critic    count of `package_state` queued events whose detail starts "critic"
//   edit      count of `builder_run` with mode "edit"
// M4 (spark world-sandbox): the Home's LLM command bar calls the model outside any job; the exe logs each call to
// <home>/llm_calls.jsonl (engine/kernel/world/build/command_calls.gd: one line per event, the LAST line of an id is
// the call). `--home <dir>` names the folder; else TL_HOME_BUILD_DIR, then the exported exe's user folder
// %APPDATA%/ThirdLife/home, then the editor binary's %APPDATA%/Godot/app_userdata/Third Life Engine/home. The calls are
// listed after the jobs (sentence, model, tokens, duration, ops, kept), with their totals; --json adds "home" and "calls".
import fs from "node:fs";
import path from "node:path";
import { REPO, run } from "../ctx.mjs";
import { couldNotRun } from "../verdict.mjs";

export const summary = "cost/outcome ledger of Foreman jobs and the Home's LLM calls (read-only) [--json] [--wide] [--critic] [--home <dir>]";

/** The Home folders whose llm_calls.jsonl the ledger reads, the first that has one (or null). */
export function findHome(env = process.env, flag = undefined) {
  const app = env.APPDATA ?? "";
  const cands = flag ? [flag] : [env.TL_HOME_BUILD_DIR, app && path.join(app, "ThirdLife", "home"), app && path.join(app, "Godot", "app_userdata", "Third Life Engine", "home")];
  for (const c of cands.filter(Boolean)) if (fs.existsSync(path.join(c, "llm_calls.jsonl"))) return path.resolve(c);
  return null;
}

/** The calls of one llm_calls.jsonl: the last line of each id, in the order first seen, and their totals. */
export function readCalls(file) {
  const by = new Map();
  for (const l of fs.readFileSync(file, "utf8").split("\n")) {
    if (!l.trim()) continue;
    let c;
    try { c = JSON.parse(l); } catch { continue; }
    if (c && typeof c.id === "string") by.set(c.id, c);
  }
  const calls = [...by.values()];
  const sum = (k) => { const xs = calls.filter((c) => Number.isFinite(c[k])); return xs.length ? xs.reduce((a, c) => a + c[k], 0) : null; };
  return { calls, totals: { calls: calls.length, kept: calls.filter((c) => c.accepted === true).length,
    reverted: calls.filter((c) => c.accepted === false && c.error === undefined).length, failed: calls.filter((c) => c.error !== undefined).length,
    pending: calls.filter((c) => c.accepted === "pending").length, tokensIn: sum("tokensIn"), tokensOut: sum("tokensOut"), durationMs: sum("durationMs") } };
}

export function findSiteRoot(env = process.env, repo = REPO) {
  const cands = [];
  if (env.TL_SITE_DIR) cands.push(env.TL_SITE_DIR);
  cands.push(path.join(repo, "site"));
  const g = run("git", ["rev-parse", "--path-format=absolute", "--git-common-dir"], { cwd: repo });
  if (g.code === 0 && g.stdout.trim()) cands.push(path.join(path.dirname(g.stdout.trim()), "site"));
  for (const c of cands) if (fs.existsSync(c) && fs.statSync(c).isDirectory()) return path.resolve(c);
  return null;
}

/** Reads one job.jsonl into a ledger row. Missing figures are null. */
export function readJob(file) {
  const events = [];
  let broken = null;
  const lines = fs.readFileSync(file, "utf8").split("\n");
  lines.forEach((l, i) => {
    if (!l.trim()) return;
    try { events.push(JSON.parse(l)); } catch { if (i < lines.length - 1 && lines.slice(i + 1).some((x) => x.trim())) broken ??= `line ${i + 1} is not JSON`; }
  });
  const of = (t) => events.filter((e) => e.type === t);
  const sum = (key) => {
    const xs = of("builder_run").filter((e) => Number.isFinite(e[key]));
    return xs.length ? xs.reduce((a, e) => a + e[key], 0) : null;
  };
  const created = of("job_created")[0];
  const last = events.at(-1);
  const started = of("job_state").find((e) => e.state === "running");
  const states = of("job_state");
  const rounds = new Map();
  for (const e of of("package_state")) rounds.set(e.package, Math.max(rounds.get(e.package) ?? 0, e.round ?? 0));
  const tin = sum("tokensIn"), tout = sum("tokensOut"), tcache = sum("tokensCacheRead");
  return {
    id: path.basename(path.dirname(file)),
    outcome: states.at(-1)?.state ?? null,
    wallMs: created && last ? Date.parse(last.ts) - Date.parse(created.ts) : null,
    runMs: started && last ? Date.parse(last.ts) - Date.parse(started.ts) : null,
    packages: rounds.size || null,
    rounds: rounds.size ? [...rounds.values()].reduce((a, b) => a + b, 0) : null,
    tokensIn: tin, tokensOut: tout, tokensCacheRead: tcache,
    weighted: tin !== null && tout !== null && tcache !== null ? Math.round(tin - tcache + 0.1 * tcache + tout) : null,
    replans: events.length ? of("replan").length : null,
    critic: events.length ? of("package_state").filter((e) => e.state === "queued" && String(e.detail ?? "").startsWith("critic")).length : null,
    editRuns: of("builder_run").length ? of("builder_run").filter((e) => e.mode === "edit").length : null,
    events: events.length,
    ...(events.length ? readFlow(events, path.dirname(file)) : {}),
    ...(broken ? { problem: broken } : {}),
  };
}

// WP-09-01: figures of how a job spent its running time and its builder tokens (plan 09, F1, F2, F11). Every one is
// read from the log (and, for machine faults, the verdict files it names); a figure the log cannot give is null.
//   runningMs   sum of the spans from a job_state running to the next job_state that is not running; an open last span
//               ends at the last event that is not a comment or an answer (a night paused before a person's comment
//               is not running time).                                   designMs  first running - job_created
//   landed      count of promoted events (versions: theirs)
//   firstLand*  running time up to the first promotion; weighted tokens of every builder_run (package and job level)
//               before it. change*Median: the same between consecutive promotions.
//   waste       package builder runs not followed by a merge of their package with >= 1 file before the package's
//               next builder_run. revise: runs whose newest queued event of their package and round has a detail
//               starting "critic". thrown: revise runs whose next milestone with `kept` says "previous".
//   machine     package_state cause machine_busy + failed verify events whose verdict file flags runner_timeout or
//               spawn_error. endStage: design | plan | look | phase | final | hands | promotion | done | build.
// Weighted figures need tokensIn, tokensOut and tokensCacheRead on every run counted; else null (never a guess). A run
// that carries no token figure at all (refused before it started, killed on timeout) is left out of the sums and
// counted in unmeasuredRuns, so a weighted figure beside a non-zero unmeasuredRuns is a floor, not a total.
const runWeighted = (e) => (Number.isFinite(e.tokensIn) && Number.isFinite(e.tokensOut) && Number.isFinite(e.tokensCacheRead)
  ? e.tokensIn - e.tokensCacheRead + 0.1 * e.tokensCacheRead + e.tokensOut : null);
const unmeasured = (e) => !Number.isFinite(e.tokensIn) && !Number.isFinite(e.tokensOut);
const sumW = (all) => { const runs = all.filter((e) => !unmeasured(e)); return runs.some((e) => runWeighted(e) === null) ? null : Math.round(runs.reduce((a, e) => a + runWeighted(e), 0)); };
const median = (xs) => { if (!xs.length || xs.some((x) => x === null)) return null; const s = [...xs].sort((a, b) => a - b); const m = s.length >> 1; return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2; };

function runningUntil(events, endIdx) {
  const t = (e) => Date.parse(e.ts);
  let lastI = -1;
  for (let i = 0; i <= endIdx; i++) if (events[i].type !== "comment" && events[i].type !== "answer") lastI = i;
  let total = 0, open = null;
  for (let i = 0; i <= lastI; i++) {
    const e = events[i];
    if (e.type !== "job_state") continue;
    if (e.state === "running") open ??= t(e);
    else if (open !== null) { total += t(e) - open; open = null; }
  }
  if (open !== null && lastI >= 0) total += t(events[lastI]) - open;
  return total;
}

function readFlow(events, jobDir) {
  const t = (e) => Date.parse(e.ts);
  const idx = (pred) => events.findIndex(pred);
  const created = idx((e) => e.type === "job_created");
  const firstRun = idx((e) => e.type === "job_state" && e.state === "running");
  const runs = events.map((e, i) => [e, i]).filter(([e]) => e.type === "builder_run");
  const pkgRuns = runs.filter(([e]) => typeof e.package === "string");
  const jobRuns = runs.filter(([e]) => typeof e.package !== "string");
  const promos = events.map((e, i) => [e, i]).filter(([e]) => e.type === "promoted");
  const between = (a, b) => runs.filter(([, i]) => i > a && i < b).map(([e]) => e);
  const marks = [-1, ...promos.map(([, i]) => i)];
  const spans = promos.map(([, i], k) => ({ ms: runningUntil(events, i) - (k ? runningUntil(events, marks[k]) : 0), w: sumW(between(marks[k], i)) }));
  const merged = (e, i) => {
    for (let j = i + 1; j < events.length; j++) {
      const n = events[j];
      if (n.package !== e.package) continue;
      if (n.type === "builder_run") return false;
      if (n.type === "merge" && Array.isArray(n.files) && n.files.length) return true;
    }
    return false;
  };
  const revise = (e, i) => {
    for (let j = i - 1; j >= 0; j--) {
      const q = events[j];
      if (q.type === "package_state" && q.state === "queued" && q.package === e.package && q.round === e.round) return String(q.detail ?? "").startsWith("critic");
    }
    return false;
  };
  const thrown = (i) => { const m = events.slice(i + 1).find((x) => x.type === "milestone" && "kept" in x); return m?.kept === "previous"; };
  const revRuns = pkgRuns.filter(([e, i]) => revise(e, i));
  const pkgW = sumW(pkgRuns.map(([e]) => e));
  const share = (list) => (pkgW === null ? null : sumW(list.map(([e]) => e)));
  const flagged = (v) => {
    if (v.ok !== false || typeof v.report !== "string") return false;
    const f = path.join(jobDir, v.report.replace(/\.json$/, "") + ".verdict.json");
    try { const flags = JSON.parse(fs.readFileSync(f, "utf8")).flags; return Array.isArray(flags) && flags.some((x) => x === "runner_timeout" || x === "spawn_error"); } catch { return false; }
  };
  const lastState = events.filter((e) => e.type === "job_state").at(-1);
  const reason = String(lastState?.reason ?? "");
  const has = (type) => events.some((e) => e.type === type);
  const endStage = lastState?.state === "done" ? "done" : !has("brief_set") ? "design" : !has("plan_set") ? "plan"
    : reason === "quality" ? "look" : reason === "phase" || reason.startsWith("phase ") ? "phase"
    : reason.startsWith("final verification failed") ? "final" : reason.includes("hand check") ? "hands"
    : reason.startsWith("promotion refused") ? "promotion" : "build";
  const models = (list) => [...new Set(list.map(([e]) => e.model).filter((m) => typeof m === "string"))];
  return {
    runningMs: firstRun >= 0 ? runningUntil(events, events.length - 1) : null,
    designMs: created >= 0 && firstRun >= 0 ? t(events[firstRun]) - t(events[created]) : null,
    landed: promos.length,
    versions: promos.map(([e]) => e.version ?? null),
    firstLandMs: spans.length ? spans[0].ms : null,
    firstLandWeighted: spans.length ? spans[0].w : null,
    changeMsMedian: median(spans.slice(1).map((s) => s.ms)),
    changeWeightedMedian: median(spans.slice(1).map((s) => s.w)),
    builderRuns: pkgRuns.length, builderWeighted: pkgW,
    jobRuns: jobRuns.length, jobLevelWeighted: sumW(jobRuns.map(([e]) => e)),
    wasteRuns: pkgRuns.filter(([e, i]) => !merged(e, i)).length, wasteWeighted: share(pkgRuns.filter(([e, i]) => !merged(e, i))),
    reviseRuns: revRuns.length, reviseWeighted: share(revRuns),
    thrownWeighted: share(revRuns.filter(([, i]) => thrown(i))),
    unmeasuredRuns: runs.filter(([e]) => unmeasured(e)).length,
    machine: events.filter((e) => e.type === "package_state" && e.cause === "machine_busy").length + events.filter((e) => e.type === "verify" && flagged(e)).length,
    endStage,
    models: { package: models(pkgRuns), job: models(jobRuns) },
  };
}

/** The critic's looks: every reports/critic-*.json with a `scores` object, per rubric item count, count under 0.6, mean. */
export function readCritic(siteRoot, threshold = 0.6) {
  const out = { looks: 0, ok: 0, items: {}, jobs: [] };
  const sums = {};
  for (const d of fs.readdirSync(siteRoot, { withFileTypes: true }).filter((x) => x.isDirectory() && !x.name.startsWith("_")).sort((a, b) => (a.name < b.name ? -1 : 1))) {
    const rep = path.join(siteRoot, d.name, "reports");
    if (!fs.existsSync(rep)) continue;
    let looks = 0, ok = 0;
    for (const f of fs.readdirSync(rep).filter((n) => /^critic-.*\.json$/.test(n) && !n.endsWith(".verdict.json")).sort()) {
      let c;
      try { c = JSON.parse(fs.readFileSync(path.join(rep, f), "utf8")); } catch { continue; }
      if (!c || typeof c.scores !== "object" || c.scores === null) continue;
      looks++; if (c.ok === true) ok++;
      for (const [k, v] of Object.entries(c.scores)) {
        if (!Number.isFinite(v)) continue;
        const s = (sums[k] ??= { count: 0, under: 0, sum: 0 });
        s.count++; s.sum += v; if (v < threshold) s.under++;
      }
    }
    if (looks) out.jobs.push({ id: d.name, looks, ok });
    out.looks += looks; out.ok += ok;
  }
  for (const [k, s] of Object.entries(sums)) out.items[k] = { count: s.count, under: s.under, mean: Math.round((s.sum / s.count) * 100) / 100 };
  return out;
}

export function readLedger(siteRoot) {
  const jobs = [];
  for (const d of fs.readdirSync(siteRoot, { withFileTypes: true }).filter((x) => x.isDirectory() && !x.name.startsWith("_")).sort((a, b) => (a.name < b.name ? -1 : 1))) {
    const f = path.join(siteRoot, d.name, "job.jsonl");
    if (fs.existsSync(f)) jobs.push(readJob(f));
  }
  const tot = {};
  for (const k of ["wallMs", "runMs", "packages", "rounds", "tokensIn", "tokensOut", "tokensCacheRead", "weighted", "replans", "critic", "editRuns",
    "runningMs", "designMs", "landed", "builderRuns", "builderWeighted", "jobRuns", "jobLevelWeighted", "wasteWeighted", "reviseWeighted", "thrownWeighted", "unmeasuredRuns", "machine"]) {
    const known = jobs.filter((j) => j[k] !== null && j[k] !== undefined);
    tot[k] = known.length ? known.reduce((a, j) => a + j[k], 0) : null;
    if (known.length && known.length < jobs.length) tot[`${k}_jobs`] = known.length;
  }
  return { jobs, totals: tot };
}

const dash = (v, f = String) => (v === null || v === undefined ? "-" : f(v));
const dur = (ms) => `${Math.floor(ms / 60000)}m${String(Math.floor(ms / 1000) % 60).padStart(2, "0")}s`;
const num = (n) => n.toLocaleString("en-US");

export async function run_(args) {
  const siteRoot = findSiteRoot();
  const hi = args.indexOf("--home");
  const home = findHome(process.env, hi >= 0 ? args[hi + 1] : undefined);
  if (hi >= 0 && !home) return couldNotRun("ledger", `tl ledger: no llm_calls.jsonl in ${args[hi + 1] ?? "(no folder given)"}`);
  if (!siteRoot && !home) return couldNotRun("ledger", "tl ledger: no site directory (set TL_SITE_DIR, or run in a checkout with site/) and no Home calls log");
  const calls = home ? readCalls(path.join(home, "llm_calls.jsonl")) : null;
  if (!siteRoot) return printCalls(home, calls, args.includes("--json"), true);
  const led = readLedger(siteRoot);
  if (args.includes("--json")) {
    console.log(JSON.stringify({ schema: "tl.ledger/1", site: siteRoot.split(path.sep).join("/"), ...led, ...(args.includes("--critic") ? { criticLooks: readCritic(siteRoot) } : {}), ...(home ? { home: home.split(path.sep).join("/"), calls } : {}) }));
    return 0;
  }
  console.log(`site: ${siteRoot.split(path.sep).join("/")}`);
  if (args.includes("--critic")) printCritic(readCritic(siteRoot));
  else printJobs(led, args.includes("--wide"), siteRoot);
  if (home) printCalls(home, calls, false, false);
  return 0;
}

const pct = (part, whole) => (part === null || part === undefined || !whole ? "-" : `${Math.round((100 * part) / whole)}%`);
const mtok = (n) => `${(n / 1e6).toFixed(2)}M`;
const short = (m) => m.replace(/^claude-/, "");

/** Turns and CLI version of each package builder run, from the transcript its builder_run names (--wide only). */
export function readBuilderReports(jobDir) {
  const turns = [], cli = new Set();
  let events = [];
  try { events = fs.readFileSync(path.join(jobDir, "job.jsonl"), "utf8").split("\n").filter((l) => l.trim()).map((l) => { try { return JSON.parse(l); } catch { return {}; } }); } catch { /* unreadable: no figures */ }
  for (const e of events.filter((x) => x.type === "builder_run" && typeof x.package === "string" && typeof x.transcript === "string")) {
    let raw;
    try { raw = JSON.parse(fs.readFileSync(path.join(jobDir, e.transcript), "utf8")).raw; } catch { turns.push(null); continue; }
    const evs = Array.isArray(raw?.events) ? raw.events : [];
    const init = evs.find((x) => x?.type === "system" && x.subtype === "init");
    if (typeof init?.claude_code_version === "string") cli.add(init.claude_code_version);
    const res = evs.find((x) => x?.type === "result");
    turns.push(Number.isFinite(res?.num_turns) ? res.num_turns : null);
  }
  return { turns, cli: [...cli] };
}

function printJobs(led, wide, siteRoot) {
  const cols = [["job", 36, "l"], ["outcome", 8, "l"], ["end", 9, "l"], ["run", 8], ["landed", 6], ["1st land", 16], ["waste%", 6], ["revise%", 7], ["weighted", 11], ["model", 24, "l"]];
  if (wide) cols.push(["wall", 8], ["runOld", 8], ["design", 7], ["pkgs", 4], ["rounds", 6], ["edit", 4], ["in", 11], ["out", 9], ["cacheRd", 11], ["replan", 6], ["critic", 6], ["machine", 7], ["turns", 9], ["cli", 10, "l"]);
  const fmt = (cells) => cells.map((c, i) => (cols[i][2] === "l" ? String(c).padEnd(cols[i][1]) : String(c).padStart(cols[i][1]))).join("  ");
  console.log(fmt(cols.map((c) => c[0])));
  const first = (j) => (j.firstLandMs === null || j.firstLandMs === undefined ? "-" : `${dur(j.firstLandMs)} ${dash(j.firstLandWeighted, mtok)}`);
  const model = (j) => (j.models ? j.models.package.map(short).join("+") || "-" : "-");
  for (const j of led.jobs) {
    const cells = [j.id, dash(j.outcome), dash(j.endStage), dash(j.runningMs, dur), dash(j.landed), first(j), pct(j.wasteWeighted, j.builderWeighted), pct(j.reviseWeighted, j.builderWeighted), dash(j.weighted, num), model(j)];
    if (wide) {
      const b = readBuilderReports(path.join(siteRoot, j.id));
      const known = b.turns.filter((x) => x !== null);
      cells.push(dash(j.wallMs, dur), dash(j.runMs, dur), dash(j.designMs, dur), dash(j.packages), dash(j.rounds), dash(j.editRuns), dash(j.tokensIn, num), dash(j.tokensOut, num), dash(j.tokensCacheRead, num), dash(j.replans), dash(j.critic), dash(j.machine),
        known.length ? `${known.reduce((a, x) => a + x, 0)}/${known.length}` : "-", b.cli.join(",") || "-");
    }
    console.log(fmt(cells) + (j.problem ? `   (${j.problem})` : ""));
  }
  const t = led.totals;
  const tot = ["total (" + led.jobs.length + " jobs)", "", "", dash(t.runningMs, dur), dash(t.landed), "", pct(t.wasteWeighted, t.builderWeighted), pct(t.reviseWeighted, t.builderWeighted), dash(t.weighted, num), ""];
  if (wide) tot.push(dash(t.wallMs, dur), dash(t.runMs, dur), dash(t.designMs, dur), dash(t.packages), dash(t.rounds), dash(t.editRuns), dash(t.tokensIn, num), dash(t.tokensOut, num), dash(t.tokensCacheRead, num), dash(t.replans), dash(t.critic), dash(t.machine), "", "");
  console.log(fmt(tot));
  const wj = led.jobs.filter((j) => j.builderRuns && j.builderWeighted !== null && j.builderWeighted !== undefined);
  if (wj.length) {
    const runs = wj.reduce((a, j) => a + j.builderRuns, 0);
    console.log(`builder spend over the ${wj.length} jobs whose package runs carry cache reads: ${mtok(t.builderWeighted)} weighted in ${runs} package runs; job level ${dash(t.jobLevelWeighted, mtok)}; never merged ${mtok(t.wasteWeighted)} (${pct(t.wasteWeighted, t.builderWeighted)}); revise ${mtok(t.reviseWeighted)} (${pct(t.reviseWeighted, t.builderWeighted)}); thrown away ${mtok(t.thrownWeighted)} (${pct(t.thrownWeighted, t.builderWeighted)}); machine faults ${dash(t.machine)}; runs without a token figure (left out, so the sums are floors) ${dash(t.unmeasuredRuns)}`);
  }
  const partial = Object.keys(t).filter((k) => k.endsWith("_jobs")).map((k) => `${k.replace("_jobs", "")} from ${t[k]} jobs`);
  if (partial.length) console.log(`note: totals use only the jobs that report the field: ${partial.join(", ")}`);
}

/** `--critic`: the critic's record per rubric item, then looks ok of looks per job. */
function printCritic(c) {
  console.log(`critic looks: ${c.ok} ok of ${c.looks} (reports/critic-*.json with scores; an item is under at < 0.6)`);
  console.log(`${"item".padEnd(20)}  ${"looks".padStart(5)}  ${"under".padStart(5)}  ${"mean".padStart(5)}`);
  for (const [k, v] of Object.entries(c.items).sort((a, b) => b[1].under / b[1].count - a[1].under / a[1].count)) console.log(`${k.padEnd(20)}  ${String(v.count).padStart(5)}  ${String(v.under).padStart(5)}  ${v.mean.toFixed(2).padStart(5)}`);
  for (const j of c.jobs) console.log(`  ${j.id.padEnd(36)}  ${j.ok} ok of ${j.looks}`);
}

/** The Home's LLM calls as a table (or the JSON line when there is no site to print it with). */
function printCalls(home, calls, json, alone) {
  const where = home.split(path.sep).join("/");
  if (json) { console.log(JSON.stringify({ schema: "tl.ledger/1", home: where, calls })); return 0; }
  const cols = [["call", 28, "l"], ["kept", 7, "l"], ["model", 16, "l"], ["dur", 7], ["in", 9], ["out", 8], ["ops", 5], ["refused", 7], ["sentence", 40, "l"]];
  const fmt = (cells) => cells.map((c, i) => (cols[i][2] === "l" ? String(c).padEnd(cols[i][1]) : String(c).padStart(cols[i][1]))).join("  ");
  console.log(`${alone ? "" : "\n"}home calls: ${where}/llm_calls.jsonl`);
  console.log(fmt(cols.map((c) => c[0])));
  for (const c of calls.calls) {
    const kept = c.error !== undefined ? "error" : c.accepted === "pending" ? "pending" : c.accepted ? "kept" : "revert";
    console.log(fmt([c.id, kept, dash(c.model), dash(c.durationMs, dur), dash(c.tokensIn, num), dash(c.tokensOut, num), dash(c.ops), dash(c.refused), String(c.sentence ?? "").slice(0, 40)]) + (c.error ? `   (${String(c.error).slice(0, 80)})` : ""));
  }
  const t = calls.totals;
  console.log(fmt([`total (${t.calls} calls)`, `${t.kept} kept`, `${t.reverted} rev, ${t.failed} err`, dash(t.durationMs, dur), dash(t.tokensIn, num), dash(t.tokensOut, num), "", "", t.pending ? `${t.pending} pending` : ""]));
  return 0;
}
export { run_ as run };
