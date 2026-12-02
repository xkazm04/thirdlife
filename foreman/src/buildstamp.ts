// WP-09-06 (plan 09, F6): every build says what it was built from, and a build older than its source cannot start a job.
// `npm run build` (and `pretest`) runs tsc, then scripts/write-build-stamp.mjs, which calls stampBuild() below and writes
// dist/BUILD.json: {schema: "tl.foreman.build/1", srcHash, builtAt, files}. srcHash is a sha1 over the sorted relative
// paths and bytes of src/**/*.ts without src/test/** (prompts/ and data/ are read live from the package, never built,
// so they cannot make a build stale; node_modules and dist are never hashed). buildStatus() compares a package's
// current source with its stamp. Commands that spend tokens or run the engine refuse a stale or unstamped build
// (exit 2, one line on stderr; TL_FOREMAN_STALE_OK=1 lets a developer through); the others warn and go on.
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import type { ProbeResult } from "./builder/types.js";
import { PKG_ROOT, toPosix } from "./paths.js";

export const BUILD_SCHEMA = "tl.foreman.build/1";
export interface BuildStamp { schema: string; srcHash: string; builtAt: string; files: Record<string, string> }
export type BuildState =
  | { status: "fresh"; stamp: BuildStamp }
  | { status: "stale"; stamp: BuildStamp; changed: number }
  | { status: "unstamped" }
  | { status: "no-source"; stamp?: BuildStamp };

/** The commands that spend tokens or run the engine: a stale build refuses them. */
export const GUARDED = ["new", "redesign", "plan", "run", "resume", "change", "phase", "rebase", "place", "world-edit", "critique"];

function sourceFiles(pkgRoot: string): string[] {
  const src = path.join(pkgRoot, "src");
  const out: string[] = [];
  const walk = (dir: string): void => {
    for (const d of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, d.name);
      const rel = toPosix(path.relative(pkgRoot, full));
      if (d.isDirectory()) { if (rel !== "src/test") walk(full); }
      else if (d.isFile() && d.name.endsWith(".ts")) out.push(rel);
    }
  };
  walk(src);
  return out.sort();
}

/** Per-file sha1 and the whole-source hash of a package's src/ (tests left out). */
export function hashSource(pkgRoot: string): { srcHash: string; files: Record<string, string> } {
  const all = crypto.createHash("sha1");
  const files: Record<string, string> = {};
  for (const rel of sourceFiles(pkgRoot)) {
    const bytes = fs.readFileSync(path.join(pkgRoot, rel));
    files[rel] = crypto.createHash("sha1").update(bytes).digest("hex");
    all.update(rel).update("\0").update(bytes).update("\0");
  }
  return { srcHash: all.digest("hex"), files };
}

/** Writes <pkgRoot>/dist/BUILD.json for the source as it is now. */
export function stampBuild(pkgRoot: string, now: Date = new Date()): BuildStamp {
  const h = hashSource(pkgRoot);
  const stamp: BuildStamp = { schema: BUILD_SCHEMA, srcHash: h.srcHash, builtAt: now.toISOString(), files: h.files };
  fs.mkdirSync(path.join(pkgRoot, "dist"), { recursive: true });
  fs.writeFileSync(path.join(pkgRoot, "dist", "BUILD.json"), JSON.stringify(stamp, null, 1) + "\n");
  return stamp;
}

function readStamp(pkgRoot: string): BuildStamp | undefined {
  try {
    const s = JSON.parse(fs.readFileSync(path.join(pkgRoot, "dist", "BUILD.json"), "utf8")) as BuildStamp;
    return s && s.schema === BUILD_SCHEMA && typeof s.srcHash === "string" && typeof s.builtAt === "string" && typeof s.files === "object" && s.files !== null ? s : undefined;
  } catch {
    return undefined;
  }
}

