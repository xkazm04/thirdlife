// A ladder file (WP-05-02): one pack's ladder as a file in the repo, schema tl.ladder/1, so a figure has a file behind it and
// a change is read against it by one command. `tl ladder --save <file>` writes one, `--merge <file>` adds seeds to it,
// `--compare <file>` reads this run against it, `--print <file>` prints its markdown table. Unknown keys are errors; an
// absent value is an absent key. Pure apart from gitInfo (read-only git) and the file read/write helpers.
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { wilson } from "./cards/hands.mjs";
import { HANDS } from "./ladder/cells.mjs";
import { levelOrder } from "./ladder/grid.mjs";

export const SCHEMA = "tl.ladder/1";
const TOP = ["schema", "pack", "folder", "version", "head", "pack_tree", "dirty", "par", "cells"];
const CELL = ["cell", "level", "hand", "found", "completed", "wins", "pct", "lo", "hi", "draws", "gf", "ga", "frames", "seconds", "runs"];
const RUN = ["seed", "won", "gf", "ga", "frames", "hash"];

const extra = (o, keys, where) => { const bad = Object.keys(o).filter((k) => !keys.includes(k)); if (bad.length) throw new Error(`${where}: unknown key ${bad.join(", ")}`); };
const num = (v, where) => { if (typeof v !== "number" || !Number.isFinite(v)) throw new Error(`${where} must be a number`); };

/** Throws with the first fault; returns the object. */
export function validate(o) {
  if (!o || typeof o !== "object") throw new Error("not an object");
  extra(o, TOP, "ladder file");
  if (o.schema !== SCHEMA) throw new Error(`schema must be ${SCHEMA}`);
  for (const k of ["pack", "folder"]) if (typeof o[k] !== "string" || !o[k]) throw new Error(`${k} must be a string`);
  for (const k of ["version", "head", "pack_tree"]) if (o[k] !== undefined && typeof o[k] !== "string") throw new Error(`${k} must be a string`);
  if (o.dirty !== undefined && typeof o.dirty !== "boolean") throw new Error("dirty must be a boolean");
  if (o.par !== undefined) num(o.par, "par");
  if (!Array.isArray(o.cells)) throw new Error("cells must be a list");
  for (const c of o.cells) {
    extra(c, CELL, `cell ${c.cell}`);
    for (const k of ["cell", "level", "hand"]) if (typeof c[k] !== "string") throw new Error(`cell ${c.cell}: ${k} must be a string`);
    for (const k of CELL.slice(3, 14)) num(c[k], `cell ${c.cell}: ${k}`);
    if (!Array.isArray(c.runs)) throw new Error(`cell ${c.cell}: runs must be a list`);
    for (const r of c.runs) {
      extra(r, RUN, `cell ${c.cell} run ${r.seed}`);
      num(r.seed, `cell ${c.cell}: seed`);
      if (typeof r.won !== "boolean") throw new Error(`cell ${c.cell} run ${r.seed}: won must be a boolean`);
      for (const k of ["gf", "ga", "frames"]) num(r[k], `cell ${c.cell} run ${r.seed}: ${k}`);
      if (r.hash !== undefined && typeof r.hash !== "string") throw new Error(`cell ${c.cell} run ${r.seed}: hash must be a string`);
    }
  }
  return o;
}

export function readFile(file) { return validate(JSON.parse(fs.readFileSync(file, "utf8"))); }
export function writeFile(file, o) { validate(o); fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, JSON.stringify(o, null, 2) + "\n"); }

