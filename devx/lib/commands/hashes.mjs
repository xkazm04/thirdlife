export const summary = "the committed hash ledger (devx/hashes/<pack>.json): diff [--pack a,b] | accept --pack a,b --why \"<reason>\" | show [--pack a]";
// WP-06-07. Every packs run (`tl check --only packs`, `tl pack check <name>`) writes the hash rows it saw to
// .tl/gate-packs/hashes.observed.json. `diff` compares them with the ledger (exit 1 on a moved row, 2 when a pack has no
// observed run); `accept` writes the observed rows of named packs into their ledgers with the reason (refuses a partial or
// failed run, and a ledger of another machine unless --new-machine); `show` prints a ledger. docs/GATE-HONESTY.md "Hash moves".
import fs from "node:fs";
import path from "node:path";
import * as realCtx from "../ctx.mjs";
import { machineId } from "./perf.mjs";
import { findPacks } from "../gate/steps/packs.mjs";
import { formatLedger, judgePack, ledgerDir, ledgerPath, packLine, readLedger, readObserved } from "../gate/hashes.mjs";
import { emit, usage } from "../verdict.mjs";

const HELP = `usage: tl hashes diff [--pack <name>[,<name>]]
       tl hashes accept --pack <name>[,<name>] --why "<why the hash moved>" [--new-machine]
       tl hashes show [--pack <name>]
The rows come from the last packs run of each pack: node devx/bin/tl.mjs pack check <name> (or tl check --tier full --only packs).`;

export function parseArgs(args) {
  const o = { sub: args[0], packs: [], why: null, newMachine: false };
  for (let i = 1; i < args.length; i++) {
    const a = args[i];
    const val = (name) => { const v = a.startsWith(name + "=") ? a.slice(name.length + 1) : args[++i]; if (v === undefined || v === "") throw new Error(`${name} needs a value`); return v; };
    if (a === "--pack" || a.startsWith("--pack=")) o.packs.push(...val("--pack").split(",").map((s) => s.trim()).filter(Boolean));
    else if (a === "--why" || a.startsWith("--why=")) o.why = val("--why").trim();
    else if (a === "--new-machine") o.newMachine = true;
    else throw new Error(`unknown argument '${a}'`);
  }
  if (!["diff", "accept", "show"].includes(o.sub)) throw new Error(`unknown verb '${o.sub ?? ""}' (have: diff, accept, show)`);
  if (o.sub === "accept" && !o.packs.length) throw new Error("accept needs --pack <name>: name the game whose hash moved");
  if (o.sub === "accept" && (!o.why || o.why.length < 8)) throw new Error("accept needs --why \"<why the hash moved>\" (8 characters or more): a move is accepted with its reason");
  return o;
}

/** Packs to look at: the named ones, else every house game, every ledger and every observed pack. */
function packsOf(o, ctx, observed) {
  if (o.packs.length) return o.packs;
  const ledgers = fs.existsSync(ledgerDir(ctx.REPO)) ? fs.readdirSync(ledgerDir(ctx.REPO)).filter((f) => f.endsWith(".json")).map((f) => f.slice(0, -5)) : [];
  const house = findPacks([path.join(ctx.ENGINE, "packs")]).map((d) => path.basename(d));
  return [...new Set([...house, ...ledgers, ...Object.keys(observed.packs)])].sort();
}

function diff(o, ctx, machine) {
  const observed = readObserved(ctx.REPO);
  const steps = [], labels = [];
  for (const pack of packsOf(o, ctx, observed)) {
    const obs = observed.packs[pack];
    let ledger;
    try { ledger = readLedger(ctx.REPO, pack); } catch (e) { steps.push({ id: `hashes:${pack}`, ok: false, detail: e.message }); labels.push("FAIL"); continue; }
    const j = judgePack(pack, obs ? { ...obs, machine: obs.machine ?? machine } : null, ledger);
    const line = packLine(j, obs);
    steps.push({ id: `hashes:${pack}`, ok: line.status !== "FAIL", ...(line.status === "NOT RUN" ? { not_run: true } : {}), detail: line.text,
      ...(j.moved.length ? { moved: j.moved } : {}), ...(j.total ? { same: j.same, rows: j.total } : {}) });
    labels.push(line.status);
    if (j.moved.length) for (const m of j.moved) console.log(`#   ${pack} ${m.key}: ${m.was} -> ${m.now}`);
  }
  steps.forEach((s, i) => console.log(`${labels[i]}  ${s.id.padEnd(32)} ${s.detail}`));
  const exit = steps.some((s) => !s.ok && !s.not_run) ? 1 : steps.some((s) => s.not_run) ? 2 : 0;
  return emit("hashes", exit, { verb: "diff", steps });
}

