// Gate step `lineage` (fast, no Godot): every house pack copied from a source is held to that source, file by file.
// The pack fence (lint.gd) forbids a pack from loading another pack's scripts, so a house game reuses a base by copying it.
// The ledger engine/packs/lineage.json (tl.lineage/1) names each family (a source dir and the packs copied from it) and each
// pack's declared forks (a shared file the pack changed, with a why and the sha256 of the source file when the fork was
// reviewed) and absences (a source file the pack does not carry, with a why). Every other shared file must equal the source's.
// Shared = the source's scripts/**, gen/**, assets/** (every one: the pack lacks one only as a declared absence) and every
// tests/**/*.gd both sides have. Equal = byte-equal with CRLF read as LF in text files (as engine/kernel/runner/lint_base.gd).
// Also: a pack dir not in the ledger carrying >= half of a source's scripts/ + gen/ .gd files equal is an undeclared copy, and
// a pack whose pack.json says "base": X must be in the family of engine/templates/X. found = pack entries of the ledger,
// completed = those compared (pack and source dirs read); no ledger or 0 families is found 0, never a pass.
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

export const id = "lineage";
export const tiers = ["fast", "full"];
export const paths = ["engine/packs/**", "engine/templates/**"];
export const LEDGER = "engine/packs/lineage.json";
export const SCHEMA = "tl.lineage/1";
const PACK_ROOTS = ["engine/packs", "engine/templates"];
const SHARED_ALL = ["scripts", "gen", "assets"];

const isObj = (v) => v !== null && typeof v === "object" && !Array.isArray(v);
const str = (v) => typeof v === "string" && v.length > 0;

/** Files under dir/sub (recursive), relative to dir with "/" separators, sorted; *.import and *.uid are Godot's, not the game's. */
export function listFiles(dir, sub) {
  const out = [];
  const walk = (rel) => {
    let ents = [];
    try { ents = fs.readdirSync(path.join(dir, rel), { withFileTypes: true }); } catch { return; }
    for (const e of ents) {
      const r = rel ? `${rel}/${e.name}` : e.name;
      if (e.isDirectory()) walk(r);
      else if (e.isFile() && !e.name.endsWith(".import") && !e.name.endsWith(".uid")) out.push(r);
    }
  };
  walk(sub);
  return out.sort();
}

/** A file's content as compared: text (no NUL in it) with CRLF read as LF; binary as bytes. null when unreadable. */
export function contentOf(file) {
  let buf;
  try { buf = fs.readFileSync(file); } catch { return null; }
  if (buf.includes(0)) return { binary: true, buf };
  return { binary: false, buf: Buffer.from(buf.toString("utf8").replace(/\r\n/g, "\n"), "utf8") };
}
export const sha256 = (c) => crypto.createHash("sha256").update(c.buf).digest("hex");

/** Myers' O((N+M)D) shortest edit script length -> {added, removed} lines from a to b. */
export function lineDelta(aText, bText) {
  const a = aText.split("\n"), b = bText.split("\n");
  let s = 0;
  while (s < a.length && s < b.length && a[s] === b[s]) s++;
  let ea = a.length, eb = b.length;
  while (ea > s && eb > s && a[ea - 1] === b[eb - 1]) { ea--; eb--; }
  const A = a.slice(s, ea), B = b.slice(s, eb), n = A.length, m = B.length, max = n + m;
  if (!n || !m) return { added: m, removed: n };
  const v = new Int32Array(2 * max + 2);
  for (let d = 0; d <= max; d++) {
    for (let k = -d; k <= d; k += 2) {
      let x = k === -d || (k !== d && v[max + k - 1] < v[max + k + 1]) ? v[max + k + 1] : v[max + k - 1] + 1;
      let y = x - k;
      while (x < n && y < m && A[x] === B[y]) { x++; y++; }
      v[max + k] = x;
      if (x >= n && y >= m) { const lcs = (n + m - d) / 2; return { added: m - lcs, removed: n - lcs }; }
    }
  }
  return { added: m, removed: n };
}

const allowed = (o, keys, where, errs) => { for (const k of Object.keys(o)) if (!keys.includes(k)) errs.push(`${where}: unknown key '${k}'`); };

