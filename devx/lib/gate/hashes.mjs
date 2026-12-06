// WP-06-07: the committed hash ledger. One file per pack folder, devx/hashes/<pack>.json (schema tl.hashes/1), so lanes on
// different games never touch the same file. A row is "<first 16 hex of the state hash>@<frames>" keyed by unit:
// "smoke", "bot:<test>", "invariants", "invariants.bot" (the bot the invariants verb replays twice). Lint carries no hash.
// Every packs run (the gate step, tl pack check) writes what it saw to .tl/gate-packs/hashes.observed.json; the judge compares
// it with the ledger: a row that differs is `moved` (a FAIL until accepted), a run with no row is `new`, a row with no run
// (in a complete run) is `gone` (both notes). A ledger made on another machine is not compared. Rows a recording saw differ
// between two runs sit under `unstable` with both values and are never compared (a determinism finding, not a baseline).
import fs from "node:fs";
import path from "node:path";

export const SCHEMA = "tl.hashes/1";
const KEYS = ["schema", "machine", "kernelApi", "why", "rows", "unstable"];
const ROW = /^[0-9a-f]{16}@\d+$/;

export const ledgerDir = (REPO) => path.join(REPO, "devx", "hashes");
export const ledgerPath = (REPO, pack) => path.join(ledgerDir(REPO), `${pack}.json`);
export const observedPath = (REPO) => path.join(REPO, ".tl", "gate-packs", "hashes.observed.json");
export const acceptCmd = (pack) => `node devx/bin/tl.mjs hashes accept --pack ${pack} --why "<the reason>"`;

/** The rows one verb run gives: {unit: "<16 hex>@<frames>"}; none when its verify line carries no state hash. */
export function rowsOf(verb, v) {
  const out = {}, m = v?.metrics ?? {};
  const row = (h, f) => (typeof h === "string" && h.length >= 16 && Number.isInteger(f) ? `${h.slice(0, 16)}@${f}` : null);
  const a = row(m.state_hash, v?.frames), b = row(m.bot_state_hash, m.bot_frames);
  if (a) out[verb] = a;
  if (b) out[`${verb}.bot`] = b;
  return out;
}

/** A ledger object from its text, or throws with the reason. Unknown keys and malformed rows are errors. */
export function parseLedger(text, where = "ledger") {
  let j;
  try { j = JSON.parse(text); } catch (e) { throw new Error(`${where} does not parse: ${String(e.message).split("\n")[0]}`); }
  if (!j || typeof j !== "object" || Array.isArray(j)) throw new Error(`${where} is not an object`);
  const unknown = Object.keys(j).filter((k) => !KEYS.includes(k));
  if (unknown.length) throw new Error(`${where}: unknown key(s) ${unknown.join(", ")}`);
  if (j.schema !== SCHEMA) throw new Error(`${where}: schema is ${JSON.stringify(j.schema)}, want ${SCHEMA}`);
  if (typeof j.machine !== "string" || !j.machine) throw new Error(`${where}: no machine`);
  if (!j.rows || typeof j.rows !== "object") throw new Error(`${where}: no rows`);
  for (const [k, r] of Object.entries(j.rows)) if (!ROW.test(r)) throw new Error(`${where}: row ${k} is ${JSON.stringify(r)}, want <16 hex>@<frames>`);
  for (const [k, r] of Object.entries(j.unstable ?? {}))
    if (!Array.isArray(r) || r.length < 2 || !r.every((x) => ROW.test(x))) throw new Error(`${where}: unstable ${k} must list two or more rows`);
  return j;
}

/** The ledger of one pack, null when it has none (a malformed file throws). */
export function readLedger(REPO, pack) {
  const p = ledgerPath(REPO, pack);
  if (!fs.existsSync(p)) return null;
  return parseLedger(fs.readFileSync(p, "utf8"), path.relative(REPO, p).split(path.sep).join("/"));
}

const sortObj = (o) => Object.fromEntries(Object.keys(o).sort().map((k) => [k, o[k]]));

/** The file text: fixed top-level order, rows sorted, one row per line, LF. */
export function formatLedger(l) {
  const lines = ["{", `  "schema": ${JSON.stringify(SCHEMA)},`, `  "machine": ${JSON.stringify(l.machine)},`];
  if (l.kernelApi) lines.push(`  "kernelApi": ${JSON.stringify(l.kernelApi)},`);
  if (l.why) lines.push(`  "why": ${JSON.stringify(l.why)},`);
  const block = (name, o, last) => {
    const ks = Object.keys(o).sort();
    if (!ks.length) return lines.push(`  ${JSON.stringify(name)}: {}${last ? "" : ","}`);
    lines.push(`  ${JSON.stringify(name)}: {`);
    ks.forEach((k, i) => lines.push(`    ${JSON.stringify(k)}: ${JSON.stringify(o[k])}${i < ks.length - 1 ? "," : ""}`));
    lines.push(`  }${last ? "" : ","}`);
  };
  const unstable = l.unstable && Object.keys(l.unstable).length ? l.unstable : null;
  block("rows", l.rows, !unstable);
  if (unstable) block("unstable", unstable, true);
  lines.push("}");
  return lines.join("\n") + "\n";
}

