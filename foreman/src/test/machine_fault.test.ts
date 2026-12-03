// WP-09-08 (night of 2 Dec, plan 09 F7): a machine fault is never a builder's failure. A runner the Foreman killed on
// its own time limit (or could not start) is tried once more on a quiet machine with twice the limit, then either
// decides, ends inconclusive (busy machine: nothing to a builder, no round spent), or, on a quiet machine whose
// reference pack passed, goes to the builder as a real hang naming both runs. On main 3ec943ff (1) to (3) and (5)
// failed: a runner_timeout went to the builder as an ordinary failure, and an inconclusive hand seed failed the job.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { cleanup, fastVerifier, foremanFor, readEvents, tempDir, tempJob, type TempJob } from "./helpers.js";
import type { FakeBuilder } from "../builder/fake.js";
import type { JobEvent } from "../events.js";
import { FOREMAN_NOTE, MACHINE_BUSY } from "../foreman.js";
import { machineFault } from "../machine.js";
import { measureMachine } from "../verifyloop.js";
import { runHandChecks } from "../handcheck.js";
import type { ForemanHost } from "../host.js";
import type { GateHost } from "../p10gate.js";
import type { VerifyResult } from "../verifier.js";
import { REPO_ROOT } from "../paths.js";

after(cleanup);

const ofType = <T extends JobEvent["type"]>(evs: JobEvent[], type: T): Extract<JobEvent, { type: T }>[] => evs.filter((e) => e.type === type) as Extract<JobEvent, { type: T }>[];
const states = (evs: JobEvent[], pkg: string): string[] => ofType(evs, "package_state").filter((e) => e.package === pkg).map((e) => `${e.state}${e.round}`);
const promptsOf = (b: FakeBuilder, pkg: string): string[] => b.calls.filter((c) => c.req.meta?.role === "builder" && c.req.meta?.package === pkg).map((c) => c.req.prompt);
const runsOf = (evs: JobEvent[], pkg: string): number => ofType(evs, "builder_run").filter((e) => e.package === pkg).length;

function withReferencePack(job: TempJob): void {
  const dir = path.join(job.engineDir, "kernel", "examples", "pack_min");
  fs.mkdirSync(path.join(dir, "scripts"), { recursive: true });
  fs.mkdirSync(path.join(dir, "tests"), { recursive: true });
  fs.writeFileSync(path.join(dir, "pack.json"), JSON.stringify({ id: "example.pack_min", version: "0.1.0", kernelApi: "0.1", title: "Minimal pack", capabilities: ["physics"], entry: "scripts/main.gd", assets: [], tests: ["tests/bot_roll.gd"] }));
  fs.writeFileSync(path.join(dir, "scripts", "main.gd"), "extends Node\n");
  fs.writeFileSync(path.join(dir, "tests", "bot_roll.gd"), "extends Node\n");
}

test("fault 0: machineFault names the Foreman's own clock and a failed start, never a missing report alone", () => {
  const vr = (flags: string[]): VerifyResult => ({ flags, ok: false } as unknown as VerifyResult);
  assert.equal(machineFault(vr(["runner_timeout"])), "timeout");
  assert.equal(machineFault({ ...vr(["spawn_error"]), summary: "the runner could not be started: spawn EAGAIN" }), "spawn");
  assert.equal(machineFault({ ...vr(["spawn_error"]), summary: "the runner could not be started: spawn x.exe ENOENT" }), undefined, "a runner that does not exist is a setup fault, said at once");
  assert.equal(machineFault(vr(["report_missing", "stdout_not_json"])), undefined, "a crashed pack looks like that");
});

test("fault 1: one hang, then a pass on a quiet machine: the package is promoted in round 1 with one builder run", async () => {
  const job = tempJob("fault-once");
  const { foreman, builder } = foremanFor(job, { promoteTo: "job", verifier: fastVerifier(job.engineDir, { FAKE_RUNNER_HANGS: "1" }), sleep: async () => {} });
  const s = await foreman.run();
  assert.equal(s.jobState?.state, "done", JSON.stringify(s.jobState));
  const evs = readEvents(job.jobDir);
  assert.deepEqual(states(evs, "core"), ["queued1", "running1", "verifying1", "promoted1"]);
  assert.equal(runsOf(evs, "core"), 1);
  assert.equal(promptsOf(builder, "core").length, 1);
  const note = ofType(evs, "note").find((n) => n.text.startsWith(`${FOREMAN_NOTE}${MACHINE_BUSY}`));
  assert.match(note?.text ?? "", /^\[foreman\] inconclusive: machine busy\. lint on the workspace of core was stopped by the Foreman's own time limit after 300 ms \[reports\/core-r1-lint-s\d+\.(verdict\.)?json\]; the engine's watchdog did not stop it, so this is no verdict about the pack/);
  const lint = ofType(evs, "verify").filter((e) => e.package === "core" && e.verb === "lint");
  assert.deepEqual(lint.map((e) => [e.ok, /-quiet-s\d+/.test(e.report)]), [[false, false], [true, true]], "the second run, on a quiet machine, decides");
});