/** Shape check of a parsed ledger (unknown keys are errors; absent = omitted, never null). -> [message] */
export function validateLedger(l) {
  const errs = [];
  if (!isObj(l)) return [`${LEDGER}: not an object`];
  allowed(l, ["schema", "about", "families"], "ledger", errs);
  if (l.schema !== SCHEMA) errs.push(`ledger: schema must be "${SCHEMA}"`);
  if ("about" in l && !str(l.about)) errs.push("ledger: about must be a non-empty string when present");
  if (!Array.isArray(l.families)) { errs.push("ledger: families must be a list"); return errs; }
  l.families.forEach((f, i) => {
    const fw = `families[${i}]`;
    if (!isObj(f)) { errs.push(`${fw}: not an object`); return; }
    allowed(f, ["source", "packs"], fw, errs);
    if (!str(f.source)) errs.push(`${fw}: source must be a repo-relative dir`);
    if (!Array.isArray(f.packs) || !f.packs.length) { errs.push(`${fw}: packs must be a non-empty list`); return; }
    f.packs.forEach((p, j) => {
      const pw = `${fw}.packs[${j}]`;
      if (!isObj(p)) { errs.push(`${pw}: not an object`); return; }
      allowed(p, ["pack", "forks", "absent"], pw, errs);
      if (!str(p.pack)) errs.push(`${pw}: pack must be a repo-relative dir`);
      for (const [key, keys] of [["forks", ["file", "why", "source_sha256"]], ["absent", ["file", "why"]]]) {
        if (!(key in p)) continue;
        if (!Array.isArray(p[key]) || !p[key].length) { errs.push(`${pw}.${key}: a non-empty list when present (omit it when none)`); continue; }
        p[key].forEach((e, n) => {
          const ew = `${pw}.${key}[${n}]`;
          if (!isObj(e)) { errs.push(`${ew}: not an object`); return; }
          allowed(e, keys, ew, errs);
          if (!str(e.file)) errs.push(`${ew}: file must be a path inside the pack`);
          if (!str(e.why)) errs.push(`${ew}: why must say why the copy differs`);
          if (key === "forks" && !/^[0-9a-f]{64}$/.test(String(e.source_sha256 ?? ""))) errs.push(`${ew}: source_sha256 must pin the source file's sha256 (CRLF read as LF)`);
        });
      }
    });
  });
  return errs;
}

/** Pack dirs (a pack.json directly inside) under the roots, repo-relative. */
function packDirs(root) {
  const out = [];
  for (const r of PACK_ROOTS) {
    let ents = [];
    try { ents = fs.readdirSync(path.join(root, r), { withFileTypes: true }); } catch { continue; }
    for (const e of ents) if (e.isDirectory() && fs.existsSync(path.join(root, r, e.name, "pack.json"))) out.push(`${r}/${e.name}`);
  }
  return out.sort();
}

/** One pack against its source. -> {compared, equal, forks:[{file, added, removed}|{file, binary}], failures:[why]} */
export function comparePack(root, source, entry) {
  const sDir = path.join(root, source), pDir = path.join(root, entry.pack);
  const forks = new Map((entry.forks ?? []).map((f) => [f.file, f]));
  const absent = new Map((entry.absent ?? []).map((f) => [f.file, f]));
  const failures = [], out = [];
  const files = new Set(SHARED_ALL.flatMap((s) => listFiles(sDir, s)));
  for (const t of listFiles(sDir, "tests")) if (t.endsWith(".gd") && fs.existsSync(path.join(pDir, t))) files.add(t);
  let equal = 0;
  for (const file of [...files].sort()) {
    const src = contentOf(path.join(sDir, file)), mine = contentOf(path.join(pDir, file));
    if (!mine) {
      if (absent.has(file)) continue;
      failures.push(`${entry.pack}/${file}: missing, the source ${source} has it (copy it, or declare it absent with a why)`);
      continue;
    }
    if (absent.has(file)) failures.push(`stale absent: ${file} is in ${entry.pack} (drop the absent entry)`);
    const same = src.buf.equals(mine.buf), fork = forks.get(file);
    if (same) {
      if (fork) failures.push(`stale fork: ${file} equals the source (${entry.pack}; drop the fork entry)`); else equal++;
      continue;
    }
    if (!fork) { failures.push(`${entry.pack}/${file} differs from ${source}, not a declared fork`); continue; }
    if (sha256(src) !== fork.source_sha256) failures.push(`source moved under fork ${file} (${entry.pack}): ${source}/${file} is now ${sha256(src).slice(0, 12)}, the fork was reviewed at ${fork.source_sha256.slice(0, 12)}: review and re-pin`);
    out.push(src.binary || mine.binary ? { file, binary: true } : { file, ...lineDelta(src.buf.toString("utf8"), mine.buf.toString("utf8")) });
  }
  for (const f of forks.keys()) if (!files.has(f)) failures.push(`fork ${f} (${entry.pack}): not a shared file (the source or the pack lacks it)`);
  for (const f of absent.keys()) if (!files.has(f) && !fs.existsSync(path.join(sDir, f))) failures.push(`absent ${f} (${entry.pack}): the source ${source} has no such file`);
  return { compared: files.size, equal, forks: out, failures };
}

/** .gd files of dir's scripts/ and gen/ -> Map(rel -> content). */
function gdOf(dir) {
  const m = new Map();
  for (const f of ["scripts", "gen"].flatMap((s) => listFiles(dir, s))) if (f.endsWith(".gd")) m.set(f, contentOf(path.join(dir, f)));
  return m;
}

/** Pure core. ledger = parsed lineage.json, or null when there is none.
 *  -> {ok, found, completed, families, packs:[{pack, source, compared, equal, forks}], forks:[{pack, file, added, removed}], failures:[{pack?, why}]} */
