// E3 of 24-25 Nov: the quality gates of a game on a core (coreroute.ts). The hand-built gates (the tofu rows, the
// blockout, the house hockey's bot figures) assume a hand-written simulation; on a core the simulation is the core's,
// so the floor is:
//   1. before any runner verb, every cartridge or rules file a round changed is validated as the core validates it
//      (thirdjam's validator and the core's rules reader, foreman/src/cartridge.ts): a problem sends the round back with lane
//      E2's pointer-prefixed sentences, as a failed check would;
//   2. at every look, the measured check of lane E2 (`bash engine/tools/rink.sh check-cartridge <file>`) plays the
//      game's cartridge headless beside the same check on the house game's (engine/packs/hokej), and a failed check
//      makes the look NOT ok and names the package that owns the cartridge. A check that could not run is said, never
//      counted as a pass, and sends nothing to a builder (the tool is missing, not the game).
// Then the base's own bots (first match, the match hand) run as the cartridge package's acceptance, and a person plays
// the first phase. Over the Foreman's gate host, as p10gate.ts and quality.ts are.
import fs from "node:fs";
import path from "node:path";
import type { Milestone } from "./events.js";
import type { GateHost } from "./p10gate.js";
import type { GateFailure } from "./machine.js";
import { CARTRIDGE_INVALID, coreDataFiles, fakeRinkCheck, gameCartridges, runRinkCheck, sectionOf, validateCartridgeFile, type CoreCheckRun, type CoreRoute } from "./coreroute.js";
import { applyChanges, type ChangeResult } from "./cartridge.js"; // lane E2: a change set applied and validated
import { absentInChange, askedFigureMiss, pairedWords, teamsSeen, unseenChange } from "./rinkjudge.js"; // E3d: a change the game cannot mean is asked back
import { generate } from "./designer.js";
import { playedCartridges } from "./played.js"; // H1c: the measured check judges the cartridge the game plays
import { addedEntries, asksRemoval, compactChange, entriesText, isYes, removalQuestion, removedEntries, removedNote, type Removal } from "./removal.js"; // H1: a removal is named and asked
import type { RunResult } from "./builder/types.js";
import { coreRouteOf } from "./templates.js";
import { isFakeRunner } from "./verbs.js";
import { FOREMAN_NOTE, clip } from "./conduct.js";
import { personWords } from "./personwords.js"; // D27 T3 item 38
import { catalogFor } from "./keyfind.js"; // D27 T3 item 39
import { drawnElsewhere, playWhy } from "./playsplit.js"; // D27 T3 item 37
import type { TofuResult, TofuRow } from "./tofu.js";
import { PKG_ROOT, stripBom, toPosix } from "./paths.js";

/** The job's core route (undefined for a hand-built game). */
export const jobCore = (h: Pick<GateHost, "s">): CoreRoute | undefined => coreRouteOf(h.s.brief?.concept?.template);

const reportPath = (h: GateHost, stem: string): string => h.dir("reports", `${stem}-s${h.s.lastSeq + 1}.json`);

/**
 * Before the acceptance of a round: the cartridge and rules files the round changed (`files`, workspace-relative), each
 * validated. Undefined when the job is not on a core, nothing changed, or every file is valid. A failure is written as
 * a report and a Foreman note (the next round's feedback reads it) and returned as a failed check of level V0.
 */
