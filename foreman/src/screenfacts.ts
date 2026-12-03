// WP-09-13 (night of 2 Dec, plan 09 F4): the screen is read at every promotion. The first defect of both teardowns was
// a screen that does not name the keys. At each promotion, when the runner can film with the HUD on and the critic is
// on, the Foreman takes up to three HUD-on stills of the first test (frame 60, the opening screen, and the two frames it
// films a game at; on the data-only path the one promotion picture), and one model call (role screen_reader) reads
// them as text: facts, no scores. The design's keys the screen never names become ONE note for a person; nothing is
// refused and no round is sent ("a person's change is built as asked", 27 Nov). A model reading a picture can misread:
// this is a note, not a gate; the durable form is a runner metric of the HUD's visible strings (plan 09, section 6).
import fs from "node:fs";
import path from "node:path";
import type { Brief } from "./events.js";
import type { GateHost } from "./p10gate.js";
import { generate } from "./generate.js";
import { FOREMAN_NOTE, clip } from "./conduct.js";
import { hudArgs, hudOn } from "./quality.js";
import type { RunnerVerbs } from "./verbs.js";
import { PKG_ROOT, toPosix } from "./paths.js";

export const SCREEN_SCHEMA = "tl.foreman.screen/1";
export const SCREEN_NOTE = "screen:";
export interface ScreenFacts { keys_named: string[]; movement_named: boolean; win_condition_named: boolean; texts: string[]; clipped_text: string[] }
export const screenFactsSchema = {
  type: "object",
  additionalProperties: false,
  required: ["keys_named", "movement_named", "win_condition_named", "texts", "clipped_text"],
  properties: {
    keys_named: { type: "array", items: { type: "string" } },
    movement_named: { type: "boolean" },
    win_condition_named: { type: "boolean" },
    texts: { type: "array", items: { type: "string" } },
    clipped_text: { type: "array", items: { type: "string" } },
  },
};

/**
 * The keys a piece of text names, canonical: W A S D (also "WASD"), the arrow keys (UP DOWN LEFT RIGHT), mouse buttons
 * (LMB RMB MMB), SPACE, SHIFT, CTRL, TAB, ENTER, and single letters (an upper-case letter on its own, or the whole
 * text when it is one letter). One tokenizer for the design and for what the screen says.
 */
export function keyTokens(text: string): string[] {
  const out = new Set<string>();
  const t = ` ${text} `;
  if (/\bWASD\b/i.test(t) || /\bW\s*[/,]?\s*A\s*[/,]?\s*S\s*[/,]?\s*D\b/.test(t)) ["W", "A", "S", "D"].forEach((k) => out.add(k));
  if (/\barrows?\b|\barrow keys\b|[←→↑↓]/i.test(t)) ["UP", "DOWN", "LEFT", "RIGHT"].forEach((k) => out.add(k));
  for (const [re, k] of [[/\bLMB\b|\bleft (mouse|click|button)\b|\bmouse ?1\b/i, "LMB"], [/\bRMB\b|\bright (mouse|click|button)\b|\bmouse ?2\b/i, "RMB"], [/\bMMB\b|\bmiddle (mouse|click|button)\b/i, "MMB"], [/\bspace(bar)?\b/i, "SPACE"], [/\bshift\b/i, "SHIFT"], [/\bctrl\b|\bcontrol\b/i, "CTRL"], [/\btab\b/i, "TAB"], [/\benter\b|\breturn\b/i, "ENTER"]] as const) if (re.test(t)) out.add(k);
  if (/^\s*[a-z]\s*$/i.test(text)) out.add(text.trim().toUpperCase());
  for (const m of t.matchAll(/(?<![A-Za-z])([A-Z])(?![A-Za-z])/g)) out.add(m[1] as string);
  return [...out];
}

