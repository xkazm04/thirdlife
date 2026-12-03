// WP-09-10 (night of 2 Dec, plan 09 F8): a job that outruns its estimate pauses for the person. Off by default: no
// flag, no cap (decision 5: the numbers are the owner's). Red on main 3ec943ff: with a cap of 1000 the job ran through.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import { cleanup, foremanFor, readEvents, tempJob } from "./helpers.js";
import type { JobEvent } from "../events.js";
import { SPEND_PAUSE, spendCap, spendStop, spendWindow, spentSince } from "../budget.js";
import { explain, explainText } from "../explain.js";
import { foldEvents } from "../joblog.js";
import { parseArgs } from "../cli_args.js";
import { spendFlags } from "../cli_run.js";

after(cleanup);

const builderRuns = (evs: JobEvent[]): number => evs.filter((e) => e.type === "builder_run").length;

test("spend 1: --spend-cap 1000 pauses after the builder run that crossed it; a resume opens a fresh window; without a cap the job ends done", async () => {
  const job = tempJob("spend-cap");
  const s = await foremanFor(job, { promoteTo: "job", spendCap: 1000 }).foreman.run();
  assert.equal(s.jobState?.state, "paused", JSON.stringify(s.jobState));
  assert.match(s.jobState?.reason ?? "", /^spend: \d+ weighted tokens since the (brief was approved \(event \d+\)|job began), cap 1000; the estimate was [^.]+\. Continue with: foreman resume paddle-court-20261110-1$/);
  const evs = readEvents(job.jobDir);
  assert.equal(builderRuns(evs), 1, "no new builder started once the cap was crossed (parallel 1: the run that crossed it was the only one)");
  // A resume with the same cap: the window starts at the resume, so one more builder run happens before the next pause.
  const again = await foremanFor(job, { promoteTo: "job", spendCap: 1000 }).foreman.run();
  assert.equal(again.jobState?.state, "paused");
  const evs2 = readEvents(job.jobDir);
  assert.equal(builderRuns(evs2), 2);
  assert.match(again.jobState?.reason ?? "", /since the resume of event \d+ after a spend pause/);
  // A resume without the flag: no cap, the job runs to its end.
  const done = await foremanFor(job, { promoteTo: "job" }).foreman.run();
  assert.equal(done.jobState?.state, "done", done.jobState?.reason);
});

test("spend 2: no flag, no cap: nothing moves; the window starts, the cap holds and the factor reads the estimate", () => {
  const job = tempJob("spend-pure");
  const evs = readEvents(job.jobDir);
  const s = foldEvents("j", evs);
  assert.equal(spendStop(s, evs, {}), undefined);
  assert.equal(spendCap(s, {}), undefined);
  assert.equal(spendCap(s, { spendCap: 5 }), 5);
  if (s.estimate?.tokens !== undefined) assert.equal(spendCap(s, { spendFactor: 2 }), Math.round(2 * s.estimate.tokens));
  assert.equal(spendCap({ ...s, promotions: [{ packId: "x", version: "0.1.0", dest: "d" }] } as typeof s, { spendCap: 5 }), undefined, "after a promotion only --change-cap holds");
  const run = (seq: number, t: number): JobEvent => ({ v: 1, seq, ts: "t", job: "j", type: "builder_run", adapter: "fake", mode: "edit", outcome: "ok", tokensIn: t, tokensOut: 0 } as unknown as JobEvent);
  const log = [...evs, run(10, 500), { v: 1, seq: 11, ts: "t", job: "j", type: "job_state", state: "paused", reason: `${SPEND_PAUSE} x` } as unknown as JobEvent, { v: 1, seq: 12, ts: "t", job: "j", type: "job_state", state: "running", reason: "resumed (was paused)" } as unknown as JobEvent, run(13, 300)];
  assert.match(spendWindow(log).what, /^the resume of event 12 after a spend pause$/);
  assert.equal(spentSince(log, spendWindow(log).at), 300);
  const quality = [...log.slice(0, -1), { v: 1, seq: 13, ts: "t", job: "j", type: "job_state", state: "paused", reason: "quality" } as unknown as JobEvent, { v: 1, seq: 14, ts: "t", job: "j", type: "job_state", state: "running", reason: "resumed (was paused)" } as unknown as JobEvent];
  assert.match(spendWindow(quality).what, /event 12/, "a resume after a quality hold is not a spend decision");
});

test("spend 3: the flags parse, refuse zero, and explain says the window against the cap", () => {
  assert.deepEqual(spendFlags(parseArgs(["run", "j", "--spend-cap", "6000000", "--change-cap", "2000000"])), { spendCap: 6000000, changeCap: 2000000 });
  assert.deepEqual(spendFlags(parseArgs(["run", "j"])), {});
  assert.throws(() => spendFlags(parseArgs(["run", "j", "--spend-factor", "0"])), /--spend-factor must be a number above 0/);
  const job = tempJob("spend-explain");
  const evs = readEvents(job.jobDir);
  const s = foldEvents("paddle-court-20261110-1", evs);
  const text = explainText({ ...explain(s, evs, { alive: false }), spend: { spent: 12, cap: 1000, since: "the brief was approved (event 3)" } });
  assert.match(text, /^cost {5}weighted \d+[^\n]*spend 12 of cap 1000 since the brief was approved \(event 3\)$/m);
  assert.doesNotMatch(explainText(explain(s, evs, { alive: false })), /spend \d+ of cap/, "no cap, no figure");
});
