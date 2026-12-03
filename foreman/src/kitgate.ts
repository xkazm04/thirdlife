// WP-09-02 (plan 09): the kit figures of a pack and a round's kit regression (moved from foreman.ts).
import fs from "node:fs";
import { type VerifyResult } from "./verifier.js";
import { type ForemanHost } from "./host.js";
import { FOREMAN_NOTE, clip, countKitUse, statesKitReason, type KitFigures } from "./conduct.js";
import { KIT_REGRESSION } from "./rounds.js";

/**
 * The figures of pack/ as it is now: bypasses from the whole-pack lint report that gated its last merge, kit use
 * counted from its files. Nothing before the first merge: an empty pack has nothing to fall from.
 */
export function packFigures(h: ForemanHost): KitFigures | undefined {
  if (!h.s.order.some((x) => (h.pkg(x).mergedFiles ?? []).length > 0)) return undefined;
  let bypasses: number | undefined;
  const events = h.log.events;
  const lastMerge = [...events].reverse().find((e) => e.type === "merge" && e.files.length > 0)?.seq ?? 0;
  for (const e of [...events].reverse()) {
    if (e.seq > lastMerge || e.type !== "verify" || e.verb !== "lint" || !e.ok || e.package !== undefined) continue;
    try {
      const r = JSON.parse(fs.readFileSync(h.dir(e.report), "utf8")) as { composability?: { bypasses?: unknown } };
      if (Array.isArray(r.composability?.bypasses)) bypasses = r.composability.bypasses.length;
    } catch {
      /* an unreadable report gives no figure */
    }
    break;
  }
  if (bypasses === undefined) return undefined;
  return { bypasses, kitUse: countKitUse(h.dir("pack")) };
}

/**
 * Compares the candidate (pack/ with this round's files merged in) with pack/ before the round. More bypasses or
 * less kit use is a regression unless the builder's DEVIATIONS for this round say why; then it passes and the
 * reason is recorded as a `note`. Returns the feedback text when the round fails for it.
 */
export function kitBefore(h: ForemanHost, id: string, round: number): KitFigures | undefined {
  if (h.o.kitGate === false) return undefined;
  // The figures before the round are kept beside the workspace: a merge redone after a kill compares with the
  // same "before" and not with a pack/ that already holds this round's files.
  try {
    const kept = JSON.parse(fs.readFileSync(h.kitFile(id), "utf8")) as { round?: number; before?: KitFigures };
    if (kept.round === round && kept.before) return kept.before;
  } catch {
    /* none kept */
  }
  const before = packFigures(h);
  if (before) fs.writeFileSync(h.kitFile(id), JSON.stringify({ round, before }, null, 1) + "\n");
  return before;
}

export function kitRegression(h: ForemanHost, id: string, round: number, before: KitFigures | undefined, lint: VerifyResult, candidate: string): string | undefined {
  if (!before) return undefined;
  const list = (lint.report?.["composability"] as { bypasses?: unknown } | undefined)?.bypasses;
  if (!Array.isArray(list)) return undefined;
  const after: KitFigures = { bypasses: list.length, kitUse: countKitUse(candidate) };
  const worse: string[] = [];
  if (after.bypasses > before.bypasses) {
    const shown = (list as { file?: string; line?: number; pattern?: string; primitive?: string }[]).slice(-Math.min(6, after.bypasses - before.bypasses + 3)).map((b) => `${b.file ?? "?"}:${b.line ?? "?"} ${b.pattern ?? ""} (primitive: ${b.primitive ?? "?"})`);
    worse.push(`bypasses rose from ${before.bypasses} to ${after.bypasses} (the pack's lint report, composability.bypasses; the newest: ${shown.join("; ")})`);
  }
  if (after.kitUse < before.kitUse) worse.push(`kit parts used fell from ${before.kitUse} to ${after.kitUse} ("kind" entries in data/*.json but a core's cartridge and rules, plus TLKit./TLRigs. calls in scripts)`);
  if (worse.length === 0) return undefined;
  const figures = worse.join("; ");
  const said = [...h.s.notes].reverse().find((n) => n.package === id && n.round === round && !n.text.startsWith(FOREMAN_NOTE))?.text;
  const hints = (list as { pattern?: string; primitive?: string }[]).flatMap((b) => [b.pattern ?? "", b.primitive ?? ""]);
  if (statesKitReason(said, hints)) {
    const text = `${FOREMAN_NOTE}kit figures got worse in this round and the builder states why, so the round passes: ${figures}. Stated: ${clip(said ?? "", 1200)}`;
    if (!h.log.events.some((e) => e.type === "note" && e.package === id && e.round === round && e.text.startsWith(`${FOREMAN_NOTE}kit figures got worse`))) h.append({ type: "note", package: id, round, text });
    return undefined;
  }
  return `${KIT_REGRESSION}: ${figures}. The round passed its checks but was NOT merged. Use the kit parts and kernel primitives again (put back what was removed), or, if there is a real reason, state it under DEVIATIONS in a line that starts with "KIT:".`;
}
