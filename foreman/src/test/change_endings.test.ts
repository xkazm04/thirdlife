// challenge-2026-12-01 ui-A: the end of each person's change, read by the Foreman's one boundary (changeend.ts) from the
// corpus the UI reads too (engine/ui/fixtures/changes/endings.json; the UI side is engine/ui/create/create_ending_checks.gd
// case "corpus"). When the Foreman changes how a change ends, this test fails until the corpus, and with it the UI, follows.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { REPO_ROOT } from "../paths.js";
import { validateEvent, type JobEvent } from "../events.js";
import { FOREMAN_NOTE } from "../conduct.js";
import * as changeEnd from "../changeend.js";

type Row = { seq: number; outcome: string; version?: string };
type Case = { name: string; about: string; events: unknown[]; expect: Row[] };
const corpus = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "engine", "ui", "fixtures", "changes", "endings.json"), "utf8")) as { cases: Case[] };
const outcomes = (events: readonly JobEvent[]): Row[] => {
  const f = (changeEnd as unknown as Record<string, unknown>).changeOutcomes;
  assert.equal(typeof f, "function", "changeend.ts exports changeOutcomes(events)");
  return (f as (e: readonly JobEvent[]) => Row[])(events);
};

test("change endings: the corpus holds the eight endings the UI and the Foreman must agree on, every event a valid job event", () => {
  assert.deepEqual(corpus.cases.map((c) => c.name), ["asktwice", "final-unmade", "unmade-then-made", "two-in-one-run", "handoff", "failed", "cancelled", "running"]);
  for (const c of corpus.cases) for (const e of c.events) validateEvent(e);
});

for (const c of corpus.cases) {
  test(`change endings: ${c.name}: changeOutcomes reads the log to the corpus rows`, () => {
    assert.deepEqual(outcomes(c.events.map(validateEvent)), c.expect, c.about);
  });
}

test("change endings: a Foreman hand-off is told by the same words the Foreman writes (conduct.ts FOREMAN_NOTE)", () => {
  assert.equal((changeEnd as unknown as Record<string, unknown>).HANDOFF, FOREMAN_NOTE);
});