export async function coreDataGate(h: GateHost, id: string, round: number, ws: string, files: string[]): Promise<GateFailure | undefined> {
  if (jobCore(h) === undefined) return undefined;
  const changed = coreDataFiles(files);
  if (changed.length === 0) return undefined;
  const verdicts = await Promise.all(changed.map((f) => validateCartridgeFile(ws, f)));
  const bad = verdicts.filter((v) => v.problems.length > 0);
  const file = reportPath(h, `${id}-r${round}-cartridge`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, JSON.stringify({ schema: "tl.foreman.cartridge/1", package: id, round, ok: bad.length === 0, files: verdicts }, null, 1) + "\n");
  if (bad.length === 0) return measuredGate(h, id, round, ws, changed.filter((f) => f.endsWith(".cartridge.json")));
  // Lane E2's sentences start with a JSON pointer ("at /game/skater/speeed: unknown key ... Allowed keys: ..."): kept whole, one per line.
  const problems = bad.flatMap((v) => v.problems.map((p) => `- ${v.file} ${p}`));
  const summary = `${CARTRIDGE_INVALID}: ${bad.map((v) => `${v.file} (${v.by})`).join(", ")}:\n${clip(problems.join("\n"), 2500)}\nNothing was run: a cartridge the core refuses opens no game (ctx.cores.open returns null). Fix the keys and values; the catalog and the schema are in your reference copy (ref/cores/).`;
  h.append({ type: "note", package: id, round, text: `${FOREMAN_NOTE}${summary} [report: ${h.rel(file)}]` });
  return { verb: "lint", level: "V0", ok: false, reportFile: file, verdictFile: file, flags: [], summary, durationMs: 0 };
}

/** H1d: the start of the Foreman's note (after FOREMAN_NOTE) when the figure after a change misses one the person named. */
export const FIGURE_MISSED = "not what you asked";

/** H1c: the start of the Foreman's note (after FOREMAN_NOTE) that names a round's cartridges the measured check did not judge. */
export const NOT_THE_GAME = "not the game's cartridge";

/** The person's words a round answers (the newest change request of its package), for the check's "asked for". */
const askedOf = (h: GateHost, id: string): string | undefined => (h.pkg(id).changes ?? []).at(-1);

/**
 * E3d: a valid cartridge edit is MEASURED before any runner verb too, and a gross defect (rinkjudge.ts: goals a match
 * outside thirdjam's band, a match that never ends, won idle, won by skating alone) sends it back to its owner like a
 * refused edit, with the figures and the house game's beside them. A check that cannot run sends nothing back (said in a
 * note; the look says NOT MEASURED).
 */
async function measuredGate(h: GateHost, id: string, round: number, ws: string, changedCarts: string[]): Promise<GateFailure | undefined> {
  const core = jobCore(h);
  if (core === undefined || changedCarts.length === 0) return undefined;
  // H1c (lane G1): the check judges the cartridge the game plays (data/match.json or data/skin.json `cartridge`), not a
  // package's drill or test cartridge beside it: those were validated above and are named here, never measured as the game.
  const played = playedCartridges(ws);
  const carts = played.files.length > 0 ? changedCarts.filter((f) => played.files.includes(f)) : changedCarts;
  const aside = changedCarts.filter((f) => !carts.includes(f));
  const playedText = `${played.files.join(", ")}, named by ${played.by.join(" and ")}`;
  if (aside.length > 0) h.append({ type: "note", package: id, round, text: `${FOREMAN_NOTE}${NOT_THE_GAME}: ${aside.join(", ")} (validated, not measured): the measured check judges the cartridge the game plays, ${playedText}` });
  if (carts.length === 0) return undefined;
  const house = await houseSide(h, core);
  const bad: string[] = [];
  const said: string[] = [];
  for (const f of carts) {
    const run = await coreCheck(h, path.join(ws, ...f.split("/")), askedOf(h, id));
    said.push(`${f}: ${run.code === 0 ? "measured ok" : run.code === 1 ? "FAILED" : "not measured"} (${figuresText(run.figures)}): ${clip(run.summary, 500)}`);
    if (run.code === 1) bad.push(`- ${f}: ${(run.defects ?? [run.summary]).join("\n- ")}`);
  }
  const file = reportPath(h, `${id}-r${round}-measured`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, JSON.stringify({ schema: "tl.foreman.measured/1", package: id, round, ok: bad.length === 0, said, ...(house !== undefined ? { house } : {}) }, null, 1) + "\n");
  if (bad.length === 0) return undefined;
  const beside = house !== undefined ? `The house game ${core.house} (${core.houseCartridge}) measured the same way: ${figuresText(house.figures)}.` : "";
  const which = played.files.length > 0 ? `It judged the cartridge the game plays (${playedText})${aside.length > 0 ? `; ${aside.join(", ")} beside it: validated, not measured (a drill or test file is not the game)` : ""}.\n` : "";
  const summary = `${CARTRIDGE_INVALID}: the measured check (\`${core.check}\`) finds gross defects a person would meet at once:\n${bad.join("\n")}\n${beside}\n${which}Nothing was run. Change the keys that make them (the catalog says which keys move goals and match length: ref/cores/${core.core}/CARTRIDGE.md) and keep the rest of the cartridge.`;
  h.append({ type: "note", package: id, round, text: `${FOREMAN_NOTE}${summary} [report: ${h.rel(file)}]` });
  return { verb: "lint", level: "V0", ok: false, reportFile: file, verdictFile: file, flags: [], summary, durationMs: 0 };
}