function accept(o, ctx, machine) {
  const observed = readObserved(ctx.REPO);
  const refused = [], written = [];
  for (const pack of o.packs) {
    const obs = observed.packs[pack];
    if (!obs) { refused.push(`${pack}: no observed run (node devx/bin/tl.mjs pack check ${pack} first)`); continue; }
    if (!obs.complete) { refused.push(`${pack}: the last run was partial or failed (a --verbs/--test filter or a real failure): run node devx/bin/tl.mjs pack check ${pack} whole and green first`); continue; }
    if ((obs.machine ?? machine) !== machine) { refused.push(`${pack}: observed on ${obs.machine}, this is ${machine}`); continue; }
    let old = null;
    try { old = readLedger(ctx.REPO, pack); } catch (e) { refused.push(`${pack}: ${e.message}`); continue; }
    if (old && old.machine !== machine && !o.newMachine) { refused.push(`${pack}: the ledger is for ${old.machine}; this is ${machine}: add --new-machine to move it here`); continue; }
    const j = judgePack(pack, { ...obs, machine }, old && old.machine === machine ? old : null);
    // unstable rows stay listed (and out of rows) until a lane fixes the determinism defect and removes them by hand
    const unstable = Object.fromEntries(Object.entries(old?.unstable ?? {}).filter(([k]) => k in obs.rows));
    const rows = Object.fromEntries(Object.entries(obs.rows).filter(([k]) => !(k in unstable)));
    fs.mkdirSync(ledgerDir(ctx.REPO), { recursive: true });
    fs.writeFileSync(ledgerPath(ctx.REPO, pack), formatLedger({ machine, kernelApi: obs.kernelApi, why: o.why, rows, unstable }));
    written.push({ pack, moved: j.moved.length, new: j.new.length, gone: j.gone.length, rows: Object.keys(rows).length });
    console.log(`ACCEPT  hashes:${pack.padEnd(24)} ${Object.keys(rows).length} rows: ${j.moved.length} moved, ${j.new.length} new, ${j.gone.length} gone; why: ${o.why}`);
    for (const m of j.moved) console.log(`#   ${pack} ${m.key}: ${m.was} -> ${m.now}`);
  }
  for (const r of refused) console.log(`REFUSED  ${r}`);
  if (written.length) console.log(`# put the reason in the commit too: ${written.map((w) => `devx/hashes/${w.pack}.json`).join(", ")}`);
  return emit("hashes", refused.length ? 1 : 0, { verb: "accept", written, ...(refused.length ? { refused } : {}) });
}

function show(o, ctx) {
  const packs = o.packs.length ? o.packs : packsOf(o, ctx, { packs: {} });
  const shown = [];
  for (const pack of packs) {
    let l = null;
    try { l = readLedger(ctx.REPO, pack); } catch (e) { console.log(`FAIL  hashes:${pack}  ${e.message}`); return emit("hashes", 1, { verb: "show", error: e.message }); }
    if (!l) { console.log(`# ${pack}: no ledger`); continue; }
    console.log(`# ${pack}: ${Object.keys(l.rows).length} rows, machine ${l.machine}${l.kernelApi ? `, kernel API ${l.kernelApi}` : ""}${l.why ? `; why: ${l.why}` : ""}`);
    if (o.packs.length) for (const [k, r] of Object.entries(l.rows)) console.log(`  ${k.padEnd(36)} ${r}`);
    for (const [k, r] of Object.entries(l.unstable ?? {})) console.log(`  UNSTABLE ${k.padEnd(27)} ${r.join(" | ")}`);
    shown.push(pack);
  }
  return emit("hashes", 0, { verb: "show", packs: shown });
}

export async function execute(args, deps = {}) {
  const ctx = deps.ctx ?? realCtx;
  const machine = deps.machineId ?? machineId();
  let o;
  try { o = parseArgs(args); } catch (e) { return usage("hashes", `tl hashes: ${e.message}\n${HELP}`); }
  if (o.sub === "diff") return diff(o, ctx, machine);
  if (o.sub === "accept") return accept(o, ctx, machine);
  return show(o, ctx);
}

export async function run(args, ctx) { return execute(args, { ctx }); }
