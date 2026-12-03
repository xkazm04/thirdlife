// WP-09-13 (night of 2 Dec, plan 09 F4): the screen is read at every promotion. A scripted reader names only Space and
// F on a game whose verbs use W A S D, Space and F: the note names the move verb and W A S D. Red on main e9592083:
// no screen note existed. Fake adapter and fake runner only (fixtures/engine-live films with --hud).
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { cleanup, foremanFor, readEvents, sampleConcept, scriptWith, tempJob, v2Brief, type TempJob } from "./helpers.js";
import type { FakeStep } from "../builder/fake.js";
import type { Brief, JobEvent } from "../events.js";
import { PKG_ROOT } from "../paths.js";
import { keyTokens, screenFindings, SCREEN_SCHEMA } from "../screenfacts.js";

after(cleanup);

const LIVE_ENGINE = path.join(PKG_ROOT, "fixtures", "engine-live");
const verb = (id: string, input: string) => ({ id, input, anticipation_f: 4, active_f: 3, recovery_f: 12, cancel: "none" });

/** The fixture job with a design whose verbs use W A S D, Space and F. */
function screenJob(label: string, live: boolean): TempJob {
  const job = tempJob(label);
  const file = path.join(job.jobDir, "job.jsonl");
  const lines = fs.readFileSync(file, "utf8").split("\n").filter(Boolean);
  const ev = JSON.parse(lines[1] as string) as { brief: Brief };
  const brief = { ...v2Brief(), concept: sampleConcept() };
  if (brief.design) brief.design = { ...brief.design, verbs: [verb("move", "W A S D"), verb("slap", "paddle_hit (Space)"), { ...verb("dash", "F"), defensive: true as const }] };
  ev.brief = brief;
  lines[1] = JSON.stringify(ev);
  fs.writeFileSync(file, lines.map((l) => l + "\n").join(""));
  return live ? { ...job, engineDir: LIVE_ENGINE } : job;
}
const critic: FakeStep = { match: { role: "critic" }, json: { ok: true, scores: { silhouette: 0.8, readability: 0.8, style_consistency: 0.8, shows_play: 0.8, fun_promise: 0.8, feel: 0.8, slop: 1, kill_criteria: 0.9 }, notes: ["fine"] } };
const reader: FakeStep = { match: { role: "screen_reader" }, json: { keys_named: ["Space", "F"], movement_named: false, win_condition_named: true, texts: ["SPACE slap", "F dash", "first to 5"], clipped_text: [] } };
const screenNotes = (evs: JobEvent[]): string[] => evs.filter((e): e is Extract<JobEvent, { type: "note" }> => e.type === "note" && e.text.startsWith("[foreman] screen:")).map((e) => e.text);

test("screen 1: keys are read the same way from the design and from the screen", () => {
  assert.deepEqual(keyTokens("W A S D").sort(), ["A", "D", "S", "W"]);
  assert.deepEqual(keyTokens("WASD to move").sort(), ["A", "D", "S", "W"]);
  assert.deepEqual(keyTokens("paddle_hit (space)"), ["SPACE"]);
  assert.deepEqual(keyTokens("LMB or J").sort(), ["J", "LMB"]);
  assert.deepEqual(keyTokens("f"), ["F"]);
  assert.deepEqual(keyTokens("arrow keys").sort(), ["DOWN", "LEFT", "RIGHT", "UP"]);
  const brief = { controls: "", design: { verbs: [verb("move", "W A S D"), verb("slap", "Space"), verb("dash", "F")] } } as unknown as Brief;
  assert.deepEqual(screenFindings(brief, [{ keys_named: ["Space", "F"], movement_named: false, win_condition_named: true, texts: [], clipped_text: [] }]), ["move (W A S D)", "how to move"]);
  assert.deepEqual(screenFindings(brief, [{ keys_named: ["WASD", "SPACE", "F"], movement_named: true, win_condition_named: true, texts: [], clipped_text: [] }]), []);
});

test("screen 2: at the promotion the HUD-on stills (frame 60 and the capture frames, at most three) are read; the note names the move verb and W A S D; nothing is refused", async () => {
  const job = screenJob("screen-live", true);
  const { foreman, builder } = foremanFor(job, { critic: true, promoteTo: "job", captureFrames: [120], script: scriptWith([reader, critic]) });
  const s = await foreman.run();
  assert.equal(s.jobState?.state, "done", s.jobState?.reason);
  const notes = screenNotes(readEvents(job.jobDir));
  assert.equal(notes.length, 1);
  assert.match(notes[0] ?? "", /^\[foreman\] screen: the screen does not name move \(W A S D\), how to move \(read from 2 HUD-on still\(s\) by a model, which can misread; reports\/screen-promotion1-s\d+\.json\)$/);
  const call = builder.calls.find((c) => c.req.meta?.role === "screen_reader");
  assert.equal(call?.req.images?.length, 2, "frame 60 and the one capture frame this job films at");
  assert.match(call?.req.images?.[0] ?? "", /screen-promotion1-hero-f60\.png$/);
  assert.doesNotMatch(call?.req.prompt ?? "", /rubric|\bfun\b|slop|rate it|judge/i, "facts, no taste question");
  const report = /\((?:[^;]*); (reports\/screen-promotion1-s\d+\.json)\)$/.exec(notes[0] ?? "")?.[1] as string;
  const r = JSON.parse(fs.readFileSync(path.join(job.jobDir, report), "utf8")) as { schema: string; findings: string[] };
  assert.equal(r.schema, SCREEN_SCHEMA);
  assert.deepEqual(r.findings, ["move (W A S D)", "how to move"]);
  const caps = readEvents(job.jobDir).filter((e) => e.type === "verify" && /screen-promotion1-f/.test(e.report));
  assert.ok(caps.length === 2 && caps.every((e) => e.type === "verify" && e.ok));
});

test("screen 3: an engine that films without the HUD says so; with the critic off nothing is read", async () => {
  const plain = screenJob("screen-nohud", false);
  await foremanFor(plain, { critic: true, promoteTo: "job", captureFrames: [120], script: scriptWith([reader, critic]) }).foreman.run();
  assert.deepEqual(screenNotes(readEvents(plain.jobDir)), ["[foreman] screen: screen not read: this engine films without the HUD"]);
  const off = screenJob("screen-off", true);
  const { foreman, builder } = foremanFor(off, { promoteTo: "job", script: scriptWith([reader]) });
  assert.equal((await foreman.run()).jobState?.state, "done");
  assert.deepEqual(screenNotes(readEvents(off.jobDir)), []);
  assert.equal(builder.calls.filter((c) => c.req.meta?.role === "screen_reader").length, 0);
});