/**
 * The measured check, by the job's runner: lane E2's script, the fake runner's stand-in, or the test seam. `asked`: the
 * person's words. cores-B: `against`, the cartridge before a change: the check pairs the two by seed (CoreCheckRun.paired).
 */
export function coreCheck(h: GateHost, file: string, asked?: string, against?: string): Promise<CoreCheckRun> {
  const seam = (h.o as { coreCheck?: (file: string, asked?: string, against?: string) => Promise<CoreCheckRun> }).coreCheck;
  if (seam !== undefined) return against !== undefined ? seam(file, asked, against) : seam(file, asked);
  return isFakeRunner(h.o.verifier.location) ? fakeRinkCheck(file, asked) : runRinkCheck(h.o.verifier.location.engineDir, file, asked, against !== undefined ? { against } : {});
}

/** The house game's side of the measured check, run once per job and kept in reports/core-house-<house>.json. */
async function houseSide(h: GateHost, core: CoreRoute): Promise<CoreCheckRun | undefined> {
  const keep = h.dir("reports", `core-house-${core.house}.json`);
  try {
    return JSON.parse(fs.readFileSync(keep, "utf8")) as CoreCheckRun;
  } catch {
    /* not measured yet */
  }
  const cart = h.dir("ref", "packs", core.house, ...core.houseCartridge.split("/"));
  if (!fs.existsSync(cart)) return undefined;
  const run = await coreCheck(h, cart);
  if (run.code !== 2) {
    fs.mkdirSync(path.dirname(keep), { recursive: true });
    fs.writeFileSync(keep, JSON.stringify(run, null, 1) + "\n");
  }
  return run;
}

const figuresText = (f: Record<string, number>): string => Object.entries(f).map(([k, v]) => `${k} ${v}`).join(", ") || "no figures";

/**
 * The measured check of a look (milestone `m`) for a job on a core: every game cartridge in pack/ checked beside the house
 * game's. Undefined when the job is not on a core or pack/ has no cartridge. `measured` false = it could not run.
 */
