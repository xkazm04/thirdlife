// The ladder cells a pack carries and where they run (challenge-2026-12-01 packs-B).
// A cell is tests/bot_ladder_<level>_<hand>.gd. House packs keep most cells out of their manifest (the packs gate step
// would play every one as a whole match), but the runner only runs a test the manifest names (engine/kernel/runner/
// pack_life.gd load_bot). So the cells are found on disk (union with the manifest), and when one that will run is not in
// the manifest the pack is copied to .tl/ladder/<pack>/run-<pid>/<pack> with a manifest naming it, removed after
// the run: the house pack is never touched.
import fs from "node:fs";
import path from "node:path";

/** The ladders' hands, weakest first: `idle` (presses nothing), then TLHand's profiles (engine/kernel/api/tl_hand.gd). The grid's columns. */
export const HANDS = ["idle", "newcomer", "regular", "sharp", "perfect"];
const PREFIX = "bot_ladder_";

export const readManifest = (packDir) => JSON.parse(fs.readFileSync(path.join(packDir, "pack.json"), "utf8"));

/** Every cell: the manifest's bot_ladder_* tests in manifest order, then the files on disk it does not name, in natural order.
 *  -> [{cell, test, level, hand, rung, listed}]. `rung`: a TLHand hand on a level that has two or more hands; any other
 *  cell (pronoboost_regular, ablnobash_regular: one hand at a made-up level) is an ablation cell. `only` filters by cell
 *  name after the classification, so a filtered run classifies a cell as the whole ladder does. */
export function findCells(packDir, only = null) {
  const listed = (readManifest(packDir).tests ?? []).map((t) => path.basename(t, ".gd")).filter((b) => b.startsWith(PREFIX));
  let onDisk = [];
  try { onDisk = fs.readdirSync(path.join(packDir, "tests")).filter((f) => f.startsWith(PREFIX) && f.endsWith(".gd")).map((f) => f.slice(0, -3)).sort((a, b) => a.localeCompare(b, "en", { numeric: true })); } catch { /* no tests dir */ }
  const names = [...new Set([...listed, ...onDisk])];
  const cells = names.map((b) => {
    const cell = b.slice(PREFIX.length), cut = cell.lastIndexOf("_");
    return { cell, test: `tests/${b}.gd`, level: cut > 0 ? cell.slice(0, cut) : cell, hand: cut > 0 ? cell.slice(cut + 1) : "?", listed: listed.includes(b) };
  });
  const handsAt = new Map();
  for (const c of cells) if (HANDS.includes(c.hand)) handsAt.set(c.level, (handsAt.get(c.level) ?? 0) + 1);
  return cells.map((c) => ({ ...c, rung: HANDS.includes(c.hand) && handsAt.get(c.level) >= 2 })).filter((c) => !only || only.includes(c.cell));
}

/** .tl/ladder/<pack>: the scratch home of one pack's ladder (the staged copy and last.json). */
export const ladderHome = (repo, packDir) => path.join(repo, ".tl", "ladder", path.basename(packDir));

/** The pack dir the cells run in: the pack itself when its manifest names every cell (and `force` is off), else a fresh
 *  copy at .tl/ladder/<pack>/run-<pid>/<pack> (same folder name, so it hashes as its source; one folder per process, so
 *  two ladders of one pack never share it) whose manifest's tests are the house tests then the missing cells. The copy
 *  skips `.godot`. -> {dir, staged, drop}: drop() removes the copy; call it in a finally. */
export function stagePack(repo, packDir, cells, force = false) {
  const missing = cells.filter((c) => !c.listed);
  if (!missing.length && !force) return { dir: packDir, staged: false, drop: () => {} };
  const home = ladderHome(repo, packDir), root = path.join(home, `run-${process.pid}`), dir = path.join(root, path.basename(packDir));
  const skip = path.resolve(home), drop = () => fs.rmSync(root, { recursive: true, force: true, maxRetries: 5, retryDelay: 50 });
  drop();
  fs.mkdirSync(root, { recursive: true });
  try {
    // the pack's own .tl (when the repo root is the pack, as in a test) is never copied into itself; nor is Godot's cache
    fs.cpSync(packDir, dir, { recursive: true, filter: (src) => { const r = path.resolve(src); return r !== skip && !r.startsWith(skip + path.sep) && path.basename(r) !== ".godot"; } });
    const man = readManifest(packDir);
    man.tests = [...(man.tests ?? []), ...missing.map((c) => c.test)];
    fs.writeFileSync(path.join(dir, "pack.json"), JSON.stringify(man, null, 2) + "\n");
  } catch (e) { drop(); throw e; }
  return { dir, staged: true, drop };
}
