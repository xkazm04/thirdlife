// WP-09-02 (plan 09): the measured check of a game on a core, moved from coreroute.ts unchanged (coreroute.ts re-exports it).
import { execFile } from "node:child_process";
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { stripBom, toPosix } from "./paths.js";
import { validateCartridgeText } from "./cartridge.js";
import { grossDefects, toyLines, type PairedFacts, type RinkCheckFacts } from "./rinkjudge.js";

// ---------- the measured check (lane E2's lab: `rink.sh check-cartridge`, a tl.rink.check/1 line last) ----------

export interface CoreCheckRun {
  /** 0 measured, 1 refused or a match did not end, 2 could not run (check_cartridge.mjs's exit codes). */
  code: number;
  /** The figures a person will meet, read through thirdjam's regular playtester at pro (`pro_*`) and its wins at each level. */
  figures: Record<string, number>;
  /** One line: what it said (its warnings, its problems, or why it could not run). */
  summary: string;
  /** E3d: the gross defects (rinkjudge.ts) that make a measured cartridge fail (code 1): goals, no end, won idle or skating. */
  defects?: string[];
  /** H1c: the toys a person should hear about (rinkjudge.ts toyLines): words, never a failure. */
  toys?: string[];
  /** cores-B: the check against the cartridge before a change (--against), paired by seed: rinkjudge.ts pairedWords says it. */ paired?: PairedFacts;
}

interface RinkCheckLine extends RinkCheckFacts {
  tool?: string;
  ok?: boolean;
  ran?: boolean;
  why?: string;
  refused?: string[];
  warnings?: string[];
  problems?: string[];
}

/** The last `{"tool":"tl.rink.check/1", ...}` line of a check's output, or undefined. */
export function rinkCheckLine(stdout: string): RinkCheckLine | undefined {
  for (const l of stdout.split(/\r?\n/).map((x) => x.trim()).filter((x) => x.startsWith("{")).reverse()) {
    try {
      const j = JSON.parse(l) as RinkCheckLine;
      if (j.tool === "tl.rink.check/1") return j;
    } catch {
      /* not the line */
    }
  }
  return undefined;
}

/** The figures of a tl.rink.check/1 line: the pro playtester's match figures, and the wins of each level. */
export function figuresOf(line: RinkCheckLine | undefined): Record<string, number> {
  const out: Record<string, number> = {};
  for (const [lv, l] of Object.entries(line?.levels ?? {})) {
    const p = l.playtester;
    if (p === undefined) continue;
    if (typeof p["wins"] === "number" && typeof p["matches"] === "number") out[`${lv}_wins_of_${p["matches"]}`] = p["wins"];
    if (lv !== "pro") continue;
    if (typeof p["goals_for"] === "number" && typeof p["goals_against"] === "number") out["pro_goals_a_match"] = Math.round((p["goals_for"] + p["goals_against"]) * 10) / 10;
    for (const k of ["minutes", "play_minutes", "carry_s", "loose_share", "shots", "passes_completed", "speed_mean", "changes_min", "human_touches_min", "knockdowns"]) if (typeof p[k] === "number") out[`pro_${k}`] = p[k] as number;
  }
  return out;
}

/** What a check's line and exit code mean, as a run. */
export function rinkCheckRun(code: number, stdout: string, asked?: string): CoreCheckRun {
  const line = rinkCheckLine(stdout);
  if (line === undefined) return { code: 2, figures: {}, summary: `could not run: no tl.rink.check/1 line in its output (exit ${code}): ${stdout.trim().split(/\r?\n/).slice(-2).join(" | ").slice(0, 300)}` };
  const c = code === 0 && line.ok === true ? 0 : line.ran === false && line.refused === undefined ? 2 : code === 0 ? 1 : code === 1 ? 1 : 2;
  const said = c === 2 ? `could not run: ${line.why ?? `exit ${code}`}` : line.refused !== undefined ? `refused by thirdjam's validator: ${line.refused.slice(0, 4).join("; ")}` : (line.problems ?? []).length > 0 ? `did not complete: ${(line.problems ?? []).join("; ")}` : (line.warnings ?? []).length > 0 ? `measured, warnings: ${(line.warnings ?? []).join("; ")}` : "measured, no warning";
  const figures = figuresOf(line);
  for (const [k, cell] of Object.entries(line.defects ?? {})) if (cell !== undefined) figures[`${k}_wins_of_${cell.matches}`] = cell.wins;
  // E3d: a measured cartridge with a gross defect fails (code 1), with the defects first; the rest stays words.
  const judged = c === 0 ? grossDefects(line, asked) : { defects: [], notes: [] };
  const toys = toyLines(line.toys), more = { ...(toys.length > 0 ? { toys } : {}), ...(c !== 2 && line.against?.levels !== undefined ? { paired: line.against } : {}) }; // cores-B: paired
  if (judged.defects.length > 0) return { code: 1, figures, defects: judged.defects, ...more, summary: `GROSS DEFECTS: ${judged.defects.join("; ")}${judged.notes.length > 0 ? `; ${judged.notes.join("; ")}` : ""}`.slice(0, 1200) };
  return { code: c, figures, ...more, summary: [said, ...judged.notes].join("; ").slice(0, 900) };
}

