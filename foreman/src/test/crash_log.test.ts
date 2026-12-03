// WP-09-07 (night of 2 Dec, plan 09 F13, F11): a Foreman error is in the log, and a killed builder run is counted.
// (a) failed on main 3ec943ff (the last job_state stayed "running"); (b) failed too (tokensIn was undefined).
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { cleanup, foremanFor, readEvents, tempJob, fastVerifier } from "./helpers.js";
import { ClaudeCliBuilder } from "../builder/claude-cli.js";
import { PKG_ROOT } from "../paths.js";
import type { JobEvent } from "../events.js";

after(cleanup);

const lastState = (jobDir: string): Extract<JobEvent, { type: "job_state" }> | undefined => readEvents(jobDir).filter((e): e is Extract<JobEvent, { type: "job_state" }> => e.type === "job_state").at(-1);

test("crash (a): a verifier that throws a plain Error on its second call leaves the job paused with the reason and the stack file", async () => {
  const job = tempJob("crash-a");
  const verifier = fastVerifier(job.engineDir);
  const real = verifier.run.bind(verifier);
  let calls = 0;
  verifier.run = async (req) => {
    calls += 1;
    if (calls === 2) throw new Error("boom: a workspace file did not parse\n  at the second check");
    return real(req);
  };
  const { foreman } = foremanFor(job, { verifier });
  await assert.rejects(foreman.run(), /boom: a workspace file did not parse/, "the error still ends the process (exit 2)");
  const st = lastState(job.jobDir);
  assert.equal(st?.state, "paused");
  assert.match(st?.reason ?? "", /^foreman error: boom: a workspace file did not parse at the second check; see reports\/foreman-error-s(\d+)\.txt; continue with: foreman resume paddle-court-20261110-1$/);
  const file = /see (reports\/foreman-error-s\d+\.txt)/.exec(st?.reason ?? "")?.[1] as string;
  assert.match(fs.readFileSync(path.join(job.jobDir, file), "utf8"), /^Error: boom: a workspace file did not parse[^]*at /, "the stack is in the file");
  assert.equal(Number(/-s(\d+)\.txt/.exec(file)?.[1]), st?.seq, "named by the seq of the event that names it");
  assert.equal(fs.existsSync(path.join(job.jobDir, "foreman.lock")), false, "the lock is released");
  // The work so far stands: a resume goes on and the job ends done.
  const again = await foremanFor(job).foreman.run();
  assert.equal(again.jobState?.state, "done", again.jobState?.reason);
});

test("crash (a'): a refusal before this run wrote job_state running (a job with no plan) changes nothing in the log", async () => {
  const job = tempJob("crash-refuse");
  const file = path.join(job.jobDir, "job.jsonl");
  fs.writeFileSync(file, fs.readFileSync(file, "utf8").split("\n").filter((l) => l !== "" && !l.includes('"plan_set"')).join("\n") + "\n");
  const before = fs.readFileSync(file);
  await assert.rejects(foremanFor(job).foreman.run(), /has no plan_set yet/);
  assert.deepEqual(fs.readFileSync(file), before, "not one line written");
  const reports = path.join(job.jobDir, "reports");
  assert.deepEqual(fs.existsSync(reports) ? fs.readdirSync(reports).filter((n) => n.startsWith("foreman-error")) : [], []);
});

test("crash (b): a builder run killed on its time limit counts the tokens of its assistant events", () => {
  const b = new ClaudeCliBuilder({ bin: process.execPath, env: {} });
  const stdout = fs.readFileSync(path.join(PKG_ROOT, "fixtures", "envelopes", "claude-cli-2.1.330-edit-killed.ndjson"), "utf8");
  const r = b.normalize({ exitCode: undefined, stdout, stderr: "", timedOut: true, outputCapped: false, durationMs: 1000 }, [], "", { prompt: "p", mode: "edit", cwd: "", timeoutMs: 1000 }, 1000);
  assert.equal(r.outcome, "timeout");
  assert.equal(r.ok, false);
  // five distinct messages, the last usage of each (12 assistant events of a real 2.1.330 stream, cut before its result)
  assert.equal(r.tokensIn, 289642);
  assert.equal(r.tokensCacheRead, 210744);
  assert.equal(r.tokensOut, 81, "a lower bound");
  assert.ok((r.tokensIn ?? 0) > 0);
});