/** What the screen leaves out of the design: each verb whose key no still names, and movement when it is not said. */
export function screenFindings(brief: Brief | undefined, facts: ScreenFacts[]): string[] {
  const named = new Set(facts.flatMap((f) => f.keys_named.flatMap(keyTokens)));
  const out: string[] = [];
  for (const v of brief?.design?.verbs ?? []) {
    const keys = keyTokens(v.input);
    if (keys.length > 0 && !keys.some((k) => named.has(k))) out.push(`${v.id} (${v.input})`);
  }
  const verbKeys = new Set((brief?.design?.verbs ?? []).flatMap((v) => keyTokens(v.input)));
  const loose = keyTokens(brief?.controls ?? "").filter((k) => !verbKeys.has(k) && !named.has(k));
  if (loose.length > 0) out.push(`the controls' ${loose.join(" ")}`);
  if (facts.length > 0 && !facts.some((f) => f.movement_named)) out.push("how to move");
  return out;
}

export interface ScreenContext { bot: string | undefined; frames: number[]; verbs: RunnerVerbs | undefined; fast: boolean; owner: string }

/** The screen read of the nth promotion: stills, one reader call, a report and one note. Never refuses anything. */
export async function readScreen(h: GateHost, nth: number, shots: string[], c: ScreenContext): Promise<void> {
  if (h.o.critic === false) return;
  const round = h.s.packages[c.owner]?.round ?? 1;
  const note = (text: string): void => void h.append({ type: "note", package: c.owner, round, text: `${FOREMAN_NOTE}${SCREEN_NOTE} ${text}` });
  if (!hudOn(c.verbs)) return note("screen not read: this engine films without the HUD");
  const stills: string[] = [];
  if (c.fast) stills.push(...shots.slice(0, 1).map((s) => h.dir(...s.split("/"))));
  else {
    const packDir = h.dir("pack");
    let cam: string | undefined;
    try { cam = (JSON.parse(fs.readFileSync(path.join(packDir, "pack.json"), "utf8")) as { cameras?: string[] }).cameras?.[0]; } catch { /* no camera: no stills */ }
    for (const frame of cam === undefined ? [] : [60, ...c.frames].slice(0, 3)) {
      const file = h.dir("captures", `screen-promotion${nth}-${cam}-f${frame}.png`);
      fs.mkdirSync(path.dirname(file), { recursive: true });
      const vr = await h.o.verifier.run({ verb: "capture", args: [`--cam=${cam}`, `--frame=${frame}`, `--out=${toPosix(file)}`, `--res=${h.o.captureRes ?? "1280x720"}`, ...(c.bot !== undefined ? [`--test=${c.bot}`] : []), ...hudArgs(true)], packDir, reportFile: h.dir("reports", `screen-promotion${nth}-f${frame}-s${h.s.lastSeq + 1}.json`) });
      const ok = vr.ok && fs.existsSync(file);
      h.append({ type: "verify", round: 1, level: vr.level, verb: vr.verb, ok, report: h.rel(vr.reportFile) });
      if (ok) stills.push(file);
    }
  }
  if (stills.length === 0) return note("screen not read: no HUD-on still could be filmed");
  const model = h.o.criticModel ?? h.o.plannerModel ?? h.o.model;
  const res = await generate<ScreenFacts>(
    h.o.builder,
    "screen_reader",
    fs.readFileSync(path.join(PKG_ROOT, "prompts", "screen-facts.md"), "utf8"),
    { captures: stills.map((s, i) => `- image ${i + 1} of ${stills.length}, attached to this message: ${path.basename(s)}`).join("\n") },
    screenFactsSchema,
    () => [],
    { ...(model ? { model } : {}) },
    "generate",
    path.dirname(stills[0] as string),
    stills,
  );
  h.logGenerateCalls(res.calls, model);
  if (!res.ok) return note(`screen not read: the reader gave no usable answer (${clip(res.reason, 200)})`);
  const findings = screenFindings(h.s.brief, [res.value]);
  const report = h.dir("reports", `screen-promotion${nth}-s${h.s.lastSeq + 1}.json`);
  fs.writeFileSync(report, JSON.stringify({ schema: SCREEN_SCHEMA, promotion: nth, stills: stills.map((s) => h.rel(s)), facts: res.value, findings }, null, 1) + "\n");
  note(findings.length > 0
    ? `the screen does not name ${findings.join(", ")} (read from ${stills.length} HUD-on still(s) by a model, which can misread; ${h.rel(report)})`
    : `the screen names every key the design uses${res.value.win_condition_named ? " and how to win" : ""} (${stills.length} still(s); ${h.rel(report)})`);
}
