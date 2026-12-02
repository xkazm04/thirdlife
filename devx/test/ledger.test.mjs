// Ledger tests: synthetic job logs with known figures, a torn/odd log, and the real marble jobs when the site exists.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { findSiteRoot, readCritic, readJob, readLedger } from "../lib/commands/ledger.mjs";
import { mkTmp } from "./tmp.mjs";

function job(events) {
  const dir = mkTmp("tl-ledger-");
  const d = path.join(dir, "job-a");
  fs.mkdirSync(d);
  const base = "2026-01-01T10:";
  const lines = events.map((e, i) => JSON.stringify({ v: 1, seq: i + 1, ts: `${base}${e.ts ?? "00:00"}.000Z`, job: "job-a", ...e, ts: `${base}${e.ts ?? "00:00"}.000Z` }));
  fs.writeFileSync(path.join(d, "job.jsonl"), lines.join("\n") + "\n");
  return { dir, file: path.join(d, "job.jsonl") };
}

test("figures are summed and derived from events only", () => {
  const { file } = job([
    { type: "job_created", ts: "00:00" },
    { type: "job_state", state: "running", ts: "01:00" },
    { type: "package_state", package: "a", state: "queued", round: 1 },
    { type: "builder_run", mode: "edit", tokensIn: 1000, tokensOut: 100, tokensCacheRead: 800 },
    { type: "package_state", package: "a", state: "queued", round: 2, detail: "critic (V5) NOT ok, one extra round: x" },
    { type: "package_state", package: "b", state: "queued", round: 1 },
    { type: "builder_run", mode: "generate", tokensIn: 500, tokensOut: 50, tokensCacheRead: 0 },
    { type: "replan", reason: "r", added: [], removed: [], changed: [] },
    { type: "job_state", state: "done", ts: "10:30" },
  ]);
  const j = readJob(file);
  assert.equal(j.outcome, "done");
  assert.equal(j.wallMs, 10.5 * 60000);
  assert.equal(j.runMs, 9.5 * 60000);
  assert.equal(j.packages, 2);
  assert.equal(j.rounds, 3);
  assert.equal(j.editRuns, 1);
  assert.equal(j.tokensIn, 1500);
  assert.equal(j.tokensOut, 150);
  assert.equal(j.tokensCacheRead, 800);
  assert.equal(j.weighted, Math.round(1500 - 800 + 80 + 150));
  assert.equal(j.replans, 1);
  assert.equal(j.critic, 1);
});

test("a field the log does not carry is null, never guessed", () => {
  const { file } = job([
    { type: "job_created" },
    { type: "builder_run", mode: "edit", tokensIn: 100, tokensOut: 10 },
    { type: "job_state", state: "failed", ts: "01:00" },
  ]);
  const j = readJob(file);
  assert.equal(j.tokensCacheRead, null);
  assert.equal(j.weighted, null, "weighted needs the cache figure");
  assert.equal(j.tokensIn, 100);
  assert.equal(j.packages, null);
  const noRuns = readJob(job([{ type: "job_created" }]).file);
  assert.equal(noRuns.tokensIn, null);
  assert.equal(noRuns.outcome, null);
  assert.equal(noRuns.runMs, null);
});

test("a torn final line is tolerated, a broken middle line is reported", () => {
  const { file } = job([{ type: "job_created" }, { type: "job_state", state: "running" }]);
  fs.appendFileSync(file, '{"v":1,"seq":3,"ty');
  assert.equal(readJob(file).problem, undefined);
  const text = fs.readFileSync(file, "utf8").split("\n");
  fs.writeFileSync(file, [text[0], "garbage", text[1], ""].join("\n"));
  assert.match(readJob(file).problem, /line 2/);
});

test("readLedger skips underscore dirs and dirs without a log, and totals only known figures", () => {
  const a = job([{ type: "job_created" }, { type: "builder_run", mode: "edit", tokensIn: 10, tokensOut: 1, tokensCacheRead: 5 }, { type: "job_state", state: "done", ts: "01:00" }]);
  const root = path.dirname(a.dir + "/x");
  fs.mkdirSync(path.join(a.dir, "_engine_snapshot"));
  fs.mkdirSync(path.join(a.dir, "empty"));
  const b = path.join(a.dir, "job-b");
  fs.mkdirSync(b);
  fs.writeFileSync(path.join(b, "job.jsonl"), JSON.stringify({ v: 1, seq: 1, ts: "2026-01-01T10:00:00.000Z", job: "job-b", type: "job_created" }) + "\n");
  const led = readLedger(a.dir);
  assert.deepEqual(led.jobs.map((j) => j.id), ["job-a", "job-b"]);
  assert.equal(led.totals.tokensIn, 10);
  assert.equal(led.totals.tokensIn_jobs, 1);
  assert.ok(root);
});