export async function coreLook(h: GateHost, m: Milestone): Promise<(TofuResult & { package: string; report: string; measured: boolean }) | undefined> {
  const core = jobCore(h);
  if (core === undefined) return undefined;
  const carts = gameCartridges(h.dir("pack"), h.s.plan);
  if (carts.length === 0) return undefined;
  const house = await houseSide(h, core);
  const rows: TofuRow[] = [];
  const said: string[] = [];
  let measured = true;
  let owner = carts[0]?.owner ?? h.s.plan[0]?.id ?? "";
  for (const c of carts) {
    const run = await coreCheck(h, h.dir("pack", ...c.file.split("/")));
    if (run.code === 2) measured = false;
    if (run.code === 1 && c.owner !== undefined) owner = c.owner;
    rows.push({ id: `check:${c.file}`, item: core.check, want: "exit 0", ...(run.code !== 2 ? { value: run.code } : {}), ok: run.code === 0 });
    for (const [k, v] of Object.entries(run.figures)) rows.push({ id: k, item: `${c.file}`, want: house?.figures[k] !== undefined ? `house ${house.figures[k]}` : "measured", value: v, ok: true });
    said.push(`${c.file} ${run.code === 0 ? "passed" : run.code === 1 ? "FAILED" : "could not run"} (${figuresText(run.figures)}): ${clip(run.summary, 300)}`);
  }
  const ok = rows.every((r) => r.ok);
  const by = house === undefined ? `the house game ${core.house}'s cartridge was not measured (no ref/packs/${core.house}/${core.houseCartridge})` : `the house game ${core.house} (${core.houseCartridge}): ${house.code === 0 ? "passed" : house.code === 1 ? "FAILED" : "could not run"} (${figuresText(house.figures)})`;
  const line = !measured
    ? `CORE CHECK NOT MEASURED (\`${core.check}\` could not run; not a pass, and nothing was sent to a builder): ${said.join("; ")}; ${by}`
    : ok
      ? `core check ok (\`${core.check}\`): ${said.join("; ")}; beside ${by}`
      : `CORE CHECK NOT ok (\`${core.check}\`): ${said.join("; ")}; beside ${by}. Make the cartridge play: the check's figures above are what a person will meet`;
  const file = reportPath(h, `core-${m}`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, JSON.stringify({ schema: "tl.foreman.core/1", milestone: m, core: core.core, check: core.check, ok: ok && measured, measured, package: owner, rows, line, cartridges: carts.map((c) => toPosix(c.file)), ...(house !== undefined ? { house } : {}) }, null, 1) + "\n");
  return { ok: ok && measured, rows, line, package: owner, report: h.rel(file), measured };
}

// ---------- E3b of 25 Nov: a change round on a core game as a cartridge diff (lane E2's applyChanges) ----------

/** The start of the Foreman's note (after FOREMAN_NOTE) when a change round is a cartridge diff the Foreman applies. */
export const CARTRIDGE_DIFF = "cartridge diff";

const diffFile = (h: GateHost, id: string, round: number): string => h.dir("reports", `${id}-r${round}-diff.cartridge.json`);
const diffSchema = { type: "object", additionalProperties: false, required: ["changes", "why"], properties: { changes: { type: "object" }, why: { type: "string", minLength: 1 } } } as const;
const PROMPT = path.join(PKG_ROOT, "prompts", "cartridge-change.md");
const verdictWord = (r: CoreCheckRun): string => (r.code === 0 ? "ok" : r.code === 1 ? "FAILED" : "not measured");

