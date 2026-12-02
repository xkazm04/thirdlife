// Rule tests-reachable (WP-06-03, built by lane ladder on the night of 2 Dec): a bot file that nothing runs is a finding.
// For each pack folder under params.roots (engine/packs, engine/templates), a top-level tests/*.gd must be
//   listed in the folder's pack.json `tests`, or
//   a ladder cell by name (tests/bot_ladder_<level>_<hand>.gd: `tl ladder` finds it on disk, devx/lib/ladder/cells.mjs), or
//   named by an `extends "..."`, `preload("...")`, `load("...")` or `load_script("...")` of another file of the same folder, or
//   byte-equal to the file at the same path in a template folder (it came with the template), or
//   named as `tests/<file>` in a block of engine/tools/selftest.d/.
// A ladder cell's hand (what follows its last `_`) must be one of idle, newcomer, regular, sharp, perfect, and its
// `extends "..."` target must exist. One note counts the ladder cells their manifest does not list (contracts/PACK.md:205
// still says every cell is listed: a question for the owner, not an error).
import { HANDS } from "../ladder/cells.mjs";

const REF = /(?:\bextends\s+|\bpreload\s*\(\s*|\bload\s*\(\s*|\bload_script\s*\(\s*)"([^"]+\.gd)"/g;

/** a/b/../c -> a/c */
function norm(p) {
  const out = [];
  for (const s of p.split("/")) { if (s === "" || s === ".") continue; if (s === "..") out.pop(); else out.push(s); }
  return out.join("/");
}
const dirOf = (f) => f.slice(0, f.lastIndexOf("/"));

/** The files a referring file names, as repo paths: relative to the referrer's folder and to the pack's root. */
function targets(ref, from, pack) {
  if (ref.startsWith("res://")) return [];
  return [norm(`${dirOf(from)}/${ref}`), norm(`${pack}/${ref}`)];
}

export function testsReachable(io, rule = {}) {
  const roots = rule.params?.roots ?? ["engine/packs/", "engine/templates/"];
  const templates = rule.params?.templates ?? ["engine/templates/"];
  const files = new Set(io.files);
  const packs = io.files.filter((f) => roots.some((r) => f.startsWith(r)) && f.split("/").length === 4 && f.endsWith("/pack.json")).map(dirOf);
  const tmplDirs = packs.filter((p) => templates.some((t) => p.startsWith(t)));
  const selftest = io.files.filter((f) => f.startsWith("engine/tools/selftest.d/") && f.endsWith(".sh")).map((f) => io.read(f)).join("\n");
  const findings = [];
  let unlisted = 0, cells = 0;
  for (const pack of packs) {
    let man = {};
    try { man = JSON.parse(io.read(`${pack}/pack.json`)); } catch { continue; }   // a broken manifest is lint's finding, not this rule's
    const listed = new Set((man.tests ?? []).map((t) => norm(`${pack}/${t}`)));
    const own = io.files.filter((f) => f.startsWith(`${pack}/`) && f.endsWith(".gd"));
    const named = new Set();
    for (const f of own) for (const m of io.read(f).matchAll(REF)) for (const t of targets(m[1], f, pack)) if (t !== f) named.add(t);
    const tests = own.filter((f) => dirOf(f) === `${pack}/tests`);
    for (const f of tests) {
      const base = f.slice(f.lastIndexOf("/") + 1), stem = base.slice(0, -3);
      if (stem.startsWith("bot_ladder_")) {
        cells++;
        if (!listed.has(f)) unlisted++;
        const cell = stem.slice("bot_ladder_".length), hand = cell.slice(cell.lastIndexOf("_") + 1);
        if (cell.lastIndexOf("_") <= 0 || !HANDS.includes(hand)) findings.push({ file: f, key: f, message: `a ladder cell's hand must be one of ${HANDS.join(", ")} (bot_ladder_<level>_<hand>.gd); '${hand}' is not` });
        for (const m of io.read(f).matchAll(/\bextends\s+"([^"]+\.gd)"/g)) {
          if (!targets(m[1], f, pack).some((t) => files.has(t))) findings.push({ file: f, key: `${f}>${m[1]}`, message: `the ladder cell extends "${m[1]}", which does not exist` });
        }
        continue;
      }
      if (listed.has(f) || named.has(f)) continue;
      const tmpl = tmplDirs.filter((t) => t !== pack).map((t) => `${t}/tests/${base}`).find((t) => files.has(t) && io.read(t) === io.read(f));
      if (tmpl) continue;
      if (selftest.includes(`tests/${base}`)) continue;
      findings.push({ file: f, key: f, message: `nothing runs this bot: not in ${pack}/pack.json tests, not a ladder cell, not extended, preloaded or loaded by a file of the pack, not a template's copy, not named in engine/tools/selftest.d` });
    }
  }
  return { findings, notes: [`${cells} ladder cells in ${packs.length} pack folders; ${unlisted} not listed in their manifest (tl ladder stages them; contracts/PACK.md:205 is the owner's question)`] };
}
