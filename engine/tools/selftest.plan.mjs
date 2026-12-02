// selftest.plan.mjs: the kernel suite's shard plan and its committed case list (WP-06-01). Pure Node, no dependency; selftest.sh
// calls it, devx tests import it. Same input, same plan.
//   node selftest.plan.mjs shard <blocks dir> <weights.tsv> <i> <n>   the blocks of shard i of n, one per line, in C sort order
//   node selftest.plan.mjs list <blocks dir> <weights.tsv> <n>        one "shard i/n: S s, B blocks: a.sh b.sh" line per shard
//   node selftest.plan.mjs law <blocks dir> <manifest.tsv> <out dir>  the case-list law, one "name<US>why<US>note" line per verdict
//   node selftest.plan.mjs write <manifest.tsv> <weights.tsv> <out dir> [blocks dir]   rewrite the rows of the blocks that ran
//                                                                        (and drop the rows of blocks no longer in the dir)
// Files: the manifest has one "block<TAB>case" row per case; the weights file one "block<TAB>seconds" row per block. Weights are
// machine time used only to balance shards: no verdict reads them. <out dir> holds the run's cases.tsv ("block<TAB>case", one row
// per verdict of a case, in run order) and blocks.tsv ("block<TAB>cases<TAB>seconds", one row per block that ran).
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

export const DEFAULT_WEIGHT = 30;   // seconds for a block the weights file does not know
const cmp = (a, b) => (a < b ? -1 : a > b ? 1 : 0);   // the C locale's byte order for ASCII names