test("findSiteRoot honours TL_SITE_DIR first", () => {
  const d = mkTmp("tl-site-");
  assert.equal(findSiteRoot({ TL_SITE_DIR: d }, d), path.resolve(d));
});

// The real record: docs/reports/JOB2-MARBLE.md, "The two jobs side by side".
const site = findSiteRoot();
const real = site && fs.existsSync(path.join(site, "marble-run-three-marbles-20261110-2", "job.jsonl"));
test("real marble job 2 matches JOB2-MARBLE.md", { skip: !real && "no site/ with the marble jobs" }, () => {
  const j = readJob(path.join(site, "marble-run-three-marbles-20261110-2", "job.jsonl"));
  assert.equal(j.outcome, "done");
  assert.equal(Math.round(j.wallMs / 1000), 14 * 60 + 45);
  assert.equal(j.packages, 3);
  assert.equal(j.editRuns, 7);
  assert.equal(j.tokensIn, 2009179);
  assert.equal(j.tokensCacheRead, 1689227);
  assert.equal(j.tokensOut, 85150);
  assert.ok(Math.abs(j.weighted - 574000) < 100, `weighted ${j.weighted} should be about 574,000`);
  assert.equal(j.critic, 3);
  assert.equal(j.replans, 0);
});
test("real marble job 1 matches JOB2-MARBLE.md where its log carries the figure", { skip: !real && "no site/ with the marble jobs" }, () => {
  const j = readJob(path.join(site, "marble-run-three-marbles-20261110-1", "job.jsonl"));
  assert.equal(Math.round(j.runMs / 1000) - (14 * 60 + 22) <= 1, true, "started to done is 14 min 22 s in the report");
  assert.equal(j.editRuns, 3);
  assert.equal(j.tokensIn, 2682580);
  assert.equal(j.tokensOut, 98790);
  assert.equal(j.tokensCacheRead, null, "job 1 predates tokensCacheRead: the log cannot give the report's 2,457,191");
});

// WP-09-01: running time, landing, waste, end stage and models, read from the log alone.
const ev = (h, m, e) => ({ ...e, ts: `${String(h).padStart(2, "0")}:${String(m).padStart(2, "0")}` });
function jobAt(events) {
  // minute-resolution variant of job(): ts "HH:MM" -> 2026-01-01THH:MM:00.000Z
  const dir = mkTmp("tl-ledger-");
  const d = path.join(dir, "job-a");
  fs.mkdirSync(d, { recursive: true });
  const lines = events.map((e, i) => JSON.stringify({ v: 1, seq: i + 1, job: "job-a", ...e, ts: `2026-01-01T${e.ts ?? "10:00"}:00.000Z` }));
  fs.writeFileSync(path.join(d, "job.jsonl"), lines.join("\n") + "\n");
  return { dir, job: d, file: path.join(d, "job.jsonl") };
}

test("runningMs sums running spans: a paused night with a comment after it is not running time", () => {
  const { file } = jobAt([
    ev(10, 0, { type: "job_created" }),
    ev(10, 3, { type: "job_state", state: "running", reason: "started" }),
    ev(10, 50, { type: "job_state", state: "paused", reason: "quality" }),
    ev(19, 50, { type: "comment", milestone: "greybox", text: "accept", by: "person" }),
  ]);
  const j = readJob(file);
  assert.equal(j.runningMs, 47 * 60000, "running 10:03 to the pause at 10:50");
  assert.equal(j.designMs, 3 * 60000);
  assert.ok(j.runMs > 9 * 3600000, "the old figure stays as it was (last event minus first running)");
  assert.equal(j.endStage, "design", "no brief_set in this log");
});

test("an open running span ends at the last event that is not a comment or an answer", () => {
  const { file } = jobAt([
    ev(10, 0, { type: "job_created" }),
    ev(10, 0, { type: "job_state", state: "running" }),
    ev(10, 20, { type: "job_state", state: "paused", reason: "waiting for answers: a" }),
    ev(11, 0, { type: "answer", package: "a", text: "x", by: "person" }),
    ev(11, 0, { type: "job_state", state: "running", reason: "resumed (was paused)" }),
    ev(11, 30, { type: "verify", package: "a", round: 1, level: "V1", verb: "lint", ok: true, report: "reports/a.json", exitCode: 0 }),
    ev(13, 0, { type: "comment", text: "late", by: "person" }),
  ]);
  assert.equal(readJob(file).runningMs, 50 * 60000);
});

