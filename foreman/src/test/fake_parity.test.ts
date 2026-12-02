// WP-09-05 (night of 2 Dec, plan 09 F15): the fake engine is held to the live runner's verbs. fixtures/engine-live is a
// second fake engine whose kernel/runner/verbs.json is a copy of engine/kernel/runner/verbs.json: when the engine's
// runner gains an option or a verb, test 1 turns red until the copy is renewed and the stand-in is looked at. The
// default fixture (fixtures/engine) stays as it is: dozens of tests pin its event counts.
// Renew: cp engine/kernel/runner/verbs.json foreman/fixtures/engine-live/kernel/runner/verbs.json, then run this file.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { cleanup, foremanFor, readEvents, sampleConcept, scriptWith, tempJob, v2Brief, type TempJob } from "./helpers.js";
import type { FakeStep } from "../builder/fake.js";
import type { Brief, JobEvent, PackageSpec } from "../events.js";
import { PKG_ROOT, REPO_ROOT } from "../paths.js";

after(cleanup);

const LIVE_ENGINE = path.join(PKG_ROOT, "fixtures", "engine-live");
const COPY = path.join(LIVE_ENGINE, "kernel", "runner", "verbs.json");
const LIVE = path.join(REPO_ROOT, "engine", "kernel", "runner", "verbs.json");
const readJson = (f: string): unknown => JSON.parse(fs.readFileSync(f, "utf8"));

/** Where two verbs files differ, verb by verb and option by option (empty when they are equal as parsed JSON). */
function verbsDiff(copy: unknown, live: unknown): string[] {
  const v = (x: unknown): Record<string, { options?: Record<string, unknown> }> => ((x as { verbs?: Record<string, { options?: Record<string, unknown> }> }).verbs ?? {});
  const a = v(copy), b = v(live);
  const out: string[] = [];
  for (const verb of new Set([...Object.keys(a), ...Object.keys(b)])) {
    if (!(verb in a)) { out.push(`verb ${verb}: in the engine, not in the copy`); continue; }
    if (!(verb in b)) { out.push(`verb ${verb}: in the copy, not in the engine`); continue; }
    const oa = a[verb]?.options ?? {}, ob = b[verb]?.options ?? {};
    for (const o of new Set([...Object.keys(oa), ...Object.keys(ob)])) {
      if (!(o in oa)) out.push(`${verb} --${o}: in the engine, not in the copy`);
      else if (!(o in ob)) out.push(`${verb} --${o}: in the copy, not in the engine`);
      else if (JSON.stringify(oa[o]) !== JSON.stringify(ob[o])) out.push(`${verb} --${o}: differs`);
    }
    const rest = (x: object): string => JSON.stringify({ ...x, options: undefined });
    if (rest(a[verb] as object) !== rest(b[verb] as object)) out.push(`verb ${verb}: its level or note differs`);
  }
  if (JSON.stringify({ ...(copy as object), verbs: undefined }) !== JSON.stringify({ ...(live as object), verbs: undefined })) out.push("the file's other keys differ");
  return out;
}

test("parity 1: fixtures/engine-live's verbs.json equals the engine's runner verbs.json (renew the copy when the engine moves)", { skip: !fs.existsSync(LIVE) && "no engine/ beside foreman/ (a lone package): nothing to hold the copy to" }, () => {
  const diff = verbsDiff(readJson(COPY), readJson(LIVE));
  assert.deepEqual(diff, [], `the stand-in has fallen behind the engine's runner; look at the fake runner (src/testing/fake-runner-core.ts) for each line, then copy ${LIVE} to ${COPY}`);
  assert.deepEqual(readJson(COPY), readJson(LIVE));
});

test("parity 1 is a real check: the default fixture's older verbs.json differs on home, record, hud, strip and the replay verb", () => {
  const old = readJson(path.join(PKG_ROOT, "fixtures", "engine", "kernel", "runner", "verbs.json"));
  const diff = verbsDiff(old, readJson(COPY)).join("\n");
  for (const want of [/^invariants --home: in the engine/m, /^bot --record: in the engine/m, /^capture --hud: in the engine/m, /^capture --strip: in the engine/m, /^verb replay: in the engine/m]) assert.match(diff, want);
});

