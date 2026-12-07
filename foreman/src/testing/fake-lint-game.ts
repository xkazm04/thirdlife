// The fake runner's `lint.game` (foreman/src/testing/FAKE-RUNNER.md): as engine/kernel/runner/lint.gd, a game (id
// `game.*`) calls TLHud.set_controls(rows) and ctx.offer_levels(rows, current) in a script outside tests/
// (contracts/PACK.md, amendment of 2026-12-07). The grandfather list is the real lint's own, read from
// engine/kernel/runner/lint_tables.gd (never a copy here). The marker FAKE_SAYS stands for both calls.
import fs from "node:fs";
import path from "node:path";
import { REPO_ROOT } from "../paths.js";

export const LINT_TABLES = path.join(REPO_ROOT, "engine", "kernel", "runner", "lint_tables.gd");

let cache: Set<string> | undefined;
/** The ids of `const GAME_GRANDFATHER: Array = [...]` in lint_tables.gd. Throws when the list is not there (never an empty pass). */
export function grandfather(file = LINT_TABLES): Set<string> {
  if (file === LINT_TABLES && cache) return cache;
  const src = fs.readFileSync(file, "utf8");
  const m = /const GAME_GRANDFATHER: Array = \[([\s\S]*?)\]/.exec(src);
  if (!m) throw new Error(`${file}: no GAME_GRANDFATHER list (the fake's lint.game reads the real lint's list)`);
  const ids = new Set([...(m[1] ?? "").matchAll(/"(game\.[a-z0-9_.]+)"/g)].map((x) => x[1] as string));
  if (ids.size === 0) throw new Error(`${file}: GAME_GRANDFATHER holds no id`);
  if (file === LINT_TABLES) cache = ids;
  return ids;
}

/** Comments and string contents blanked, as lint.gd's strip() (enough for the two patterns below). */
function strip(src: string): string {
  return src.replace(/"""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'/g, (s) => s.replace(/[^\n]/g, " ")).replace(/#[^\n]*/g, "");
}

/** TLHud.set_controls(rows[, {}]), not TLVehicle.set_controls(steer, throttle, ...): one argument, or a second that is a dictionary. */
export function hudControlsCall(code: string): boolean {
  for (const m of code.matchAll(/(?<![\w])set_controls\s*\(/g)) {
    let depth = 0, commas = 0, second = "";
    for (let i = (m.index ?? 0) + m[0].length; i < code.length; i++) {
      const c = code[i] as string;
      if ("([{".includes(c)) depth++;
      else if (")]}".includes(c)) { if (depth === 0) break; depth--; }
      else if (c === "," && depth === 0 && ++commas === 1) second = code.slice(i + 1, i + 65).trim().charAt(0);
    }
    if (commas === 0 || (commas === 1 && (second === "{" || second === ")"))) return true;
  }
  return false;
}

export interface GameSays { errors: { kind: string; file: string; message: string }[]; check: { id: string; ok: boolean; detail: string } }

/** `lint.game` for one pack, or undefined when the id is not a game's. `scripts`: path -> text of every .gd file. */
export function lintGame(id: unknown, scripts: Map<string, string>): GameSays | undefined {
  if (typeof id !== "string" || !id.startsWith("game.")) return undefined;
  let keys = false, levels = false;
  for (const [f, text] of scripts) {
    if (f.startsWith("tests/") || !f.endsWith(".gd")) continue;
    const code = strip(text);
    if (text.includes("FAKE_SAYS")) keys = levels = true;
    keys ||= hudControlsCall(code);
    levels ||= /\.\s*offer_levels\s*\(/.test(code);
  }
  const missing = [...(keys ? [] : ["TLHud.set_controls(rows)"]), ...(levels ? [] : ["ctx.offer_levels(rows, current)"])];
  if (missing.length === 0) return { errors: [], check: { id: "lint.game", ok: true, detail: "a game: calls TLHud.set_controls and ctx.offer_levels" } };
  if (grandfather().has(id)) return { errors: [], check: { id: "lint.game", ok: true, detail: `grandfathered (a game before 2026-12-07), reported, not failed: no script calls ${missing.join(" or ")}` } };
  const errors = missing.map((call) => ({ kind: "layout", file: "scripts/", message: `a game (id game.*) must call ${call} by frame 1 so a person sees its keys and its levels; no script outside tests/ calls it (PACK.md amendment of 2026-12-07; one level is one row)` }));
  return { errors, check: { id: "lint.game", ok: false, detail: `${errors.length} problem(s); first: scripts/ ${errors[0]?.message ?? ""}` } };
}
