// WP-09-02 (plan 09): `run` and `resume` (moved from cli.ts unchanged).
import fs from "node:fs";
import path from "node:path";
import { type JobEvent } from "./events.js";
import { JobLog } from "./joblog.js";
import { Foreman } from "./foreman.js";
import { isEmptyReference, referenceOf } from "./reference.js";
import { LEDGER_FILE, ledgerSpawn, reapOrphans } from "./orphans.js";
import { toPosix } from "./paths.js";
import { buildLine } from "./buildstamp.js";
import { lockHolder } from "./requests.js";
import { eventLine, statusTable } from "./status.js";
import { UsageError, num, str, type Args } from "./cli_args.js";
import { jobDirOf, makeBuilder, makeVerifier, parseBudget } from "./cli_common.js";
import { readJobConfig } from "./jobconfig.js";

/** `run` and `resume` (and the second half of `change`): runs the job in <job> to its end with the given options. */
export async function runJob(a: Args, out: (s: string) => void): Promise<number> {
    const jobDir = jobDirOf(a);
    const quiet = a.flags["quiet"] === true;
    if (!quiet) out(`foreman  build ${buildLine()}`);
    // Children of a Foreman that was killed hard may still be running in this job's workspaces: end them first.
    // (Only when no other Foreman holds the job: JobLog.open refuses that case a moment later anyway.)
    const ledger = path.join(jobDir, LEDGER_FILE);
    if (!lockHolder(jobDir).alive) {
      const reaped = reapOrphans(ledger);
      if (!quiet && reaped.killed.length > 0) out(`orphans  killed ${reaped.killed.length} process(es) left by a previous Foreman: ${reaped.killed.join(", ")}`);
    }
    const spawnDoor = ledgerSpawn(ledger);
    const builder = makeBuilder(a, jobDir, "fake", spawnDoor);
    const verifier = makeVerifier(a, spawnDoor, readJobConfig(jobDir));
    const budget = parseBudget(str(a, "budget"));
    const playingFile = process.env["TL_PLAYING_FILE"];
    if (!quiet) {
      out(`runner   ${toPosix(verifier.location.exe)} ${verifier.location.preArgs.map(toPosix).join(" ")}`.trimEnd());
      out(`engine   ${toPosix(verifier.location.engineDir)}`);
      out(`adapter  ${builder.name}`);
    }
    const parallel = num(a, "parallel");
    const roundLimit = num(a, "round-limit");
    const timeoutMs = num(a, "timeout-ms");
    const model = str(a, "model");
    const maxReplans = num(a, "max-replans");
    const maxPackages = num(a, "max-packages");
    const plannerModel = str(a, "planner-model");
    const plannerTimeoutMs = num(a, "planner-timeout-ms");
    const criticModel = str(a, "critic-model");
    const captureRes = str(a, "capture-res");
    const promoteTo = str(a, "promote-to") ?? "job";
    if (promoteTo !== "job" && promoteTo !== "engine") throw new UsageError(`--promote-to takes "job" (default: <job>/promoted/<pack id>/) or "engine" (<engine>/packs/<pack id>/), got "${promoteTo}"`);
    const reference = a.flags["no-reference"] === true ? {} : referenceOf(verifier.location.engineDir);
    const packTests = str(a, "pack-tests");
    if (packTests !== undefined && !["after_change", "always", "never"].includes(packTests)) throw new UsageError(`--pack-tests takes after_change (default), always or never, got "${packTests}"`);
    const foreman = new Foreman({
      jobDir,
      builder,
      verifier,
      ...(parallel !== undefined ? { parallel: Math.max(1, Math.floor(parallel)) } : {}),
      ...(roundLimit !== undefined ? { roundLimit: Math.max(1, Math.floor(roundLimit)) } : {}),
      ...(timeoutMs !== undefined ? { builderTimeoutMs: timeoutMs } : {}),
      ...(model ? { model } : {}),
      ...(budget ? { budget } : {}),
      ...spendFlags(a), // WP-09-10: --spend-cap, --spend-factor, --change-cap (off unless given)
      ...(maxReplans !== undefined ? { maxReplans: Math.max(0, Math.floor(maxReplans)) } : {}),
      ...(maxPackages !== undefined ? { maxPackages: Math.max(1, Math.floor(maxPackages)) } : {}),
      ...(plannerModel ? { plannerModel } : {}),
      ...(plannerTimeoutMs !== undefined ? { plannerTimeoutMs } : {}),
      ...(criticModel ? { criticModel } : {}),
      ...(captureRes ? { captureRes } : {}),
      ...(!isEmptyReference(reference) ? { reference } : {}),
      critic: a.flags["no-critic"] !== true,
      kitGate: a.flags["no-kit-gate"] !== true,
      ...(num(a, "clock-retries") !== undefined ? { clockRetries: Math.max(0, Math.floor(num(a, "clock-retries") as number)) } : {}),
      ...(num(a, "clock-pause-ms") !== undefined ? { clockPausesMs: [1, 2, 4].map((k) => Math.max(0, Math.floor(num(a, "clock-pause-ms") as number)) * k) } : {}),
      ...(num(a, "reference-busy-tick-ms") !== undefined ? { referenceBusyTickMs: num(a, "reference-busy-tick-ms") as number } : {}),
      ...(num(a, "reference-busy-p99-ms") !== undefined ? { referenceBusyP99Ms: num(a, "reference-busy-p99-ms") as number } : {}),
      ...(str(a, "reference-pack") !== undefined ? { referencePack: path.resolve(str(a, "reference-pack") as string) } : {}),
      ...(packTests !== undefined ? { packTests: packTests as "after_change" | "always" | "never" } : {}),
      ...(num(a, "final-rounds") !== undefined ? { finalRounds: Math.max(0, Math.floor(num(a, "final-rounds") as number)) } : {}),
      ...(num(a, "inbox-poll-ms") !== undefined ? { inboxPollMs: Math.max(20, Math.floor(num(a, "inbox-poll-ms") as number)) } : {}),
      promote: a.flags["no-promote"] !== true,
      promoteTo,
      retryFailed: a.flags["retry-failed"] === true,
      isPlaying: () => (playingFile ? fs.existsSync(playingFile) : false),
      ...(quiet ? {} : { onEvent: (ev: JobEvent) => out(eventLine(ev)) }),
    });
    const state = await foreman.run();
    if (!quiet) out("\n" + statusTable(state));
    return state.jobState?.state === "done" ? 0 : state.jobState?.state === "paused" ? 3 : 1;
}

/** WP-09-10: the spend caps a command line sets (none by default; decision 5 is the owner's). */
export function spendFlags(a: Args): { spendCap?: number; spendFactor?: number; changeCap?: number } {
  const pos = (name: string): number | undefined => {
    const v = num(a, name);
    if (v !== undefined && !(v > 0)) throw new UsageError(`--${name} must be a number above 0`);
    return v;
  };
  const spendCap = pos("spend-cap"), spendFactor = pos("spend-factor"), changeCap = pos("change-cap");
  return { ...(spendCap !== undefined ? { spendCap } : {}), ...(spendFactor !== undefined ? { spendFactor } : {}), ...(changeCap !== undefined ? { changeCap } : {}) };
}