const brun = (pkg, round, t) => ({ type: "builder_run", mode: pkg ? "edit" : "generate", model: pkg ? "claude-sonnet-5-5" : "claude-opus-5-5", tokensIn: t, tokensOut: 0, tokensCacheRead: 0, ...(pkg ? { package: pkg, round } : {}) });

test("landed, first land, waste, revise and thrown are read from promotions, merges, queues and milestones", () => {
  const { file } = jobAt([
    ev(10, 0, { type: "job_created" }),
    ev(10, 1, { type: "brief_set" }),
    ev(10, 2, brun(null, 0, 100)),                                  // job level (design)
    ev(10, 5, { type: "plan_set" }),
    ev(10, 10, { type: "job_state", state: "running", reason: "started" }),
    ev(10, 10, { type: "package_state", package: "a", state: "queued", round: 1 }),
    ev(10, 20, brun("a", 1, 1000)),                                 // merged
    ev(10, 21, { type: "merge", package: "a", files: ["x.gd"] }),
    ev(10, 22, { type: "package_state", package: "b", state: "queued", round: 1 }),
    ev(10, 30, brun("b", 1, 2000)),                                 // never merged: b runs again before a merge
    ev(10, 31, { type: "package_state", package: "b", state: "queued", round: 2, detail: "retry requested" }),
    ev(10, 40, brun("b", 2, 3000)),                                 // merged (an empty merge does not count, the later one does)
    ev(10, 41, { type: "merge", package: "b", files: [] }),
    ev(10, 42, { type: "merge", package: "b", files: ["y.gd"] }),
    ev(10, 50, { type: "milestone", milestone: "blockout", captures: [], summary: "s" }),
    ev(10, 55, { type: "promoted", packId: "game.x", version: "0.1.0", dest: "promoted/game.x" }),
    ev(11, 0, { type: "package_state", package: "a", state: "queued", round: 2, detail: "critic (V5) NOT ok, revise round 1 of 2 (milestone greybox): x" }),
    ev(11, 10, brun("a", 2, 4000)),                                 // revise, merged, thrown away
    ev(11, 11, { type: "merge", package: "a", files: ["x.gd"] }),
    ev(11, 15, { type: "milestone", milestone: "greybox", captures: [], summary: "s", round: 2, kept: "previous" }),
    ev(11, 25, { type: "promoted", packId: "game.x", version: "0.2.0", dest: "promoted/game.x" }),
    ev(11, 30, { type: "job_state", state: "done", reason: "pack verified V0 to V4 and promoted" }),
  ]);
  const j = readJob(file);
  assert.equal(j.landed, 2);
  assert.deepEqual(j.versions, ["0.1.0", "0.2.0"]);
  assert.equal(j.runningMs, 80 * 60000);
  assert.equal(j.firstLandMs, 45 * 60000, "running time from 10:10 to the first promotion at 10:55");
  assert.equal(j.firstLandWeighted, 100 + 1000 + 2000 + 3000, "every builder run before the first promotion, job level too");
  assert.equal(j.changeMsMedian, 30 * 60000);
  assert.equal(j.changeWeightedMedian, 4000);
  assert.equal(j.builderRuns, 4);
  assert.equal(j.builderWeighted, 10000);
  assert.equal(j.jobRuns, 1);
  assert.equal(j.jobLevelWeighted, 100);
  assert.equal(j.wasteWeighted, 2000);
  assert.equal(j.reviseWeighted, 4000);
  assert.equal(j.thrownWeighted, 4000);
  assert.equal(j.endStage, "done");
  assert.deepEqual(j.models, { package: ["claude-sonnet-5-5"], job: ["claude-opus-5-5"] });
  assert.equal(j.machine, 0);
});

test("a job whose builder runs carry no cache figure has no weighted shares, never a guess", () => {
  const { file } = jobAt([
    ev(10, 0, { type: "job_created" }),
    ev(10, 1, { type: "job_state", state: "running" }),
    ev(10, 2, { type: "builder_run", mode: "edit", package: "a", round: 1, tokensIn: 10, tokensOut: 1 }),
  ]);
  const j = readJob(file);
  assert.equal(j.builderWeighted, null);
  assert.equal(j.wasteWeighted, null);
  assert.equal(j.reviseWeighted, null);
  assert.equal(j.landed, 0);
  assert.equal(j.firstLandMs, null, "no promotion, no first-land figure");
  assert.equal(j.firstLandWeighted, null);
  assert.equal(j.endStage, "design", "no brief_set");
});