/** Read-only git facts of a pack folder: {head, pack_tree, dirty}; a fact git cannot give is left out. */
export function gitInfo(repo, packDir) {
  const g = (...a) => { try { return execFileSync("git", a, { cwd: repo, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim(); } catch { return null; } };
  const folder = path.relative(repo, packDir).split(path.sep).join("/");
  const head = g("rev-parse", "--short", "HEAD"), tree = g("rev-parse", `HEAD:${folder}`), st = g("status", "--porcelain", "--", folder);
  return { ...(head ? { head } : {}), ...(tree ? { pack_tree: tree } : {}), ...(st !== null ? { dirty: st.length > 0 } : {}) };
}

const r2 = (x) => +x.toFixed(2);
/** A file cell from its runs (and the draws and seconds the rows counted). */
export function cellOf(meta, runs, draws, seconds) {
  runs = [...runs].sort((a, b) => a.seed - b.seed);
  const n = runs.length, w = runs.filter((r) => r.won).length, iv = wilson(w, n), sum = (k) => runs.reduce((a, r) => a + r[k], 0);
  return { cell: meta.cell, level: meta.level, hand: meta.hand, found: n, completed: n, wins: w, pct: n ? Math.round(100 * w / n) : 0, lo: iv.lo, hi: iv.hi,
    draws, gf: n ? r2(sum("gf") / n) : 0, ga: n ? r2(sum("ga") / n) : 0, frames: n ? Math.round(sum("frames") / n) : 0, seconds: r2(seconds), runs };
}

/** rows of `tl ladder` (every cell complete) -> a tl.ladder/1 object. */
export function build({ manifest, folder, git = {}, par, rows }) {
  return validate({ schema: SCHEMA, pack: manifest.id ?? folder, folder, ...(manifest.version !== undefined ? { version: String(manifest.version) } : {}),
    ...git, ...(par !== undefined ? { par } : {}), cells: rows.map((r) => cellOf(r, r.runs, r.draws, r.seconds)) });
}

/** Why `old` cannot take seeds from this pack now, or null. */
export function mergeRefusal(old, { manifest, git = {} }) {
  if (old.pack !== (manifest.id ?? old.folder)) return `pack id ${manifest.id} is not the file's ${old.pack}`;
  if ((old.version ?? null) !== (manifest.version !== undefined ? String(manifest.version) : null)) return `pack version ${manifest.version} is not the file's ${old.version}`;
  if (!git.pack_tree || old.pack_tree !== git.pack_tree) return `the pack's tree ${git.pack_tree ?? "(unknown)"} is not the file's ${old.pack_tree ?? "(none)"}`;
  if (git.dirty !== false) return "the pack has uncommitted changes (or git could not say)";
  return null;
}

/** Seeds this run would add twice. -> ["cell:seed"] */
export function overlaps(old, rows) {
  const out = [];
  for (const r of rows) { const c = old.cells.find((x) => x.cell === r.cell); if (c) for (const s of r.runs) if (c.runs.some((x) => x.seed === s.seed)) out.push(`${r.cell}:${s.seed}`); }
  return out;
}

/** old + rows -> a new object (cells the file lacks are added). */
export function merge(old, rows, git = {}) {
  const cells = old.cells.map((c) => { const r = rows.find((x) => x.cell === c.cell); return r ? cellOf(c, [...c.runs, ...r.runs], c.draws + r.draws, c.seconds + r.seconds) : c; });
  for (const r of rows) if (!old.cells.some((c) => c.cell === r.cell)) cells.push(cellOf(r, r.runs, r.draws, r.seconds));
  return validate({ ...old, ...(git.head ? { head: git.head } : {}), cells });
}

const same = (a, b) => a.won === b.won && a.gf === b.gf && a.ga === b.ga && a.frames === b.frames;
const apart = (a, b) => a.n > 0 && b.n > 0 && (a.lo > b.hi || b.lo > a.hi);
const fig = (wins, n) => ({ wins, n, ...wilson(wins, n) });

/** Per cell in both: before, now, the difference in wins, the seeds both have and how many of them match by hash and by
 *  result, moved (intervals apart) and a word: "unchanged frame for frame" | "same results, state differs" | "". */
export function compare(old, rows) {
  return rows.filter((r) => old.cells.some((c) => c.cell === r.cell)).map((r) => {
    const c = old.cells.find((x) => x.cell === r.cell), before = fig(c.wins, c.completed), now = fig(r.wins, r.completed);
    const common = r.runs.map((x) => [c.runs.find((y) => y.seed === x.seed), x]).filter(([y]) => y);
    const sameHash = common.filter(([y, x]) => y.hash && x.hash && y.hash === x.hash).length, sameResult = common.filter(([y, x]) => same(y, x)).length;
    const word = common.length && sameHash === common.length ? "unchanged frame for frame" : common.length && sameResult === common.length ? "same results, state differs" : "";
    return { cell: r.cell, before, now, delta: now.wins - before.wins, seeds_both: common.length, same_hash: sameHash, same_result: sameResult, moved: apart(before, now), ...(word ? { word } : {}) };
  });
}

/** The whole comparison in one word: every cell unchanged frame for frame, or every cell same results. */
export function compareWord(cmp) {
  if (cmp.length && cmp.every((c) => c.word === "unchanged frame for frame")) return "unchanged frame for frame";
  if (cmp.length && cmp.every((c) => c.word)) return "same results, state differs";
  return "";
}

/** The markdown table of a file: levels down, hands across, `wins of n (lo..hi)`; other cells listed below. */
export function printTable(o) {
  const seeds = [...new Set(o.cells.map((c) => c.completed))].sort((a, b) => a - b).join("/");
  const out = [`${o.pack}${o.version ? ` ${o.version}` : ""} at ${o.head ?? "?"}${o.dirty ? " (dirty)" : ""}, pack tree ${o.pack_tree ? o.pack_tree.slice(0, 10) : "?"}; ${seeds} seeds a cell; wins of n (Wilson 95 %)`, ""];
  const levels = new Map();
  for (const c of o.cells) if (HANDS.includes(c.hand)) levels.set(c.level, (levels.get(c.level) ?? 0) + 1);
  const rungs = [...levels].filter(([, k]) => k >= 2).map(([l]) => l).sort(levelOrder);
  const hands = HANDS.filter((h) => o.cells.some((c) => rungs.includes(c.level) && c.hand === h));
  const show = (c) => (c ? `${c.wins} of ${c.completed} (${c.lo}..${c.hi})` : "-");
  if (rungs.length) {
    out.push(`| level | ${hands.join(" | ")} |`, `|---|${hands.map(() => "---").join("|")}|`);
    for (const l of rungs) out.push(`| ${l} | ${hands.map((h) => show(o.cells.find((c) => c.level === l && c.hand === h))).join(" | ")} |`);
  }
  const other = o.cells.filter((c) => !rungs.includes(c.level) || !HANDS.includes(c.hand));
  if (other.length) out.push("", ...other.map((c) => `- ${c.cell}: ${show(c)}`));
  return out.join("\n");
}
