// The one boundary of "the change in flight" (the Director's ruling of 27 Nov, after D27 items 33/40 and D27b items
// 41/42): a change begins after the last promotion, or after the last job ending since it (a job done, failed or cancelled
// without a promotion: that change ended NOT made). boundlift.ts askedChange (what is asked now), fastchange.ts
// whatChangedNote (what this version made) and unmade.ts earlierUnmade (each earlier change that ended unmade) read it;
// changeOutcomes (below) says how each person's change ended, as the UI reads it too (engine/ui/job_changes.gd).
// A leaf module: only types are imported, so any module may use it.
import type { JobEvent } from "./events.js";

/** The seq of the last `promoted` event (-1 before a first version). */
export function lastPromotion(events: readonly JobEvent[] | undefined): number {
  let last = -1;
  for (const e of events ?? []) if (e.type === "promoted") last = e.seq;
  return last;
}

/** A job ending: the job done, failed or cancelled. */
export const isJobEnd = (e: JobEvent): boolean => e.type === "job_state" && (e.state === "done" || e.state === "failed" || e.state === "cancelled");

/** The job endings since the last promotion (the promotion's own ending among them), in log order. */
export function endsSincePromotion(events: readonly JobEvent[] | undefined): JobEvent[] {
  const last = lastPromotion(events);
  return last < 0 ? [] : (events ?? []).filter((e) => e.seq > last && isJobEnd(e));
}

/** The seq after which the change in flight began: the last job ending since the last promotion, else that promotion; -1 before a first version. */
export function changeBoundary(events: readonly JobEvent[] | undefined): number {
  return Math.max(lastPromotion(events), ...endsSincePromotion(events).map((e) => e.seq));
}

/** The words a Foreman hand-off begins with (conduct.ts FOREMAN_NOTE, kept here so this module stays a leaf). */
export const HANDOFF = "[foreman] ";

/** How a person's change ended: made (with the version), not made, failed, cancelled, or still in flight. */
export type ChangeOutcome = { seq: number; outcome: "made" | "not made" | "failed" | "cancelled" | "in flight"; version?: string };

/**
 * challenge-2026-12-01 ui-A: each person's change (a `change_requested` that is no Foreman hand-off) and how it ended, by
 * the boundary above: the first promotion after it makes it; a job ending before one ends it (done = NOT made). A later
 * change never closes an earlier one. The UI's twin is engine/ui/job_changes.gd; both are pinned to one corpus,
 * engine/ui/fixtures/changes/endings.json (test/change_endings.test.ts, ui create_ending_checks.gd case "corpus").
 */
export function changeOutcomes(events: readonly JobEvent[] | undefined): ChangeOutcome[] {
  const list = events ?? [];
  return list.flatMap((c) => (c.type === "change_requested" && !c.text.startsWith(HANDOFF) ? [outcomeAfter(c.seq, list)] : []));
}

function outcomeAfter(seq: number, events: readonly JobEvent[]): ChangeOutcome {
  for (const e of events) {
    if (e.seq <= seq) continue;
    if (e.type === "promoted") return { seq, outcome: "made", version: e.version };
    if (e.type === "job_state" && isJobEnd(e)) return { seq, outcome: e.state === "done" ? "not made" : (e.state as "failed" | "cancelled") };
  }
  return { seq, outcome: "in flight" };
}