/** The catalog a diff is written from: CARTRIDGE.md sections 3 and 5 in the job's reference copy. */
function diffCatalog(h: GateHost, core: CoreRoute, text = ""): string {
  const file = h.dir("ref", "cores", core.core, "CARTRIDGE.md");
  let found = ""; // D27 T3 item 39: the rows of the full key list the words meet (an effect's trigger, its stats)
  try {
    found = text === "" ? "" : catalogFor(fs.readFileSync(file, "utf8"), text);
  } catch {
    found = "";
  }
  const own = [sectionOf(file, /^## 3\. /), sectionOf(file, /^## 5\. /)].filter(Boolean).join("\n\n");
  return [own, found !== "" ? `## Rows of the full key list (section 7) that the words of this change meet\n${found}` : ""].filter(Boolean).join("\n\n") || "(the catalog is not in this job's reference copy: use the keys of the cartridge above)";
}

/**
 * E4's seam (applyChangeRequests): a change request whose owning package holds the game's cartridge tries a cartridge diff
 * first. One short generate call (role `cartridge`) answers {changes, why}; lane E2's applyChanges applies it to the
 * cartridge as pack/ holds it and validates it (a refused diff is asked once more with the pointer-prefixed errors); the
 * measured check runs on the cartridge before and after. A valid diff the check does not fail becomes the owner's next
 * round (`round`), run by the Foreman (diffRound), not by a builder. Anything else: the round goes to the builder as
 * before, with the reason in a note. Returns whether the round is a diff round.
 */
export async function cartridgeChange(h: GateHost, owner: string, round: number, text: string, answered = false): Promise<boolean> {
  const core = jobCore(h);
  const cart = core !== undefined ? gameCartridges(h.dir("pack"), h.s.plan).find((c) => c.owner === owner) : undefined;
  if (core === undefined || cart === undefined) return false;
  const note = (t: string): void => {
    h.append({ type: "note", package: owner, round, text: `${FOREMAN_NOTE}${t}` });
  };
  const packFile = h.dir("pack", ...cart.file.split("/"));
  const current = JSON.parse(stripBom(fs.readFileSync(packFile, "utf8"))) as Record<string, unknown>;
  let skin: unknown;
  try {
    skin = JSON.parse(stripBom(fs.readFileSync(h.dir("pack", "data", "skin.json"), "utf8")));
  } catch {
    skin = undefined;
  }
  // E3d: words that name what the game does not have ("the orange team" on a red and blue game) are asked back, in plain
  // words, through the builders' question path (a `question` event on the owner: Create and `foreman answer` reply).
  const absent = answered ? undefined : absentInChange(personWords(h.events, text), skin, current); // D27 T3 item 38: only the person's words ask back
  if (absent !== undefined) {
    note(`${CARTRIDGE_ASKED}: "${clip(text, 200)}": ${absent}`);
    h.append({ type: "question", package: owner, text: absent });
    h.append({ type: "package_state", package: owner, state: "blocked", round, cause: "question", detail: clip(absent, 200) });
    return false;
  }
  const model = h.o.plannerModel ?? h.o.model;
  const before = await coreCheck(h, packFile, text);
  // E3f: a change the measured hand would not feel (easier bots when your side already wins 9 in 10) is answered with the figures.
  const unseen = answered || before.code === 2 ? undefined : unseenChange(personWords(h.events, text), before.figures); // D27 T3 item 38: never the Foreman's own words (a catalog row's "easier to land")
  if (unseen !== undefined) {
    note(`${CARTRIDGE_ASKED}: "${clip(text, 200)}": ${unseen}`);
    h.append({ type: "question", package: owner, text: unseen });
    h.append({ type: "package_state", package: owner, state: "blocked", round, cause: "question", detail: clip(unseen, 200) });
    return false;
  }
  const teams = teamsSeen(skin, current).map((t, i) => `team ${i} (${t.side}): ${t.colour ?? "?"}${t.name !== undefined ? `, named "${t.name}"` : ""}`).join("; ") || "(no teams read)";
  let refused = "";
  let applied: ChangeResult | undefined;
  let after: CoreCheckRun | undefined;
  let why = "";
  const out = diffFile(h, owner, round);
  for (let attempt = 1; attempt <= 2 && applied === undefined; attempt++) {
    const vars = { title: h.s.title ?? "", sentence: h.s.sentence ?? "", change: text, file: cart.file, cartridge: JSON.stringify(current, null, 1), catalog: diffCatalog(h, core, text), teams, measured: `${verdictWord(before)}: ${figuresText(before.figures)}; ${clip(before.summary, 400)}`, refused };
    const res = await generate<{ changes: Record<string, unknown>; why: string }>(h.o.builder, "cartridge", fs.readFileSync(PROMPT, "utf8"), vars, diffSchema, () => [], { ...(model ? { model } : {}), timeoutMs: 5 * 60_000, attempts: 1 });
    h.logGenerateCalls(res.calls, model);
    if (!res.ok) {
      note(`${CARTRIDGE_DIFF} not made (${clip(res.reason, 200)}): the change goes to the builder`);
      return false;
    }
    why = res.value.why;
    if (Object.keys(res.value.changes).length === 0) {
      note(`${CARTRIDGE_DIFF} not made: no key says it (${clip(why, 200)}): the change goes to the builder`);
      return false;
    }
    let r: ChangeResult;
    try {
      r = await applyChanges(current, res.value.changes);
    } catch (e) {
      r = { ok: false, errors: [(e as Error).message], cartridge: current, changed: [] };
    }
    if (r.ok && r.changed.every((c) => { const m = /: (.*) -> (.*)$/.exec(c); return m !== null && m[1] === m[2]; })) {
      note(`${CARTRIDGE_DIFF} not made: the diff changes nothing (${clip(r.changed.join("; "), 200)}): the change goes to the builder`);
      return false;
    }
    const unmade = r.ok ? diffLeavesUnmade(drawnElsewhere(h.events, owner) ? playWhy(why) : why, r.changed) : undefined; // D27 item 29; D27 T3 item 37: the drawing another package makes is not left unmade
    if (unmade !== undefined) {
      note(`${CARTRIDGE_DIFF} not made: ${unmade}: the change goes to the builder`);
      return false;
    }
    if (!r.ok) {
      refused = `\n# Your previous diff was refused by thirdjam's validator\n${r.errors.map((x) => `- ${x}`).join("\n")}\nAnswer again with a diff the validator accepts.\n`;
      continue;
    }
    // E3d: the diff is measured, and a gross defect sends it back like a refusal, with the figures before and after.
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(out, JSON.stringify(r.cartridge, null, 1) + "\n");
    after = await coreCheck(h, out, text, packFile); // cores-B: against the cartridge as pack/ holds it, paired by seed
    if (after.code === 1) {
      refused = `\n# Your previous diff (${r.changed.join("; ")}) was measured and fails\n${(after.defects ?? [after.summary]).map((x) => `- ${x}`).join("\n")}\nBefore it the game measured: ${figuresText(before.figures)}. Answer again with a diff that does what the person asked without these.\n`;
      continue;
    }
    applied = r;
  }
  if (applied === undefined || after === undefined) {
    note(`${CARTRIDGE_DIFF} not made: refused twice (${clip(refused.replace(/\s+/g, " "), 500)}): the change goes to the builder`);
    return false;
  }
  // H1 (E5e defect 3): a diff that removes what the person's words did not ask to remove is asked first ("To add X I must
  // remove Y: OK?"); the diff waits beside the round and is made as it is on a yes (diffRound).
  const removed = removedEntries(current, applied.cartridge);
  const pending: PendingDiff = { schema: "tl.foreman.removal/1", change: text, why, changed: applied.changed, removed, cartridge: applied.cartridge, before, after };
  const words = answered ? `${askedOf(h, owner) ?? ""} ${h.pkg(owner).lastAnswer ?? ""}` : text; // the person's words only, never the Foreman's own
  if (removed.length > 0 && !asksRemoval(words)) {
    const q = removalQuestion(addedEntries(current, applied.cartridge), removed, why, askedOf(h, owner) ?? text);
    fs.writeFileSync(pendingFile(h, owner, round), JSON.stringify(pending, null, 1) + "\n");
    note(`${CARTRIDGE_ASKED}: "${clip(text, 200)}": ${q}`);
    h.append({ type: "question", package: owner, text: q });
    h.append({ type: "package_state", package: owner, state: "blocked", round, cause: "question", detail: clip(q, 200) });
    return false;
  }
  makeDiff(h, owner, round, cart.file, pending);
  return true;
}

/** H1: a diff that waits for the person's yes, beside its round (reports/<id>-r<round>-removal.json). */
interface PendingDiff {
  schema: "tl.foreman.removal/1";
  change: string;
  why: string;
  changed: string[];
  removed: Removal[];
  cartridge: Record<string, unknown>;
  before: CoreCheckRun;
  after: CoreCheckRun;
}
const pendingFile = (h: GateHost, id: string, round: number): string => h.dir("reports", `${id}-r${round}-removal.json`);

/** The diff becomes the round: its cartridge beside the round, its report, the CARTRIDGE_DIFF note and one REMOVED note per removal. */
function makeDiff(h: GateHost, owner: string, round: number, file: string, d: PendingDiff): void {
  const out = diffFile(h, owner, round);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, JSON.stringify(d.cartridge, null, 1) + "\n");
  const report = h.dir("reports", `${owner}-r${round}-diff-s${h.s.lastSeq + 1}.json`);
  fs.writeFileSync(report, JSON.stringify({ schema: "tl.foreman.diff/1", package: owner, round, file, change: d.change, why: d.why, changed: d.changed, before: d.before, after: d.after, ...(d.removed.length > 0 ? { removed: d.removed } : {}) }, null, 1) + "\n");
  const paired = pairedWords(d.after.paired); // cores-B: what the change did, paired by seed, instead of two figure dumps
  const said = paired !== undefined ? `measured against the cartridge before, paired by seed: ${paired}; after: ${verdictWord(d.after)}${d.after.code === 0 ? `; ${clip(d.after.summary, 300)}` : ""}` : `measured before: ${verdictWord(d.before)} (${figuresText(d.before.figures)}); after: ${verdictWord(d.after)} (${figuresText(d.after.figures)})${d.after.code === 0 ? `; ${clip(d.after.summary, 300)}` : ""}`;
  h.append({ type: "note", package: owner, round, text: `${FOREMAN_NOTE}${CARTRIDGE_DIFF}: ${d.changed.map(compactChange).join("; ")} (${clip(d.why, 200)}); ${said} [report: ${h.rel(report)}]` });
  for (const r of d.removed) h.append({ type: "note", package: owner, round, text: `${FOREMAN_NOTE}${removedNote(r, d.why)}` });
  const missed = askedFigureMiss(personWords(h.events, d.change), d.after.figures); // H1d: a figure the person named, against the figure after (D27 T3 38: the person's words, never the Foreman's)
  if (missed !== undefined) h.append({ type: "note", package: owner, round, text: `${FOREMAN_NOTE}${FIGURE_MISSED}: ${missed}` });
}

/** The start of the Foreman's note (after FOREMAN_NOTE) when a change was asked back (it names what the game lacks). */
export const CARTRIDGE_ASKED = "change asked back";

/**
 * The owner's round when it is a diff round (a CARTRIDGE_DIFF note for this round): the diffed cartridge goes into the
 * workspace and the round is verified and merged like a builder's. A change that was asked back and is answered now is
 * tried as a diff again first, with the person's answer. Undefined otherwise (the builder runs).
 */
export async function diffRound(h: GateHost, id: string, round: number, ws: string): Promise<RunResult | undefined> {
  const diffNote = (): unknown => [...h.s.notes].reverse().find((x) => x.package === id && x.round === round && x.text.startsWith(`${FOREMAN_NOTE}${CARTRIDGE_DIFF}: `));
  if (diffNote() === undefined) {
    const asked = [...h.s.notes].reverse().find((x) => x.package === id && x.round === round && x.text.startsWith(`${FOREMAN_NOTE}${CARTRIDGE_ASKED}`));
    const p = h.pkg(id);
    if (asked === undefined || p.lastAnswer === undefined || p.openQuestion !== undefined) return undefined;
    // H1: "To add X I must remove Y: OK?" answered yes: the diff that waited is made as it is (no new model call).
    let waiting: PendingDiff | undefined;
    try {
      waiting = JSON.parse(fs.readFileSync(pendingFile(h, id, round), "utf8")) as PendingDiff;
    } catch {
      waiting = undefined;
    }
    const cartOf = gameCartridges(h.dir("pack"), h.s.plan).find((c) => c.owner === id);
    if (waiting !== undefined && cartOf !== undefined && isYes(p.lastAnswer)) {
      makeDiff(h, id, round, cartOf.file, { ...waiting, why: `${waiting.why} (the person agreed to the removal: "${clip(p.lastAnswer, 120)}")` });
      fs.rmSync(pendingFile(h, id, round), { force: true });
    } else {
      const why = waiting !== undefined ? `. The diff had to remove ${entriesText(waiting.removed)}; asked "To ... I must remove ...: OK?", the person answered: "${p.lastAnswer}". Keep what the answer keeps` : `. Asked back (which team, or what they meant), the person answered: "${p.lastAnswer}"`;
      fs.rmSync(pendingFile(h, id, round), { force: true });
      if (!(await cartridgeChange(h, id, round, `${askedOf(h, id) ?? ""}${why}`, true))) return undefined;
    }
  }
  const src = diffFile(h, id, round);
  const cart = gameCartridges(h.dir("pack"), h.s.plan).find((c) => c.owner === id);
  if (diffNote() === undefined || cart === undefined || !fs.existsSync(src)) return undefined;
  fs.mkdirSync(path.dirname(path.join(ws, ...cart.file.split("/"))), { recursive: true });
  fs.copyFileSync(src, path.join(ws, ...cart.file.split("/")));
  return { ok: true, outcome: "ok", raw: { foreman: "cartridge diff", file: cart.file }, durationMs: 0 };
}

/**
 * E3d (lane E5: the person passed phase 1 with no figures, because the look waited for a package of phase 2): at every
 * phase pause of a core job the measured check runs on the game's cartridges, beside the house game's, and its figures
 * are a Foreman note on the cartridge's owner (status and Create show them with the playtest card).
 */
export async function phaseCheck(h: GateHost, phase: string): Promise<void> {
  const core = jobCore(h);
  if (core === undefined) return;
  const carts = gameCartridges(h.dir("pack"), h.s.plan);
  if (carts.length === 0) return;
  const house = await houseSide(h, core);
  for (const c of carts) {
    const owner = c.owner ?? h.s.plan[0]?.id;
    if (owner === undefined) continue;
    const run = await coreCheck(h, h.dir("pack", ...c.file.split("/")));
    const file = reportPath(h, `core-phase-${phase}`);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, JSON.stringify({ schema: "tl.foreman.measured/1", phase, file: c.file, run, ...(house !== undefined ? { house } : {}) }, null, 1) + "\n");
    h.append({ type: "note", package: owner, round: h.pkg(owner).round, text: `${FOREMAN_NOTE}${PHASE_MEASURED} ${phase}: ${c.file} ${verdictWord(run)} (${figuresText(run.figures)}); ${clip(run.summary, 400)}${house !== undefined ? `; the house game ${core.house}: ${figuresText(house.figures)}` : ""} [report: ${h.rel(file)}]` });
  }
}