test("end stage follows the last pause or failure, machine faults are counted from causes and verdict flags", () => {
  const stage = (reason, state = "paused") => readJob(jobAt([
    ev(10, 0, { type: "job_created" }), ev(10, 0, { type: "brief_set" }), ev(10, 0, { type: "plan_set" }),
    ev(10, 0, { type: "job_state", state: "running" }), ev(10, 5, { type: "job_state", state, reason }),
  ]).file).endStage;
  assert.equal(stage("quality"), "look");
  assert.equal(stage("phase"), "phase");
  assert.equal(stage("final verification failed at bot (V4): x", "failed"), "final");
  assert.equal(stage("the hand check of a failed", "paused"), "hands");
  assert.equal(stage("promotion refused: y", "failed"), "promotion");
  assert.equal(stage("waiting for answers: a"), "build");
  assert.equal(readJob(jobAt([ev(10, 0, { type: "job_created" }), ev(10, 0, { type: "brief_set" }), ev(10, 1, { type: "job_state", state: "failed", reason: "planner" })]).file).endStage, "plan");

  const { job, file } = jobAt([
    ev(10, 0, { type: "job_created" }),
    ev(10, 0, { type: "job_state", state: "running" }),
    ev(10, 1, { type: "package_state", package: "a", state: "blocked", round: 1, cause: "machine_busy" }),
    ev(10, 2, { type: "verify", package: "a", round: 1, level: "V4", verb: "bot", ok: false, report: "reports/a-r1-bot-s4.json", exitCode: 1 }),
    ev(10, 3, { type: "verify", package: "a", round: 1, level: "V4", verb: "bot", ok: false, report: "reports/a-r1-bot-s5.json", exitCode: 1 }),
    ev(10, 4, { type: "verify", package: "a", round: 1, level: "V4", verb: "bot", ok: false, report: "reports/a-r1-bot-s6.json", exitCode: 1 }),
  ]);
  fs.mkdirSync(path.join(job, "reports"));
  fs.writeFileSync(path.join(job, "reports", "a-r1-bot-s4.verdict.json"), JSON.stringify({ flags: ["runner_timeout"] }));
  fs.writeFileSync(path.join(job, "reports", "a-r1-bot-s5.verdict.json"), JSON.stringify({ flags: ["bot_failed"] }));
  assert.equal(readJob(file).machine, 2, "the machine_busy cause and the runner_timeout verdict; a plain failure and a missing verdict are not machine faults");
});

test("readCritic sums the critic's looks per rubric item", () => {
  const { dir, job } = jobAt([ev(10, 0, { type: "job_created" })]);
  fs.mkdirSync(path.join(job, "reports"));
  const look = (n, ok, scores) => fs.writeFileSync(path.join(job, "reports", `critic-blockout-s${n}.json`), JSON.stringify({ schema: "tl.foreman.critique/1", ok, scores }));
  look(1, false, { slop: 0, feel: 0.5 });
  look(2, true, { slop: 1, feel: 0.7 });
  fs.writeFileSync(path.join(job, "reports", "critic-a1-s3.json"), JSON.stringify({ schema: "tl.foreman.transcript/1", result: {} }));
  const c = readCritic(dir);
  assert.equal(c.looks, 2);
  assert.equal(c.ok, 1);
  assert.deepEqual(c.items.slop, { count: 2, under: 1, mean: 0.5 });
  assert.deepEqual(c.items.feel, { count: 2, under: 1, mean: 0.6 });
});

test("a run with no token figure at all is left out of the weighted sums and counted, not read as zero cost", () => {
  const { file } = jobAt([
    ev(10, 0, { type: "job_created" }),
    ev(10, 1, { type: "job_state", state: "running" }),
    ev(10, 2, { type: "builder_run", mode: "edit", package: "a", round: 1, outcome: "refused", durationMs: 0 }),
    ev(10, 3, brun("a", 1, 500)),
    ev(10, 4, { type: "builder_run", mode: "generate", outcome: "timeout", durationMs: 600000 }),
  ]);
  const j = readJob(file);
  assert.equal(j.builderWeighted, 500);
  assert.equal(j.jobLevelWeighted, 0);
  assert.equal(j.unmeasuredRuns, 2);
});

// The plan's own figures (docs/plans/week-2026-12-01/09-foreman-pipeline.md, F11 and WP-09-01), on the real site.
const colosseum = site && fs.existsSync(path.join(site, "fight-colosseum-20261122-1", "job.jsonl"));
test("real fight-colosseum-20261122-1 ran 46 to 47 minutes, not the 546 of last-event-minus-start", { skip: !colosseum && "no site/ with the colosseum jobs" }, () => {
  const j = readJob(path.join(site, "fight-colosseum-20261122-1", "job.jsonl"));
  assert.ok(j.runningMs >= 46 * 60000 && j.runningMs <= 47 * 60000, `runningMs ${j.runningMs}`);
  assert.ok(j.runMs > 500 * 60000);
  assert.equal(j.endStage, "look");
  assert.equal(j.landed, 0);
});
