// WP-09-02 (plan 09): a package's workspace: its members, cutting and refreshing it, what leaves it and what merges
// (moved from foreman.ts).
import fs from "node:fs";
import path from "node:path";
import { copyDir, hashFile, listFiles, matchesAny, pruneEmptyDirs, snapshot } from "./scope.js";
import { stripBom } from "./paths.js";
import { CARRIED_FIELDS, MANIFEST_FILE, dependants, mergeCarried } from "./manifest.js";
import { critic } from "./designer.js";
import { type ForemanHost } from "./host.js";

/**
 * N3b (defect 1 of the real hockey job): the packages whose merged files a workspace HOLDS, besides the package's
 * own dependencies. A workspace is a copy of the whole pack/, so it also holds the files of packages that merely
 * merged earlier (a sibling; for a re-opened root: its dependants). Their registrations belong in the manifest the
 * workspace is verified with, or lint refuses their scripts ("uses 'TLAudio' but the manifest does not declare the
 * capability 'audio'"). The list is written when the workspace is cut or refreshed, so it is the same after a
 * resume. Without the file (a workspace from before this fix): every package of which a merged file is present.
 */
export function wsMembers(h: ForemanHost, id: string): string[] {
  const known = new Set(h.s.order);
  try {
    const list = JSON.parse(fs.readFileSync(h.membersFile(id), "utf8")) as unknown;
    if (Array.isArray(list)) return list.filter((x): x is string => typeof x === "string" && known.has(x) && x !== id);
  } catch {
    /* no list: derive it from the files */
  }
  const ws = h.wsDir(id);
  if (!fs.existsSync(ws)) return [...h.promotedIds()].filter((x) => x !== id);
  return h.s.order.filter((x) => x !== id && (h.pkg(x).mergedFiles ?? []).some((f) => fs.existsSync(path.join(ws, f))));
}

export function writeMembers(h: ForemanHost, id: string): void {
  fs.mkdirSync(h.dir("ws"), { recursive: true });
  fs.writeFileSync(h.membersFile(id), JSON.stringify([...h.promotedIds()].filter((x) => x !== id)) + "\n");
}

export function ensureWs(h: ForemanHost, id: string, fresh: boolean): void {
  const ws = h.wsDir(id);
  const base = h.baselineFile(id);
  if (!fresh && fs.existsSync(ws) && fs.existsSync(base)) {
    refreshWs(h, id);
    return;
  }
  fs.rmSync(ws, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 }); // WP-09-07: a file a just-ended Godot holds
  copyDir(h.dir("pack"), ws);
  // pack.json is composed by the Foreman (JOB.md): the builder finds it in place and never owns it.
  fs.mkdirSync(ws, { recursive: true });
  const carried = h.packCarried();
  writeMembers(h, id);
  fs.writeFileSync(h.carriedBaseFile(id), JSON.stringify(carried, null, 1) + "\n");
  fs.writeFileSync(path.join(ws, MANIFEST_FILE), h.wsManifestText(id, carried));
  fs.writeFileSync(base, JSON.stringify(snapshot(ws), null, 1));
}

/**
 * Before a new builder round in a workspace that already exists: every file OUTSIDE the package's scope is brought
 * up to what pack/ holds now (a dependency may have been changed and merged again since the workspace was cut:
 * a change request, the critic naming the root). The package's own files are not touched.
 */
export function refreshWs(h: ForemanHost, id: string): void {
  const ws = h.wsDir(id);
  const spec = h.spec(id);
  const packDir = h.dir("pack");
  const baseline = JSON.parse(fs.readFileSync(h.baselineFile(id), "utf8")) as Record<string, string>;
  const inPack = new Set(listFiles(packDir));
  let changed = false;
  for (const f of inPack) {
    if (f === MANIFEST_FILE || matchesAny(spec.scope, f)) continue;
    const h = hashFile(path.join(packDir, f));
    const mine = path.join(ws, f);
    if (!fs.existsSync(mine) || hashFile(mine) !== h) {
      fs.mkdirSync(path.dirname(mine), { recursive: true });
      fs.copyFileSync(path.join(packDir, f), mine);
      changed = true;
    }
    if (baseline[f] !== h) {
      baseline[f] = h;
      changed = true;
    }
  }
  for (const f of listFiles(ws)) {
    if (f === MANIFEST_FILE || matchesAny(spec.scope, f) || inPack.has(f)) continue;
    fs.rmSync(path.join(ws, f), { force: true });
    delete baseline[f];
    changed = true;
  }
  // The workspace now holds what pack/ holds: the manifest names the same packages (N3b).
  writeMembers(h, id);
  // The optional manifest fields: what the builder changed so far stays, the rest follows pack/.
  const theirs = h.packCarried();
  const merged = mergeCarried(h.carriedBase(id), h.wsCarried(id), theirs);
  const wanted = h.wsManifestText(id, merged);
  if (h.readText(path.join(ws, MANIFEST_FILE)) !== wanted) fs.writeFileSync(path.join(ws, MANIFEST_FILE), wanted);
  if (JSON.stringify(h.carriedBase(id)) !== JSON.stringify(theirs)) fs.writeFileSync(h.carriedBaseFile(id), JSON.stringify(theirs, null, 1) + "\n");
  if (changed) {
    pruneEmptyDirs(ws);
    fs.mkdirSync(ws, { recursive: true });
    baseline[MANIFEST_FILE] = hashFile(path.join(ws, MANIFEST_FILE));
    fs.writeFileSync(h.baselineFile(id), JSON.stringify(baseline, null, 1));
  }
}