/** The start of the phase-pause figures note (after FOREMAN_NOTE). */
export const PHASE_MEASURED = "measured at the phase pause";

/**
 * D27 item 29 (S4's Arsenal re-run, s4a2 events 1076-1131: the quick cartridge edit said "These keys can't set the 3 m
 * shove or make bots dive in front of shots, so a builder needs to add both", set game.ai.body_check from 1 to 1 for
 * "the rival bots get the same hip check", and was promoted as v0.1.24 without a builder): a diff that says a builder is
 * needed, or leaves part of the ask unmade, or changes a key to the value it had, is not the change; the builder is.
 * Undefined when the diff may stand.
 */
export function diffLeavesUnmade(why: string, changed: readonly string[]): string | undefined {
  const said = /\b(a builder (needs|must|has) to|needs? (a )?builder|builder needs|(can'?t|cannot|could not) (set|make|do|say)|not (possible|buildable) (with|as)|no key (can|says|for))\b/i.exec(why);
  if (said) return `it leaves part of the ask unmade, in its own words: "${clip(why, 300)}"`;
  const same = changed.filter((c) => { const m = /: (.*) -> (.*)$/.exec(c); return m !== null && m[1] === m[2]; });
  if (same.length > 0) return `it sets ${same.join("; ")} (the value it already had), so that part of the ask is not made`;
  return undefined;
}
