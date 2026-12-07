// `tl assets add`: register an in-place file. Pure over a repo root (tests use temp dirs). Never writes an invalid manifest.
// addAssets registers many files in one write and one check (the engine's sound files: ASSETS.md, amendment of 2026-12-07).
import fs from "node:fs";
import path from "node:path";
import { MANIFEST_REL, readJson, writeManifest, sha256File, pngSize, KINDS } from "./model.mjs";
import { checkAssets } from "./check.mjs";
import { checkOrigin } from "./hygiene.mjs";

/** The entry for one in-place file, or its errors. opts as addAsset. */
export function buildEntry({ root, file, opts }) {
  const errors = [];
  for (const k of ["id", "kind", "owner", "license", "tool"]) if (!opts[k]) errors.push(`--${k} is required`);
  if (!file) errors.push("a file path is required");
  if (errors.length) return { errors };
  if (!KINDS.includes(opts.kind) || opts.kind === "kit_part") return { errors: [`--kind must be one of ${KINDS.filter((k) => k !== "kit_part").join("|")} (kit_part entries come from tl assets scan)`] };
  const abs = path.resolve(root, file);
  const rel = path.relative(root, abs).split(path.sep).join("/");
  const pe = checkOrigin({ origin: rel, owner: opts.owner, kind: opts.kind });
  if (pe.length) return { errors: pe };
  if (!fs.existsSync(abs) || !fs.statSync(abs).isFile()) return { errors: [`${rel}: not a file`] };
  const png = pngSize(abs);
  const entry = {
    id: opts.id, kind: opts.kind, source: opts.model ? "generated" : "imported", origin: rel, hash: sha256File(abs), bytes: fs.statSync(abs).size,
    license: opts.license,
    provenance: { tool: opts.tool, ...(opts.model ? { model: opts.model } : {}), ...(opts.promptHash ? { prompt_hash: opts.promptHash } : {}), author: opts.author ?? opts.owner },
    owner: opts.owner,
  };
  if (opts.tris !== undefined) entry.tris = Number(opts.tris);
  if (opts.kind === "texture") entry.px = opts.px ? String(opts.px).split("x").map(Number) : png ?? undefined;
  if (opts.tier) entry.tier = opts.tier;
  return { errors: [], entry };
}

/** items: [{file, opts}]. All or nothing: any problem of a new entry leaves the manifest untouched. Returns {ok, errors[], warnings[], entries}. */
export function addAssets({ root, items }) {
  const errors = [];
  const warnings = [];
  const mpath = path.join(root, MANIFEST_REL);
  const manifest = fs.existsSync(mpath) ? readJson(mpath) : { schema: "tl.assets/1", assets: [] };
  const ids = new Set(manifest.assets.map((e) => e.id));
  const byHash = new Map(manifest.assets.map((e) => [e.hash, e]));
  const entries = [];
  for (const { file, opts } of items) {
    const r = buildEntry({ root, file, opts });
    if (r.errors.length) { errors.push(...r.errors.map((e) => (opts?.id ? `${opts.id}: ${e}` : e))); continue; }
    if (ids.has(r.entry.id)) { errors.push(`id '${r.entry.id}' is already registered`); continue; }
    ids.add(r.entry.id);
    const d = byHash.get(r.entry.hash);
    if (d) warnings.push(`${r.entry.id}: same bytes as '${d.id}' (${d.origin}): consider reusing it instead of registering a copy`);
    else byHash.set(r.entry.hash, r.entry);
    entries.push(r.entry);
  }
  if (errors.length) return { ok: false, errors, warnings, entries: [] };

  // validate the would-be manifest by writing it, checking, and rolling back when a new entry has problems
  const before = fs.existsSync(mpath) ? fs.readFileSync(mpath) : null;
  writeManifest(root, { ...manifest, assets: [...manifest.assets, ...entries] });
  const res = checkAssets({ root });
  const all = Object.entries(res.problems).flatMap(([s, list]) => list.map((p) => `${s}: ${p}`));
  const keys = entries.flatMap((e) => [e.id, e.origin]);
  const mine = all.filter((p) => keys.some((k) => p.includes(k)));
  for (const p of all) if (!mine.includes(p)) warnings.push(`pre-existing: ${p}`);
  if (mine.length) {
    if (before) fs.writeFileSync(mpath, before); else fs.rmSync(mpath);
    return { ok: false, errors: mine, warnings, entries: [] };
  }
  return { ok: true, errors: [], warnings, entries };
}

/** opts: {id, kind, owner, license, tool, model?, promptHash?, author?, tris?, px?, tier?}. Returns {ok, errors[], warnings[], entry?}. */
export function addAsset({ root, file, opts }) {
  const r = addAssets({ root, items: [{ file, opts }] });
  // a single add keeps its old wording: errors without the id prefix the bulk form adds
  const strip = (s) => (opts?.id && s.startsWith(`${opts.id}: `) ? s.slice(opts.id.length + 2) : s);
  const errors = r.errors.map(strip);
  const warnings = r.warnings.map(strip);
  return { ok: r.ok, errors, warnings, ...(r.ok ? { entry: r.entries[0] } : {}) };
}