/** The fixture paddle job run with the fake runner started with --path fixtures/engine-live. */
function liveJob(label: string, design = false): TempJob {
  const job = tempJob(label);
  if (design) {
    const file = path.join(job.jobDir, "job.jsonl");
    const lines = fs.readFileSync(file, "utf8").split("\n").filter(Boolean);
    const brief = JSON.parse(lines[1] as string) as { brief: Brief };
    brief.brief = { ...v2Brief(), concept: sampleConcept() };
    lines[1] = JSON.stringify(brief);
    const plan = JSON.parse(lines[3] as string) as { packages: PackageSpec[] };
    for (const p of plan.packages) p.milestone = "blockout";
    lines[3] = JSON.stringify(plan);
    fs.writeFileSync(file, lines.map((l) => l + "\n").join(""));
  }
  return { ...job, engineDir: LIVE_ENGINE };
}

test("parity 2: the paddle fixture job runs to done through the fake runner started with --path fixtures/engine-live", async () => {
  const job = liveJob("parity-run");
  const s = await foremanFor(job, { promoteTo: "job" }).foreman.run();
  assert.equal(s.jobState?.state, "done", s.jobState?.reason);
  const verifies = readEvents(job.jobDir).filter((e): e is Extract<JobEvent, { type: "verify" }> => e.type === "verify");
  // The fixture's own script fails some rounds on purpose: the live verbs must give the same verdicts as the old fixture.
  const old = tempJob("parity-run-old");
  assert.equal((await foremanFor(old, { promoteTo: "job" }).foreman.run()).jobState?.state, "done");
  const seq = (evs: JobEvent[]): string[] => evs.filter((e): e is Extract<JobEvent, { type: "verify" }> => e.type === "verify").map((e) => `${e.report.replace(/-s\d+\.json$/, "")} ${e.ok}`);
  const strips = seq(verifies).filter((x) => /-strip-/.test(x));
  assert.ok(strips.length > 0 && strips.every((x) => x.endsWith(" true")), "the live runner films a strip beside each still, and each one passes");
  assert.deepEqual(seq(verifies).filter((x) => !/-strip-/.test(x)), seq(readEvents(old.jobDir)), "apart from the strips: the same verifies with the same verdicts as under the default fixture");
  const one = JSON.parse(fs.readFileSync(path.join(job.jobDir, (verifies[0]?.report as string).replace(/\.json$/, ".verdict.json")), "utf8")) as { argv?: string[] };
  assert.ok((one.argv ?? []).some((x) => x.endsWith("engine-live")), "the runner was started with --path fixtures/engine-live");
  assert.equal(fs.existsSync(path.join(LIVE_ENGINE, "packs")), false, "nothing is promoted into the fixture");
});

test("parity 3: under engine-live a look films motion strips and HUD-on stills", async () => {
  const job = liveJob("parity-look", true);
  const critic: FakeStep = { match: { role: "critic" }, json: { ok: true, scores: { silhouette: 0.8, readability: 0.8, style_consistency: 0.8, shows_play: 0.8, fun_promise: 0.8, feel: 0.7, slop: 1, kill_criteria: 0.9 }, notes: ["fine"] } };
  const { foreman, builder } = foremanFor(job, { critic: true, promoteTo: "job", captureFrames: [120], script: scriptWith([critic]) });
  assert.equal((await foreman.run()).jobState?.state, "done");
  const ms = readEvents(job.jobDir).filter((e): e is Extract<JobEvent, { type: "milestone" }> => e.type === "milestone");
  assert.ok((ms[0]?.strips?.length ?? 0) > 0, "a motion strip was filmed");
  for (const s of ms[0]?.strips ?? []) assert.ok(fs.existsSync(path.join(job.jobDir, s.capture)), s.capture);
  const captures = readEvents(job.jobDir).filter((e): e is Extract<JobEvent, { type: "verify" }> => e.type === "verify" && e.verb === "capture");
  assert.ok(captures.length >= 2 && captures.every((e) => e.ok));
  const argvs = captures.map((e) => JSON.stringify((JSON.parse(fs.readFileSync(path.join(job.jobDir, e.report.replace(/\.json$/, ".verdict.json")), "utf8")) as { argv?: string[] }).argv ?? []));
  assert.ok(argvs.every((a) => a.includes("--hud=on")), `every capture filmed HUD on:\n${argvs.join("\n")}`);
  const call = builder.calls.find((c) => c.req.meta?.role === "critic");
  assert.match(call?.req.prompt ?? "", /MOTION STRIP/);
  assert.doesNotMatch(call?.req.prompt ?? "", /HUD hidden|hidden: the HUD/i, "no capture is labelled with a hidden HUD");
});