/** fresh, stale (with the count of source files added, removed or changed since the stamp), unstamped, or no-source. */
export function buildStatus(pkgRoot: string = PKG_ROOT): BuildState {
  const stamp = readStamp(pkgRoot);
  if (!fs.existsSync(path.join(pkgRoot, "src"))) return stamp ? { status: "no-source", stamp } : { status: "no-source" };
  if (!stamp) return { status: "unstamped" };
  const now = hashSource(pkgRoot);
  if (now.srcHash === stamp.srcHash) return { status: "fresh", stamp };
  const names = new Set([...Object.keys(now.files), ...Object.keys(stamp.files)]);
  const changed = [...names].filter((n) => now.files[n] !== stamp.files[n]).length;
  return { status: "stale", stamp, changed };
}

/** The one line a stale or unstamped build prints (undefined when the build may run). */
export function staleLine(st: BuildState): string | undefined {
  if (st.status === "stale") return `foreman: this build is older than its source (built ${st.stamp.builtAt}, ${st.changed} source file(s) changed since): run "npm run build" in foreman/`;
  if (st.status === "unstamped") return `foreman: this build is older than its source (built at an unknown time: no dist/BUILD.json), or was not made by "npm run build": run "npm run build" in foreman/`;
  return undefined;
}

/** main()'s door: a guarded command on a stale build exits 2 with the line; any other command warns and goes on. */
export function staleGate(cmd: string, env: NodeJS.ProcessEnv = process.env, pkgRoot: string = PKG_ROOT, err: (s: string) => void = (s) => process.stderr.write(s + "\n")): number | undefined {
  if (cmd === "help") return undefined;
  const line = staleLine(buildStatus(pkgRoot));
  if (line === undefined) return undefined;
  if (!GUARDED.includes(cmd) || env["TL_FOREMAN_STALE_OK"] === "1") { err(`${line} (warning only: "${cmd}"${GUARDED.includes(cmd) ? " with TL_FOREMAN_STALE_OK=1" : " neither spends tokens nor runs the engine"})`); return undefined; }
  err(line);
  return 2;
}

/** `foreman  build <12> <builtAt>` for runJob, and the probe's `build` line. */
export function buildLine(st: BuildState = buildStatus()): string {
  const s = "stamp" in st ? st.stamp : undefined;
  const tag = st.status === "fresh" || st.status === "no-source" ? (s ? "fresh" : "no stamp, no source") : "STALE";
  return s ? `${s.srcHash.slice(0, 12)} ${s.builtAt} (${tag})` : `unstamped (${tag})`;
}

/** Whether data/capabilities.json holds an entry observed for exactly this adapter version. */
function capabilityNote(p: ProbeResult, pkgRoot: string): string {
  if (p.version === undefined) return "";
  try {
    const doc = JSON.parse(fs.readFileSync(path.join(pkgRoot, "data", "capabilities.json"), "utf8")) as { adapters?: Record<string, { version?: string; observedOn?: string }[]> };
    const entries = doc.adapters?.[p.adapter];
    if (!entries?.length) return "";
    const hit = entries.find((e) => e.version === p.version);
    return hit ? `  (capability entry observed for this version on ${hit.observedOn ?? "?"})` : `  (no capability entry for this version: newest is ${entries.at(-1)?.version ?? "?"}, unverified)`;
  } catch {
    return "  (capability matrix unreadable)";
  }
}

/** `foreman probe` in words: the build first, then the adapter (moved out of cli.ts, which may not grow). */
export function printProbe(p: ProbeResult, out: (s: string) => void, pkgRoot: string = PKG_ROOT): void {
  out(`build       ${buildLine(buildStatus(pkgRoot))}`);
  out(`adapter     ${p.adapter}`);
  out(`available   ${p.ok ? "yes" : "no"}`);
  out(`installed   ${p.installed ? "yes" : "no"}${p.executable ? `  (${toPosix(p.executable)})` : ""}`);
  out(`version     ${p.version ?? "unknown"}${capabilityNote(p, pkgRoot)}`);
  out(`auth        ${p.auth}`);
  out(`billing     ${p.billing.mode}`);
  out(`evidence    ${p.billing.evidence}`);
  out(`probe cost  ${p.zeroCost ? "0 tokens" : "spends tokens"}`);
  for (const n of p.notes) out(`note        ${n}`);
}