/**
 * Splits what the builder changed into in-scope and out-of-scope. Out-of-scope files are removed from the
 * workspace (or put back to what pack/ has) before anything is verified, and returned so they can be recorded.
 */
export function dropOutOfScope(h: ForemanHost, id: string): string[] {
  const ws = h.wsDir(id);
  const spec = h.spec(id);
  const baseline = JSON.parse(fs.readFileSync(h.baselineFile(id), "utf8")) as Record<string, string>;
  const packDir = h.dir("pack");
  const dropped: string[] = [];
  const present = new Set(listFiles(ws));
  // The manifest first: whatever the builder did to it, the composed text is put back before anything is verified.
  // The five optional fields (footprint, params, on_leave, subject, moments) are the builder's: they are carried
  // through as written. Any other difference from the composed manifest is undone and recorded.
  const wanted = h.wsManifestText(id);
  const manifestAbs = path.join(ws, MANIFEST_FILE);
  const had = fs.existsSync(manifestAbs) ? fs.readFileSync(manifestAbs, "utf8") : undefined;
  if (had !== wanted) {
    fs.writeFileSync(manifestAbs, wanted);
    let onlyCarried = false;
    let refused: string[] = [];
    try {
      const doc = JSON.parse(stripBom(had ?? "")) as Record<string, unknown>;
      const rest = Object.fromEntries(Object.entries(doc).filter(([k]) => !(CARRIED_FIELDS as readonly string[]).includes(k)));
      const composed = JSON.parse(h.wsManifestText(id, {})) as Record<string, unknown>;
      onlyCarried = JSON.stringify(rest) === JSON.stringify(composed);
      refused = CARRIED_FIELDS.filter((k) => doc[k] !== undefined && !h.accepted().has(k));
    } catch {
      /* not JSON: it was edited beyond the fields a builder owns */
    }
    // A field PACK.md describes but this engine's manifest check does not know yet would make lint refuse the pack.
    if (onlyCarried && refused.length > 0) dropped.push(`${MANIFEST_FILE} (the builder wrote ${refused.join(", ")}; this engine's manifest check does not accept ${refused.length === 1 ? "that field" : "those fields"} yet, so ${refused.length === 1 ? "it was" : "they were"} removed)`);
    else if (!onlyCarried) dropped.push(`${MANIFEST_FILE} (${had === undefined ? "deleted" : "edited"} by the builder; the Foreman's composed manifest was put back)`);
  }
  for (const f of present) {
    if (f === MANIFEST_FILE) continue;
    if (matchesAny(spec.scope, f)) continue;
    if (baseline[f] === hashFile(path.join(ws, f))) continue;
    const inPack = path.join(packDir, f);
    if (fs.existsSync(inPack)) {
      if (hashFile(inPack) === hashFile(path.join(ws, f))) continue;
      fs.copyFileSync(inPack, path.join(ws, f));
    } else fs.rmSync(path.join(ws, f), { force: true });
    dropped.push(f);
  }
  for (const f of Object.keys(baseline)) {
    // A file of another package deleted by this builder: put it back.
    if (f === MANIFEST_FILE || present.has(f) || matchesAny(spec.scope, f)) continue;
    const inPack = path.join(packDir, f);
    if (fs.existsSync(inPack)) {
      fs.mkdirSync(path.dirname(path.join(ws, f)), { recursive: true });
      fs.copyFileSync(inPack, path.join(ws, f));
      dropped.push(`${f} (deletion undone)`);
    }
  }
  pruneEmptyDirs(ws);
  return dropped.sort();
}

/**
 * What this package contributes: in-scope files of the workspace that are new or changed since the workspace was
 * cut from pack/. Measured against the baseline, not against pack/, so a merge redone after a kill lists the
 * same files again instead of an empty set.
 */
export function mergeSet(h: ForemanHost, id: string): string[] {
  const ws = h.wsDir(id);
  const spec = h.spec(id);
  const baseline = JSON.parse(fs.readFileSync(h.baselineFile(id), "utf8")) as Record<string, string>;
  const all = listFiles(ws).filter((f) => f !== MANIFEST_FILE && matchesAny(spec.scope, f) && baseline[f] !== hashFile(path.join(ws, f)));
  // E3f (E5b): the base never merges a file a later package owns, and a re-opened package lists only what differs from pack/
  // (job 1's diff listed match.json and the drill test, byte-identical, so a data-only change took the full path).
  const theirs = spec.kind === "base" ? h.s.plan.filter((p) => p.id !== id).flatMap((p) => p.scope) : [];
  const mine = all.filter((f) => !(theirs.length > 0 && matchesAny(theirs, f) && fs.existsSync(h.dir("pack", f))));
  const had = new Set(h.pkg(id).mergedFiles ?? []);
  const changed = mine.filter((f) => !(had.has(f) && fs.existsSync(h.dir("pack", f)) && hashFile(h.dir("pack", f)) === hashFile(path.join(ws, f))));
  return changed.length > 0 || had.size > 0 ? changed : mine; // D27 item 20 (JB: "merge crew 7 files", none changed): a re-merge lists only what differs, even none; a first merge redone after a kill, the same list
}

/** In-scope files the package deleted: they were in the workspace when it was cut and are gone now. */
export function removedSet(h: ForemanHost, id: string): string[] {
  const ws = h.wsDir(id);
  const spec = h.spec(id);
  const baseline = JSON.parse(fs.readFileSync(h.baselineFile(id), "utf8")) as Record<string, string>;
  return Object.keys(baseline)
    .filter((f) => f !== MANIFEST_FILE && matchesAny(spec.scope, f) && !fs.existsSync(path.join(ws, f)))
    .sort();
}