export function checkLineage(root, ledger) {
  if (ledger == null) return { ok: false, found: 0, completed: 0, families: 0, packs: [], forks: [], failures: [{ why: `no ledger ${LEDGER}: nothing is held to its source` }] };
  const shape = validateLedger(ledger);
  if (shape.length) return { ok: false, found: 0, completed: 0, families: 0, packs: [], forks: [], failures: shape.map((why) => ({ why: `${LEDGER}: ${why}` })) };
  const families = ledger.families;
  const failures = [], packs = [], forks = [];
  let found = 0, completed = 0;
  const listed = new Map();   // pack -> source
  for (const fam of families) {
    const srcOk = fs.existsSync(path.join(root, fam.source, "pack.json"));
    if (!srcOk) failures.push({ why: `family source ${fam.source}: no pack.json there` });
    for (const entry of fam.packs) {
      found++;
      if (listed.has(entry.pack)) { failures.push({ pack: entry.pack, why: `${entry.pack} is listed twice (under ${listed.get(entry.pack)} and ${fam.source})` }); continue; }
      listed.set(entry.pack, fam.source);
      if (!fs.existsSync(path.join(root, entry.pack, "pack.json"))) { failures.push({ pack: entry.pack, why: `${entry.pack}: no pack.json there` }); continue; }
      if (!srcOk) continue;
      const r = comparePack(root, fam.source, entry);
      completed++;
      packs.push({ pack: entry.pack, source: fam.source, compared: r.compared, equal: r.equal, forks: r.forks });
      for (const f of r.forks) forks.push({ pack: entry.pack, ...f });
      for (const why of r.failures) failures.push({ pack: entry.pack, why });
    }
  }
  const sources = new Set(families.map((f) => f.source));
  const srcGd = new Map([...sources].filter((s) => fs.existsSync(path.join(root, s))).map((s) => [s, gdOf(path.join(root, s))]));
  for (const dir of packDirs(root)) {
    let man = {};
    try { man = JSON.parse(fs.readFileSync(path.join(root, dir, "pack.json"), "utf8")); } catch { /* lint's to judge */ }
    if (typeof man.base === "string" && listed.get(dir) !== `engine/templates/${man.base}`)
      failures.push({ pack: dir, why: `${dir} declares base ${man.base} but is not in its family (engine/templates/${man.base} in ${LEDGER})` });
    if (sources.has(dir) || listed.has(dir)) continue;
    const mine = gdOf(path.join(root, dir));
    for (const [src, gd] of srcGd) {
      if (!gd.size) continue;
      let eq = 0;
      for (const [f, c] of gd) { const m = mine.get(f); if (c && m && c.buf.equals(m.buf)) eq++; }
      if (eq * 2 >= gd.size) failures.push({ pack: dir, why: `${dir}: undeclared copy of ${src} (${eq} of ${gd.size} files equal): add it to ${LEDGER}` });
    }
  }
  return { ok: found > 0 && completed === found && failures.length === 0, found, completed, families: families.length, packs, forks, failures };
}

/** The ledger at root, parsed; null when absent; throws a readable error when it does not parse. */
export function readLedger(root) {
  const f = path.join(root, LEDGER);
  if (!fs.existsSync(f)) return null;
  try { return JSON.parse(fs.readFileSync(f, "utf8")); } catch (e) { throw new Error(`${LEDGER} does not parse: ${String(e.message).split("\n")[0]}`); }
}

const forkLine = (f) => `${f.pack.split("/").pop()} ${f.file} ${f.binary ? "binary" : `+${f.added}/-${f.removed}`}`;

export async function run(ctx) {
  let ledger;
  try { ledger = readLedger(ctx.REPO); } catch (e) { return { ok: false, found: 0, completed: 0, detail: e.message }; }
  const r = checkLineage(ctx.REPO, ledger);
  try {   // the whole report (every fork's +/- lines) next to the gate's other logs
    fs.mkdirSync(path.join(ctx.REPO, ".tl", "last"), { recursive: true });
    fs.writeFileSync(path.join(ctx.REPO, ".tl", "last", "lineage.json"), JSON.stringify({ schema: "tl.lineage.report/1", ...r }, null, 1) + "\n");
  } catch { /* the verdict does not depend on the log */ }
  const held = r.packs.reduce((a, p) => a + p.equal, 0);
  const counts = `found ${r.found}, completed ${r.completed}; ${r.families} families, ${held} files held equal, ${r.forks.length} declared forks`;
  if (!r.ok) return { ok: false, found: r.found, completed: r.completed, detail: `${counts}; FAILED ${r.failures.length}: ${r.failures.map((f) => f.why).join(" | ")}; report .tl/last/lineage.json` };
  return { ok: true, found: r.found, completed: r.completed, detail: `${counts} (${r.forks.map(forkLine).join(", ")}); report .tl/last/lineage.json` };
}
