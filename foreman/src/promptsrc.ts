// WP-09-04 (night of 2 Dec, plan 09 F9): one table of every document section a prompt pastes, so a prompt cannot
// silently lose a section. The handbook (docs/GAME-QUALITY.md) and the method (docs/design/METHOD.md) are pasted by
// section number ("7:Builder" is the Builder rules of section 7); a template's research file and its house game's
// README by heading prefix ("## 2." or "### 6.3"). The call sites read these lists; `promptSources()` resolves every
// row against the live documents (`foreman prompts --sources`, prompt_sources.test.ts). Which sections a prompt pastes
// is unchanged: the lists moved here from designer.ts, room.ts and roomtext.ts.
import fs from "node:fs";
import path from "node:path";
import { REPO_ROOT, stripBom } from "./paths.js";
import { METHOD_DOC, QUALITY_DOC, missingSections } from "./roomtext.js";
import { TEMPLATES } from "./templates.js";

/** Per prompt role, the handbook and method sections it pastes. */
export const PROMPT_SECTIONS = {
  /** designer.ts designerVars (the design step). */
  designer: { quality: ["2", "6", "10"], method: ["1", "7", "8", "11", "14:Designer"] },
  /** designer.ts plannerVars, when the brief has a design. */
  planner: { quality: ["2", "6", "7:Planner", "12"], method: ["14:Planner"] },
  /** designer.ts, the critic prompt. */
  critic: { quality: [] as string[], method: ["14:Critic"] },
  /** room.ts, the concept step. */
  concept: { quality: ["3", "4", "6", "8"], method: ["1", "4", "9", "14:Concept"] },
  /** room.ts, the design review. */
  reviewer: { quality: ["6", "3", "10"], method: ["3", "14:Reviewer"] },
  /** roomtext.ts feelText, a builder's Feel section (a game on a core pastes the method part only). */
  builder: { quality: ["2", "6", "7:Builder"], method: ["14:Builder"] },
  /** roomtext.ts checklistRows (the critic's checklist) and slopIds (the slop list). */
  checklist: { quality: ["10"], method: [] as string[] },
  slop: { quality: ["6"], method: [] as string[] },
} as const;
export type PromptRole = keyof typeof PROMPT_SECTIONS;

export interface SourceRow { role: string; file: string; heading: string; chars: number; found: boolean }

/** The characters a section pastes (0 when it was not found). */
function sectionChars(file: string, heading: string, numbered: boolean): number {
  if (!fs.existsSync(file)) return 0;
  const lines = stripBom(fs.readFileSync(file, "utf8")).split(/\r?\n/);
  const [num, role] = heading.split(":");
  const at = lines.findIndex((l) => (numbered ? l.startsWith(`## ${num}. `) : l.startsWith(heading)));
  if (at < 0) return 0;
  const stop = !numbered && heading.startsWith("### ") ? /^#{2,3} / : /^## /;
  let end = lines.findIndex((l, i) => i > at && stop.test(l));
  if (end < 0) end = lines.length;
  let body = lines.slice(at, end);
  if (numbered && role !== undefined) {
    const from = body.findIndex((l) => l.trim() === `${role}:`);
    if (from < 0) return 0;
    const to = body.findIndex((l, i) => i > from && /^[A-Z][a-z]+:$/.test(l.trim()));
    body = body.slice(from + 1, to < 0 ? body.length : to);
  }
  return body.join("\n").trim().length;
}

/** Every row of every prompt's sources, resolved against the documents under `root` (the repository by default). */
export function promptSources(root = REPO_ROOT): SourceRow[] {
  const rows: SourceRow[] = [];
  const rel = (abs: string): string => path.relative(REPO_ROOT, abs).split(path.sep).join("/");
  const quality = root === REPO_ROOT ? QUALITY_DOC : path.join(root, "docs", "GAME-QUALITY.md");
  const method = root === REPO_ROOT ? METHOD_DOC : path.join(root, "docs", "design", "METHOD.md");
  for (const [role, s] of Object.entries(PROMPT_SECTIONS)) {
    for (const [file, list] of [[quality, s.quality], [method, s.method]] as const) {
      const missing = new Set(missingSections([...list], file));
      for (const h of list) rows.push({ role, file: rel(file), heading: h, chars: missing.has(h) ? 0 : sectionChars(file, h, true), found: !missing.has(h) });
    }
  }
  for (const t of TEMPLATES) {
    const file = path.join(root, ...t.file.split("/"));
    for (const [part, list] of [["design", t.design], ["builder", t.builder]] as const) {
      const missing = new Set(missingSections(list, file));
      for (const h of list) rows.push({ role: `template ${t.id} (${part})`, file: t.file, heading: h, chars: missing.has(h) ? 0 : sectionChars(file, h, false), found: !missing.has(h) });
    }
    if (t.house !== undefined) {
      const readme = path.join(root, "engine", "packs", t.house.pack, "README.md");
      const missing = new Set(missingSections(t.house.readme, readme));
      for (const h of t.house.readme) rows.push({ role: `house ${t.house.pack} (design)`, file: `engine/packs/${t.house.pack}/README.md`, heading: h, chars: missing.has(h) ? 0 : sectionChars(readme, h, false), found: !missing.has(h) });
    }
  }
  return rows;
}

/** `foreman prompts --sources`: the table, and 1 when a row is missing (no model call). */
export function printSources(out: (s: string) => void, root = REPO_ROOT): number {
  const rows = promptSources(root);
  const w = Math.max(...rows.map((r) => r.role.length), 4);
  const f = Math.max(...rows.map((r) => r.file.length), 4);
  out(`${"role".padEnd(w)}  ${"file".padEnd(f)}  ${"chars".padStart(6)}  heading`);
  for (const r of rows) out(`${r.role.padEnd(w)}  ${r.file.padEnd(f)}  ${(r.found ? String(r.chars) : "MISSING").padStart(6)}  ${r.heading}`);
  const missing = rows.filter((r) => !r.found);
  out(missing.length === 0 ? `${rows.length} section(s), every one found` : `${missing.length} of ${rows.length} section(s) not found: ${missing.map((r) => `${r.file} ${r.heading}`).join("; ")}`);
  return missing.length === 0 ? 0 : 1;
}