test("fault 2: hangs on both tries and the machine is busy: core is blocked machine_busy, the job pauses, one builder run", async () => {
  const job = tempJob("fault-busy");
  const { foreman, builder } = foremanFor(job, { promoteTo: "job", verifier: fastVerifier(job.engineDir, { FAKE_RUNNER_HANGS: "2" }), sleep: async () => {}, machineLoad: async () => 99, quietWaitMs: 0 });
  const s = await foreman.run();
  assert.equal(s.jobState?.state, "paused", JSON.stringify(s.jobState));
  assert.match(s.jobState?.reason ?? "", /machine busy/);
  const evs = readEvents(job.jobDir);
  const blocked = ofType(evs, "package_state").find((e) => e.package === "core" && e.state === "blocked");
  assert.equal(blocked?.cause, "machine_busy");
  assert.match(blocked?.detail ?? "", /lint on the workspace of core was stopped by the Foreman's own time limit after 600 ms again \[[^\]]+\], and the machine is busy \(the machine's processor was at 99 %/);
  assert.equal(runsOf(evs, "core"), 1);
  assert.equal(promptsOf(builder, "core").length, 1, "nothing went to a builder");
});

test("fault 3: hangs twice on a quiet machine whose reference pack passed: a real hang, and the next prompt names both runs", async () => {
  const job = tempJob("fault-real");
  withReferencePack(job);
  const { foreman, builder } = foremanFor(job, { promoteTo: "job", verifier: fastVerifier(job.engineDir, { FAKE_RUNNER_HANGS: "2" }), sleep: async () => {}, machineLoad: async () => 5 });
  const s = await foreman.run();
  assert.equal(s.jobState?.state, "done", JSON.stringify(s.jobState));
  const prompts = promptsOf(builder, "core");
  assert.equal(prompts.length, 2, "the hang went to the builder: one more round");
  assert.match(prompts[1] ?? "", /The Foreman measured the machine before reporting this: machine not shown busy: lint on the workspace of core did not finish within 300 ms, then 600 ms: twice, on a quiet machine \(reference pack passed: reports\/reference-smoke-for-lint-core-s\d+\.json; both runs: reports\/core-r1-lint-s\d+\.(verdict\.)?json, reports\/core-r1-lint-quiet-s\d+\.(verdict\.)?json\)\. A real hang/);
});

test("fault 4: two packages measuring the machine at once leave two reference reports", async () => {
  const job = tempJob("fault-two");
  withReferencePack(job);
  const verifier = fastVerifier(job.engineDir);
  const dir = tempDir("fault-two-reports");
  const h = { o: { verifier, machineLoad: async () => 5 }, reportPath: (stem: string) => path.join(dir, "reports", `${stem}-s7.json`), rel: (abs: string) => path.relative(dir, abs).split(path.sep).join("/") } as unknown as ForemanHost;
  const [a, b] = await Promise.all([measureMachine(h, "smoke", "court"), measureMachine(h, "smoke", "paddle_ai")]);
  assert.deepEqual([a?.report, b?.report], ["reports/reference-smoke-for-smoke-court-s7.json", "reports/reference-smoke-for-smoke-paddle_ai-s7.json"]);
  assert.equal(fs.readdirSync(path.join(dir, "reports")).filter((n) => /^reference-.*-s7\.json$/.test(n)).length, 2);
});

test("fault 5: a hand seed whose run was inconclusive is replaced by the next seed; one that stays without a verdict makes the check inconclusive, not failed", async () => {
  const dir = tempDir("fault-hands");
  fs.mkdirSync(path.join(dir, "ref", "cards"), { recursive: true });
  fs.mkdirSync(path.join(dir, "reports"));
  const card = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "engine", "cards", "knock_down.json"), "utf8")) as Record<string, unknown>;
  card["hands"] = { seeds: 4, checks: [{ hand: "perfect", wins_min: 3, measured: "test" }] };
  fs.writeFileSync(path.join(dir, "ref", "cards", "knock_down.json"), JSON.stringify(card));
  const pack = path.join(dir, "pack");
  fs.mkdirSync(pack);
  fs.writeFileSync(path.join(pack, "pack.json"), JSON.stringify({ id: "game.x", version: "0.1.0", tests: ["tests/bot_hand_perfect.gd"] }));
  const won = { ok: true, flags: [], report: { bot: { done: true, result: { won: true } } } };
  const host = (inconclusiveSeeds: (seed: number) => boolean): GateHost => ({
    s: { card: "card.knock_down", plan: [] }, dir: (...p: string[]) => path.join(dir, ...p),
    verifyLogged: async (a: { args: string[] }) => {
      const seed = Number(/--seed=(\d+)/.exec(a.args.join(" "))?.[1]);
      return inconclusiveSeeds(seed) ? { ok: false, flags: ["runner_timeout"], inconclusive: "inconclusive: machine busy. x" } : won;
    },
  }) as unknown as GateHost;
  const once = await runHandChecks(host((seed) => seed === 2), pack);
  assert.equal(once.failure, "");
  assert.equal(once.inconclusive, undefined);
  assert.deepEqual([once.rows[0]?.completed, once.rows[0]?.wins], [4, 4], "seed 5 stood in for seed 2");
  const always = await runHandChecks(host((seed) => seed >= 2), pack);
  assert.equal(always.failure, "", "no verdict is not a failure");
  assert.match(always.inconclusive ?? "", /^inconclusive: machine busy/);
});