/** The observation file: {schema, packs: {<pack>: {machine, kernelApi?, complete, rows, at}}}. Missing or broken -> empty. */
export function readObserved(REPO) {
  try { const j = JSON.parse(fs.readFileSync(observedPath(REPO), "utf8")); return j && j.packs ? j : { schema: "tl.hashes.observed/1", packs: {} }; }
  catch { return { schema: "tl.hashes.observed/1", packs: {} }; }
}

/** Merges this run's packs into the observation file (other packs' last observations stay). */
export function writeObserved(REPO, packs) {
  const o = readObserved(REPO);
  for (const [k, v] of Object.entries(packs)) o.packs[k] = { ...v, rows: sortObj(v.rows) };
  o.packs = sortObj(o.packs);
  fs.mkdirSync(path.dirname(observedPath(REPO)), { recursive: true });
  const tmp = `${observedPath(REPO)}.${process.pid}.tmp`;   // never a torn file for a reader; two runs at once: the later write wins
  fs.writeFileSync(tmp, JSON.stringify(o, null, 1) + "\n");
  fs.renameSync(tmp, observedPath(REPO));
  return o;
}

/** Judge one pack. obs = {machine, complete, rows}; ledger = parsed ledger or null.
 *  -> {pack, status: "same"|"moved"|"no-ledger"|"other-machine"|"not-observed", same, total, moved:[{key,was,now}], new:[], gone:[], skipped:[]} */
export function judgePack(pack, obs, ledger) {
  const r = { pack, status: "same", same: 0, total: 0, moved: [], new: [], gone: [], skipped: [] };
  if (!obs) return { ...r, status: "not-observed" };
  if (!ledger) return { ...r, status: "no-ledger", new: Object.keys(obs.rows) };
  if (ledger.machine !== obs.machine) return { ...r, status: "other-machine", ledgerMachine: ledger.machine };
  const unstable = ledger.unstable ?? {};
  for (const [k, now] of Object.entries(obs.rows)) {
    if (k in unstable) { r.skipped.push(k); continue; }
    if (!(k in ledger.rows)) { r.new.push(k); continue; }
    r.total++;
    if (ledger.rows[k] === now) r.same++; else r.moved.push({ key: k, was: ledger.rows[k], now });
  }
  if (obs.complete) for (const k of Object.keys(ledger.rows)) if (!(k in obs.rows)) { r.gone.push(k); r.total++; }
  if (r.moved.length) r.status = "moved";
  return r;
}

const short = (row) => `${row.slice(0, 8)}..${row.slice(row.indexOf("@"))}`;

/** One human line for a judged pack: {status: "PASS"|"FAIL"|"NOTE"|"NOT RUN", text}. */
export function packLine(j, obs) {
  const notes = [];
  if (j.new.length) notes.push(`new (not in the ledger): ${j.new.slice(0, 4).join(", ")}${j.new.length > 4 ? ` (+${j.new.length - 4} more)` : ""}`);
  if (j.gone.length) notes.push(`gone (in the ledger, not run): ${j.gone.slice(0, 4).join(", ")}${j.gone.length > 4 ? ` (+${j.gone.length - 4} more)` : ""}`);
  if (j.skipped.length) notes.push(`${j.skipped.length} unstable row(s) not compared`);
  if (obs && !obs.complete) notes.push("partial or failed run");
  const tail = notes.length ? `; ${notes.join("; ")}` : "";
  if (j.status === "not-observed") return { status: "NOT RUN", text: `no observed run: node devx/bin/tl.mjs pack check ${j.pack}` };
  if (j.status === "no-ledger") return { status: "NOTE", text: `no ledger (devx/hashes/${j.pack}.json): ${j.new.length} rows not compared; to record: ${acceptCmd(j.pack)}` };
  if (j.status === "other-machine") return { status: "NOTE", text: `hashes not compared: the ledger is for ${j.ledgerMachine}` };
  if (j.status === "moved") {
    const m0 = j.moved[0];
    return { status: "FAIL", text: `[${j.same}/${j.total}] hashes moved: ${m0.key} ${short(m0.was)} -> ${short(m0.now)}${j.moved.length > 1 ? ` (+${j.moved.length - 1} more)` : ""}; if intended: ${acceptCmd(j.pack)}, and say why in the commit${tail}` };
  }
  return { status: "PASS", text: `[${j.same}/${j.total}] as recorded${tail}` };
}

/** The rows of a ledger from two recordings of one pack: rows equal in both are kept; a row that differs goes to unstable with
 *  both values; a row only one recording has is left out (and named in `missing`). */
export function twoRecordings(a, b) {
  const rows = {}, unstable = {}, missing = [];
  for (const k of new Set([...Object.keys(a), ...Object.keys(b)])) {
    if (!(k in a) || !(k in b)) { missing.push(k); continue; }
    if (a[k] === b[k]) rows[k] = a[k]; else unstable[k] = [a[k], b[k]];
  }
  return { rows: sortObj(rows), unstable: sortObj(unstable), missing: missing.sort() };
}