/** The blocks selftest.sh would source: *.sh files not starting with "_", C order, with their tags. -> [{name, needs[], window}] */
export function discoverBlocks(dir) {
  return fs.readdirSync(dir, { withFileTypes: true })
    .filter((e) => e.isFile() && e.name.endsWith(".sh") && !e.name.startsWith("_")).map((e) => e.name).sort(cmp)
    .map((name) => {
      const txt = fs.readFileSync(path.join(dir, name), "utf8");
      const needs = [];
      for (const m of txt.matchAll(/^# needs:.*$/gm)) for (const n of m[0].matchAll(/[0-9]{3}-[A-Za-z0-9_-]*\.sh/g)) needs.push(n[0]);
      return { name, needs, window: /^# window: yes\b/m.test(txt) };
    });
}

/** A two-column TSV as rows of [a, b]; a missing file is null. Blank lines and "#" lines are skipped. */
export function readTsv(file) {
  if (!file || !fs.existsSync(file)) return null;
  return fs.readFileSync(file, "utf8").split(/\r?\n/).filter((l) => l && !l.startsWith("#")).map((l) => l.split("\t"));
}
export const readWeights = (file) => new Map((readTsv(file) ?? []).map(([b, s]) => [b, Number(s) || 0]));

/** -> [{blocks[], seconds}] of length n. A unit is a block with every block its "# needs:" lines join it to (transitively); all
 *  "# window: yes" blocks form one unit pinned to shard 1; units by weight descending (ties by name) go to the lightest shard. */
export function planShards(blocks, weights, n) {
  if (!Number.isInteger(n) || n < 1) throw new Error(`shard count must be a whole number from 1 (got ${n})`);
  const parent = new Map(blocks.map((b) => [b.name, b.name]));
  const find = (x) => { while (parent.get(x) !== x) { parent.set(x, parent.get(parent.get(x))); x = parent.get(x); } return x; };
  const join = (a, b) => { const ra = find(a), rb = find(b); if (ra !== rb) { const [lo, hi] = cmp(ra, rb) < 0 ? [ra, rb] : [rb, ra]; parent.set(hi, lo); } };
  for (const b of blocks) for (const need of b.needs) if (parent.has(need)) join(b.name, need);
  const windowed = blocks.filter((b) => b.window).map((b) => b.name);
  for (const w of windowed.slice(1)) join(windowed[0], w);
  const units = new Map();
  for (const b of blocks) { const r = find(b.name); if (!units.has(r)) units.set(r, []); units.get(r).push(b.name); }
  const weightOf = (names) => names.reduce((a, x) => a + (weights.has(x) ? weights.get(x) : DEFAULT_WEIGHT), 0);
  const shards = Array.from({ length: n }, () => ({ blocks: [], seconds: 0 }));
  const put = (i, names) => { shards[i].blocks.push(...names); shards[i].seconds += weightOf(names); };
  const pinned = windowed.length ? find(windowed[0]) : null;
  if (pinned) put(0, units.get(pinned));
  const rest = [...units.entries()].filter(([r]) => r !== pinned).map(([r, names]) => ({ r, names, w: weightOf(names) }))
    .sort((a, b) => b.w - a.w || cmp(a.r, b.r));
  for (const u of rest) {
    let best = 0;
    for (let i = 1; i < n; i++) if (shards[i].seconds < shards[best].seconds) best = i;
    put(best, u.names);
  }
  for (const s of shards) s.blocks.sort(cmp);
  return shards;
}

/** The command that writes the rows of these blocks (and only them) into the list: what a builder runs after adding or
 *  changing a block's cases on purpose. */
export const writeCommand = (blocks) => `bash engine/tools/selftest.sh --blocks=${[...new Set(blocks)].sort(cmp).join(",")} --write-manifest`;
const few = (xs, k = 5) => xs.slice(0, k).join(", ") + (xs.length > k ? ` (+${xs.length - k} more)` : "");

/** The case-list law over the blocks that ran. -> [{name, why, note}] (why "" is a PASS). */
export function judgeManifest({ dirBlocks, manifest, ran, cases, manifestFile = "the case list", rerun = "bash engine/tools/selftest.sh --write-manifest" }) {
  if (!manifest) return [{ name: "selftest.manifest", why: `no case list at ${manifestFile}; write it with: ${rerun}`, note: "" }];
  const key = (b, c) => `${b}\t${c}`;
  const ranSet = new Set(ran.map((r) => r.block));
  const dirSet = new Set(dirBlocks);
  const listed = new Set(manifest.map(([b, c]) => key(b, c)));
  const seen = new Set(cases.map(([b, c]) => key(b, c)));
  const out = [];
  const missingRows = manifest.filter(([b, c]) => (ranSet.has(b) && !seen.has(key(b, c))) || !dirSet.has(b));
  const missing = missingRows.map(([b, c]) => (dirSet.has(b) ? `${c} (${b})` : `${c} (${b}: no such block)`));
  // a gone block's rows are dropped by any --write-manifest run; a block that ran without a listed case rewrites its own rows
  const fixMissing = missingRows.filter(([b]) => dirSet.has(b)).map(([b]) => b);
  if (missing.length) out.push({ name: "selftest.manifest.missing", why: `${missing.length} listed case(s) did not run: ${few(missing)}; if intended: ${fixMissing.length ? writeCommand(fixMissing) : rerun}` });
  const unlistedRows = cases.filter(([b, c]) => !listed.has(key(b, c)));
  const unlisted = unlistedRows.map(([b, c]) => `${c} (${b})`);
  if (unlisted.length) out.push({ name: "selftest.manifest.unlisted", why: `${unlisted.length} case(s) ran and are not in ${manifestFile}: ${few([...new Set(unlisted)])}; to add them, run their blocks alone: ${writeCommand(unlistedRows.map(([b]) => b))}` });
  const count = new Map();
  for (const [, c] of cases) count.set(c, (count.get(c) ?? 0) + 1);
  const dup = [...count].filter(([, k]) => k > 1).map(([c, k]) => `${c} (${k} times)`);
  if (dup.length) out.push({ name: "selftest.manifest.duplicate", why: `${dup.length} case name(s) ran more than once: ${few(dup)}` });
  const withCases = new Set(cases.map(([b]) => b));
  const empty = ran.map((r) => r.block).filter((b) => !withCases.has(b));
  if (empty.length) out.push({ name: "selftest.manifest.empty", why: `${empty.length} block(s) ran no case: ${few(empty)}` });
  if (!out.length) {
    const n = manifest.filter(([b]) => ranSet.has(b)).length;
    out.push({ name: "selftest.manifest", why: "", note: `${n} cases of ${ranSet.size} blocks as listed` });
  }
  return out;
}

/** The run's own record in <out>: {ran:[{block, cases, seconds}], cases:[[block, case]]}. */
export function readRun(out) {
  const ran = (readTsv(path.join(out, "blocks.tsv")) ?? []).map(([block, c, s]) => ({ block, cases: Number(c) || 0, seconds: Number(s) || 0 }));
  return { ran, cases: readTsv(path.join(out, "cases.tsv")) ?? [] };
}

/** New manifest and weights text: the rows of the blocks that ran are replaced by what ran; other rows are kept, except the
 *  rows (and weights) of blocks that no longer exist when dirBlocks is given. */
export function rewrite({ manifest, weights, ran, cases, dirBlocks = null }) {
  const ranSet = new Set(ran.map((r) => r.block));
  const exists = (b) => !dirBlocks || dirBlocks.includes(b);
  const keep = (manifest ?? []).filter(([b]) => !ranSet.has(b) && exists(b));
  const rows = [...keep, ...cases].map(([b, c], i) => ({ b, c, i }));
  rows.sort((x, y) => cmp(x.b, y.b) || x.i - y.i);
  const w = new Map([...weights].filter(([b]) => exists(b)));
  for (const r of ran) w.set(r.block, r.seconds);
  return {
    manifest: rows.map((r) => `${r.b}\t${r.c}\n`).join(""),
    weights: [...w].sort((a, b) => cmp(a[0], b[0])).map(([b, s]) => `${b}\t${s}\n`).join(""),
    rows: rows.length, blocks: ranSet.size,
  };
}

function main(argv) {
  const [cmd, ...a] = argv;
  if (cmd === "shard" || cmd === "list") {
    const [dir, wfile, ...rest] = a;
    const n = Number(cmd === "shard" ? rest[1] : rest[0]);
    const shards = planShards(discoverBlocks(dir), readWeights(wfile), n);
    if (cmd === "list") shards.forEach((s, i) => console.log(`shard ${i + 1}/${n}: ${Math.round(s.seconds)} s, ${s.blocks.length} blocks: ${s.blocks.join(" ")}`));
    else {
      const i = Number(rest[0]);
      if (!Number.isInteger(i) || i < 1 || i > n) throw new Error(`shard ${rest[0]} of ${n} does not exist (i runs from 1 to n)`);
      for (const b of shards[i - 1].blocks) console.log(b);
    }
    return 0;
  }
  if (cmd === "law") {
    const [dir, mfile, out, rerun] = a;
    const { ran, cases } = readRun(out);
    const dirBlocks = discoverBlocks(dir).map((b) => b.name);
    for (const v of judgeManifest({ dirBlocks, manifest: readTsv(mfile), ran, cases, manifestFile: path.basename(mfile), rerun }))
      console.log([v.name, v.why, v.note ?? ""].join("\x1f"));   // a unit separator: bash read collapses empty tab fields
    return 0;
  }
  if (cmd === "write") {
    const [mfile, wfile, out, dir] = a;
    const { ran, cases } = readRun(out);
    const r = rewrite({ manifest: readTsv(mfile), weights: readWeights(wfile), ran, cases, dirBlocks: dir ? discoverBlocks(dir).map((b) => b.name) : null });
    fs.writeFileSync(mfile, r.manifest); fs.writeFileSync(wfile, r.weights);
    console.log(`selftest: wrote ${r.rows} rows to ${path.basename(mfile)} (${r.blocks} blocks rewritten) and their weights`);
    return 0;
  }
  console.error("usage: node selftest.plan.mjs shard <dir> <weights> <i> <n> | list <dir> <weights> <n> | law <dir> <manifest> <out> [rerun] | write <manifest> <weights> <out>");
  return 2;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { process.exitCode = main(process.argv.slice(2)); } catch (e) { console.error(`selftest.plan: ${e.message}`); process.exitCode = 2; }
}