/** Lane E2's check, run: `bash <engine>/tools/rink.sh check-cartridge <file> [--rules <sidecar>] [--against <before>] --json-only` (10 minutes at most). */
export function runRinkCheck(engineDir: string, file: string, asked?: string, { against, timeoutMs = 10 * 60_000 }: { against?: string; timeoutMs?: number } = {}): Promise<CoreCheckRun> {
  const script = path.join(engineDir, "tools", "rink.sh");
  if (!fs.existsSync(script)) return Promise.resolve({ code: 2, figures: {}, summary: `could not run: ${toPosix(script)} is not there` });
  const rules = file.replace(/\.cartridge\.json$/, ".rules.json");
  const args = [toPosix(script), "check-cartridge", toPosix(file), ...(rules !== file && fs.existsSync(rules) ? ["--rules", toPosix(rules)] : []), "--defects", "--toys", ...(against !== undefined ? ["--against", toPosix(against)] : []), "--json-only"]; // H1c: --toys; cores-B: --against, paired
  return new Promise((resolve) => {
    execFile("bash", args, { timeout: timeoutMs, windowsHide: true, maxBuffer: 8 * 1024 * 1024 }, (err, stdout) => {
      const code = err === null ? 0 : typeof (err as { code?: unknown }).code === "number" ? ((err as { code: number }).code) : 2;
      resolve(rinkCheckRun(code, stdout, asked));
    });
  });
}

/**
 * The fake runner's stand-in for the measured check (tests and the fake end-to-end proof): thirdjam's validator, then a
 * tl.rink.check/1 line made from the cartridge (the rink, the teams, the skaters' speed), judged as the real line is. The
 * marker FAKE_CORE_CHECK_FAIL in it makes a match that does not end.
 */
export async function fakeRinkCheck(file: string, asked?: string): Promise<CoreCheckRun> {
  if (!fs.existsSync(file)) return { code: 2, figures: {}, summary: `could not run: ${toPosix(file)} is not there` };
  const text = stripBom(fs.readFileSync(file, "utf8"));
  // E3d: a recorded real line for this very cartridge (TL_FAKE_RINK_LINES=<dir>, <sha1 of the cartridge's JSON>.json): the
  // fake proof replays lane E5's real measurements of its real job (the 33-goal pond) instead of making figures up.
  const recorded = process.env["TL_FAKE_RINK_LINES"];
  if (recorded !== undefined) {
    let key = "";
    try {
      key = crypto.createHash("sha1").update(JSON.stringify(JSON.parse(text))).digest("hex");
    } catch {
      /* not JSON: the validator says so below */
    }
    const f = path.join(recorded, `${key}.json`);
    if (key !== "" && fs.existsSync(f)) return rinkCheckRun(0, fs.readFileSync(f, "utf8"), asked);
  }
  const v = await validateCartridgeText(text);
  if (!v.ok) return rinkCheckRun(1, JSON.stringify({ tool: "tl.rink.check/1", ok: false, ran: false, refused: v.errors }));
  const g = ((JSON.parse(text) as { game?: Record<string, unknown> }).game ?? {}) as { rink?: { length_m?: number }; skater?: { speed?: number } };
  const speed = g.skater?.speed ?? 11;
  const playtester = { wins: 6, matches: 10, goals_for: 2.2, goals_against: 1.6, minutes: Math.round(((g.rink?.length_m ?? 90) / 90) * 40) / 10, carry_s: 2.1, loose_share: 0.35, shots: 14, passes_completed: 22, speed_mean: Math.round(speed * 0.62 * 100) / 100, changes_min: 9.5, human_touches_min: 5.1, knockdowns: 6 };
  const fail = text.includes("FAKE_CORE_CHECK_FAIL");
  const line = { tool: "tl.rink.check/1", ok: !fail, ran: true, levels: { rookie: { playtester: { ...playtester, wins: 9 } }, pro: { playtester }, all_star: { playtester: { ...playtester, wins: 2 } } }, defects: { idle: { matches: 16, wins: 0, not_over: 0 }, skate_only: { matches: 16, wins: 1, not_over: 0, clone_checked: 1000, clone_mismatch: 0 } }, warnings: speed > 13 ? ["the skaters' mean speed (m/s) at pro is above anything thirdjam ships (6.2..10.3)"] : [], problems: fail ? ["pro seed 3: the match did not end (fake: FAKE_CORE_CHECK_FAIL)"] : [] };
  return rinkCheckRun(fail ? 1 : 0, `fake lab\n${JSON.stringify(line)}`, asked);
}
