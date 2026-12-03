// WP-09-02 (plan 09): how a check runs, is run again and is judged against the machine (moved from foreman.ts; the
// Foreman keeps the starved counters and hands them through the host).
import fs from "node:fs";
import path from "node:path";
import { type Acceptance } from "./events.js";
import { NEVER_STARTED, type VerifyResult } from "./verifier.js";
import { toPosix } from "./paths.js";
import { MANIFEST_FILE } from "./manifest.js";
import { longerMatch } from "./tofugate.js";
import { isFakeRunner } from "./verbs.js";
import { STARVED, isStarved, starvedStalls } from "./p10.js";
import { machineFault, MACHINE_BUSY, NOT_LOAD, PACK_STALL, classifyStalls, clockDetail, cpuLoad, diedSilently, frameFigures, medianOverHalfBudget, restsOnAClock, waitForQuiet, type Verified } from "./machine.js";
import { FOREMAN_NOTE, clip } from "./conduct.js";
import { type ForemanHost } from "./host.js";

/**
 * One verification, written to the log. A verdict that rests on a CLOCK is not believed on one run: RUNNER.md
 * names three limits that read wall time (a tick over 250 ms, a setup call over 10 s, the physics p99 budget).
 * Observed on 2026-11-10 with the real engine under CPU load: `smoke` on a 120-frame pack ended as `watchdog`
 * (tick_timeout) in 3 of 10 runs and as its true result in the other 7. So such a result is run once more; both
 * runs are `verify` events, and the second one decides. A real runaway script simply trips twice.
 */
export async function verifyLogged(h: ForemanHost, a: Pick<Acceptance, "verb" | "args">, packDir: string, stem: string, where: { package?: string; round: number; after?: string }): Promise<Verified> {
  let vr: VerifyResult & { firstRun?: VerifyResult } = await verifyTwice(h, a, packDir, stem, where);
  if (!vr.ok && machineFault(vr) !== undefined) { // WP-09-08: the Foreman's own clock or a failed start is no verdict
    const m = await afterMachineFault(h, a, packDir, stem, where, vr);
    if (m.final) return m.result;
    vr = m.result;
  }
  const longer = await longerMatch(h.gateHost, a, vr, where, (args) => verifyTwice(h, { ...a, args }, packDir, `${stem}-longer`, where)); // N27 T2: a person's longer matches get the frames
  if (longer !== undefined) return longer;
  if (!vr.ok && vr.flags.includes("never_started")) return { ...vr, inconclusive: NEVER_STARTED }; if (!vr.ok && isStarved(vr)) return starvedVerdict(h, a, packDir, stem, where, vr);
  if (vr.ok || !restsOnAClock(vr)) return vr;
  // The same check failed on a clock twice. Before a builder hears of it, the Foreman asks whether it was the
  // machine (N3b, N3c; the real hockey job of 2026-11-11):
  //   1. only the frame budget, and the MEDIAN frame is over half of it: slow code, to the builder;
  //   2. watchdog stalls with a frame number in every run: at DIFFERENT places -> the machine (a deterministic pack
  //      that stalls in its own code stalls at the same frame every time), whatever a reference run says;
  //      at the SAME place -> the pack, to the builder with the frame;
  //   3. otherwise the gauge: smoke on the engine's reference pack, right after. Busy -> the machine; not busy ->
  //      reported to the builder as measured (a passing reference run is evidence about the moment after, no proof).
  // "The machine" means: a note, a pause, the check again, up to `clockRetries` times; then the round is
  // inconclusive (package blocked with cause machine_busy, job paused). A builder never gets it as feedback.
  const typical = medianOverHalfBudget(vr);
  if (typical !== undefined) return { ...vr, summary: `${vr.summary}. ${typical}` };
  const who = where.package ?? where.after ?? (h.s.order[0] as string);
  const round = h.s.packages[who]?.round ?? 1;
  const tries = Math.max(0, h.o.clockRetries ?? 3);
  const pauses = h.o.clockPausesMs && h.o.clockPausesMs.length > 0 ? h.o.clockPausesMs : [20_000, 40_000, 80_000];
  const sleep = h.o.sleep ?? ((ms: number) => new Promise<void>((r) => setTimeout(r, ms)));
  const what = `${a.verb} on ${where.package !== undefined ? `the workspace of ${where.package}` : "the whole pack"}`;
  const runs: VerifyResult[] = [...(vr.firstRun && restsOnAClock(vr.firstRun) ? [vr.firstRun] : []), vr];
  let last: VerifyResult = vr;
  for (let n = 1; ; n++) {
    const stalls = classifyStalls(runs);
    let figures: string;
    if (stalls.verdict === "pack") {
      const text = `${PACK_STALL}: ${what}: ${stalls.text}`;
      if (where.package !== undefined) h.append({ type: "note", package: where.package, round: where.round, text: `${FOREMAN_NOTE}${text}` });
      return { ...last, summary: `${last.summary}. ${stalls.text}` };
    }
    if (stalls.verdict === "machine_load") figures = `${what}: ${stalls.text}`;
    else {
      const times = frameFigures(runs);
      const ref = await measureMachine(h, a.verb, where.package ?? where.after);
      if (ref === undefined) return { ...last, summary: `${last.summary}. The machine could not be measured (no reference pack ${toPosix(referencePack(h))}), so this is reported as it was measured` };
      if (!ref.busy) {
        const text = `${NOT_LOAD}: ${a.verb} failed on a clock (${clip(clockDetail(last), 200)}${times ? `; ${times}` : ""}) and the engine's reference pack, run right after it on the same machine, did not (${ref.what}; ${ref.report}). That is evidence about the moment AFTER the failure, not proof that the machine was free during it (${stalls.text}). Nothing else points at the machine, so the failure is reported as it was measured.`;
        if (where.package !== undefined) h.append({ type: "note", package: where.package, round: where.round, text: `${FOREMAN_NOTE}${text}` });
        return { ...last, summary: `${last.summary}. The engine's reference pack passed right after (${ref.what}; ${ref.report}): the machine was not shown to be busy, so this is reported as it was measured` };
      }
      figures = `${what} failed on a clock (${clip(clockDetail(last), 200)}${times ? `; ${times}` : ""}), and so did the engine's reference pack (${ref.what}; ${ref.report})`;
    }
    if (n > tries) {
      const text = `${MACHINE_BUSY}. ${figures}. Tried ${tries} more time(s) with pauses; the machine stayed busy. This is NOT a verdict about the pack: nothing was sent to the builder. Free the machine and run \`foreman resume\`: the same files are verified again.`;
      h.append({ type: "note", package: who, round, text: `${FOREMAN_NOTE}${text}` });
      return { ...last, inconclusive: text, summary: text };
    }
    const pause = pauses[Math.min(n - 1, pauses.length - 1)] as number;
    h.append({ type: "note", package: who, round, text: `${FOREMAN_NOTE}${MACHINE_BUSY}. ${figures}. Waiting ${Math.round(pause / 1000)} s, then try ${n} of ${tries}.` });
    await sleep(pause);
    await waitForQuiet(() => loadNow(h), sleep, h.o.busyCpuPct ?? 70, h.o.quietWaitMs ?? 600_000); // H1b: again on a quieter machine
    last = await verifyOnce(h, a, packDir, `${stem}-retry${n}`, where);
    if (!last.ok && isStarved(last)) return starvedVerdict(h, a, packDir, `${stem}-retry${n}`, where, last);
    if (last.ok || !restsOnAClock(last)) return last;
    runs.push(last);
  }
}

/**
 * P10 item 5: the runner itself says the machine starved the run (after its own two re-runs of 90 s each). That is
 * the engine's verdict, not a guess of the Foreman's: no reference run, no comparison of frames. The check is tried
 * again after the usual pauses (`clockRetries`, `clockPausesMs`); a run that then gives a real verdict decides.
 * If it stays starved the round is inconclusive: nothing goes to a builder, no round is spent, the package waits
 * with cause `machine_busy` and the job pauses.
 */
export async function starvedVerdict(h: ForemanHost, a: Pick<Acceptance, "verb" | "args">, packDir: string, stem: string, where: { package?: string; round: number; after?: string }, first: VerifyResult): Promise<Verified> {
  const who = where.package ?? where.after ?? (h.s.order[0] as string);
  const round = h.s.packages[who]?.round ?? 1;
  const tries = Math.max(0, h.o.clockRetries ?? 3);
  const pauses = h.o.clockPausesMs && h.o.clockPausesMs.length > 0 ? h.o.clockPausesMs : [20_000, 40_000, 80_000];
  const sleep = h.o.sleep ?? ((ms: number) => new Promise<void>((r) => setTimeout(r, ms)));
  const what = `${a.verb} on ${where.package !== undefined ? `the workspace of ${where.package}` : "the whole pack"}`;
  const said = (vr: VerifyResult): string => clip(vr.report?.errors.find((e) => e.kind === "engine" && /^starved:/.test(e.message))?.message ?? "starved", 240);
  let last = first;
  for (let n = 1; ; n++) {
    const figures = `${STARVED}: ${what} ended exit ${last.exitCode ?? "?"}, not_run, and the engine says why: "${said(last)}" [${h.rel(last.reportFile)}]`;
    if (n > tries) {
      const text = `${MACHINE_BUSY}. ${figures}. Tried ${tries} more time(s) with pauses; the machine stayed busy. This is NOT a verdict about the pack: nothing was sent to the builder and no round was spent. Free the machine and run \`foreman resume\`: the same files are verified again.`;
      h.append({ type: "note", package: who, round, text: `${FOREMAN_NOTE}${text}` });
      return { ...last, inconclusive: text, summary: text };
    }
    const pause = pauses[Math.min(n - 1, pauses.length - 1)] as number;
    h.append({ type: "note", package: who, round, text: `${FOREMAN_NOTE}${MACHINE_BUSY}. ${figures}. Waiting ${Math.round(pause / 1000)} s, then try ${n} of ${tries}.` });
    await sleep(pause);
    last = await verifyOnce(h, a, packDir, `${stem}-starved${n}`, where);
    if (last.ok || !isStarved(last)) return last;
  }
}

export const loadNow = (h: ForemanHost): Promise<number | undefined> => (h.o.machineLoad ?? (isFakeRunner(h.o.verifier.location) ? async () => undefined : cpuLoad))();

export function referencePack(h: ForemanHost): string {
  return h.o.referencePack ?? path.join(h.o.verifier.location.engineDir, "kernel", "examples", "pack_min");
}

/**
 * Runs `verb` on the engine's reference pack. `busy` is true when that known-good pack breaks a time limit too.
 * Not a `verify` event (it is not about this job's pack); the report stays in reports/ and is named in a note.
 */
export async function measureMachine(h: ForemanHost, failed: Acceptance["verb"], who?: string): Promise<{ busy: boolean; what: string; report: string } | undefined> {
  const load = await loadNow(h); // H1b: room.sh's measure first: a processor over the day's ceiling is a busy machine
  if (load !== undefined && load > (h.o.busyCpuPct ?? 70)) return { busy: true, what: `the machine's processor was at ${load} % (the room.sh measure; busy above ${h.o.busyCpuPct ?? 70} %)`, report: "no reference run needed" };
  const pack = referencePack(h);
  if (!fs.existsSync(path.join(pack, MANIFEST_FILE))) return undefined;
  // `smoke` is the gauge whatever verb failed: it is the shortest run that reports frame times and can trip the watchdog.
  const verb: Acceptance["verb"] = "smoke";
  const r = await h.o.verifier.run({ verb, args: [], packDir: pack, reportFile: h.reportPath(`reference-${verb}-for-${failed}-${who ?? "pack"}`) }); // WP-09-08: named with the package (two packages measuring at once keep two reports)
  const report = h.rel(r.reportFile);
  const limit = h.o.referenceBusyP99Ms ?? 2;
  const m = (r.report?.["metrics"] ?? {}) as { frame_ms_p50?: unknown; frame_ms_p99?: unknown; tick_ms_max?: unknown };
  const p99 = typeof m.frame_ms_p99 === "number" ? m.frame_ms_p99 : undefined;
  const tickLimit = h.o.referenceBusyTickMs ?? 2;
  if (r.ok && typeof m.tick_ms_max === "number" && m.tick_ms_max >= tickLimit) {
    return { busy: true, what: `it passed, but one of its ticks took ${m.tick_ms_max} ms (calm: about 0.1 ms; from ${tickLimit} ms on, something else is taking the processor)`, report };
  }
  if (r.ok && p99 !== undefined && p99 >= limit) return { busy: true, what: `it passed, but its frame p99 was ${p99} ms (p50 ${String(m.frame_ms_p50)} ms; from ${limit} ms on this tiny pack the machine counts as busy)`, report };
  if (r.ok) return { busy: false, what: `passed${p99 !== undefined ? `, frame p99 ${p99} ms` : ""}`, report };
  if (restsOnAClock(r)) return { busy: true, what: clip(clockDetail(r), 200), report };
  // The reference pack failed for another reason: that says nothing about load.
  return { busy: false, what: `it failed for another reason: ${clip(r.summary, 160)}`, report };
}

export async function verifyOnce(h: ForemanHost, a: Pick<Acceptance, "verb" | "args">, packDir: string, stem: string, where: { package?: string; round: number; after?: string }, timeoutMs?: number): Promise<VerifyResult> {
  const vr = await h.o.verifier.run({ verb: a.verb, args: a.args, packDir, reportFile: h.reportPath(stem), ...(timeoutMs !== undefined ? { timeoutMs } : {}) });
  countStarved(h, where.package ?? where.after, vr);
  h.append({
    type: "verify",
    ...(where.package !== undefined ? { package: where.package } : {}),
    round: where.round,
    level: vr.level,
    verb: vr.verb,
    ok: vr.ok,
    report: h.rel(vr.reportFile),
    ...(vr.exitCode !== undefined ? { exitCode: vr.exitCode } : {}),
    ...(where.after !== undefined ? { after: where.after } : {}),
  });
  return vr;
}

export async function verifyTwice(h: ForemanHost, a: Pick<Acceptance, "verb" | "args">, packDir: string, stem: string, where: { package?: string; round: number; after?: string }): Promise<VerifyResult & { firstRun?: VerifyResult }> {
  let vr: VerifyResult | undefined;
  let first: VerifyResult | undefined;
  for (let attempt = 1; attempt <= 2; attempt++) {
    vr = await h.o.verifier.run({ verb: a.verb, args: a.args, packDir, reportFile: h.reportPath(attempt === 1 ? stem : `${stem}-again`) });
    countStarved(h, where.package ?? where.after, vr);
    h.append({
      type: "verify",
      ...(where.package !== undefined ? { package: where.package } : {}),
      round: where.round,
      level: vr.level,
      verb: vr.verb,
      ok: vr.ok,
      report: h.rel(vr.reportFile),
      ...(vr.exitCode !== undefined ? { exitCode: vr.exitCode } : {}),
      ...(where.after !== undefined ? { after: where.after } : {}),
    });
    // N3: a runner that ended without printing anything says nothing about the pack. Seen 2026-11-11 under CPU load:
    // when a Foreman's process tree is killed, the runner child dies a few milliseconds before the Foreman, which
    // then logged a failed verification (exit 1, empty stdout) and started the next round before it died itself.
    // Such a result is run once more as well; if the Foreman is being killed, it dies during that second run and
    // the resume simply verifies again.
    const silent = diedSilently(vr);
    if (vr.ok || !(restsOnAClock(vr) || silent)) break;
    if (attempt === 1) first = vr;
    if (attempt === 2) vr = { ...vr, summary: `${vr.summary}. This is the second run with the same ${silent ? "result (the runner ended without output both times)" : "clock-based result"} (the first run is in the log too)` };
  }
  return { ...(vr as VerifyResult), ...(first !== undefined ? { firstRun: first } : {}) };
}

export function countStarved(h: ForemanHost, id: string | undefined, vr: VerifyResult): void {
  const s = starvedStalls(vr);
  if (id === undefined || s.stalls <= 0) return;
  const had = h.starvedByPackage.get(id) ?? { stalls: 0, ms: 0, runs: 0 };
  h.starvedByPackage.set(id, { stalls: had.stalls + s.stalls, ms: had.ms + s.ms, runs: had.runs + 1 });
}

/** The words for a round's `detail` when the engine counted starved calls in its checks; "" when it counted none. */
export function starvedDetail(h: ForemanHost, id: string): string {
  const s = h.starvedByPackage.get(id);
  h.starvedByPackage.delete(id);
  if (!s || s.stalls <= 0) return "";
  return `starved_stalls ${s.stalls}${s.ms > 0 ? ` (${Math.round(s.ms)} ms)` : ""} in ${s.runs} check run(s) of this round: the machine held the processor back; the engine's limits count processor time, so nothing failed for it`;
}

/**
 * WP-09-08 (plan 09 F7): the runner was killed on the Foreman's own time limit, or could not be started. Said in a
 * note, then once more on a quiet machine with twice the time limit. A real report from that run decides (final:
 * false, the caller judges it as any run). Faulted again: the machine is measured. Busy (or not measurable): the round
 * is inconclusive, nothing goes to a builder. Quiet, and the engine's reference pack passed: a real hang, reported
 * to the builder with both runs.
 */
export async function afterMachineFault(h: ForemanHost, a: Pick<Acceptance, "verb" | "args">, packDir: string, stem: string, where: { package?: string; round: number; after?: string }, first: VerifyResult): Promise<{ final: boolean; result: Verified }> {
  const who = where.package ?? where.after ?? (h.s.order[0] as string);
  const round = h.s.packages[who]?.round ?? 1;
  const sleep = h.o.sleep ?? ((ms: number) => new Promise<void>((r) => setTimeout(r, ms)));
  const what = `${a.verb} on ${where.package !== undefined ? `the workspace of ${where.package}` : "the whole pack"}`;
  const limit = Number(/within (\d+) ms/.exec(first.summary)?.[1] ?? first.durationMs);
  const how = (vr: VerifyResult): string => (machineFault(vr) === "spawn" ? `could not be started: ${clip(vr.summary, 200)}` : `was stopped by the Foreman's own time limit after ${/within (\d+) ms/.exec(vr.summary)?.[1] ?? vr.durationMs} ms`);
  h.append({ type: "note", package: who, round, text: `${FOREMAN_NOTE}${MACHINE_BUSY}. ${what} ${how(first)} [${h.rel(first.reportFile)}]; the engine's watchdog did not stop it, so this is no verdict about the pack. Once more on a quiet machine, with twice the time limit.` });
  await waitForQuiet(() => loadNow(h), sleep, h.o.busyCpuPct ?? 70, h.o.quietWaitMs ?? 600_000);
  const second = await verifyOnce(h, a, packDir, `${stem}-quiet`, where, limit > 0 ? 2 * limit : undefined);
  if (second.ok || machineFault(second) === undefined) return { final: false, result: second };
  const runs = `${h.rel(first.reportFile)}, ${h.rel(second.reportFile)}`;
  const ref = await measureMachine(h, a.verb, where.package ?? where.after);
  // As on the clock path: a machine that cannot be measured (no reference pack) is no proof of load; reported as measured.
  if (ref === undefined) return { final: true, result: { ...second, summary: `${what} ${how(second)} twice; the machine could not be measured (no reference pack ${toPosix(referencePack(h))}), so this is reported as it was measured (both runs: ${runs}). ${second.summary}` } };
  if (!ref.busy) {
    const said = machineFault(second) === "spawn" ? "could not be started twice on a quiet machine" : `did not finish within ${limit} ms, then ${2 * limit} ms: twice, on a quiet machine`;
    const real = `${what} ${said} (reference pack passed: ${ref.report}; both runs: ${runs})`;
    if (where.package !== undefined) h.append({ type: "note", package: where.package, round: where.round, text: `${FOREMAN_NOTE}${NOT_LOAD}: ${real}. A real hang: the pack's own code did not finish.` }); // the next prompt reads it (buildercall.ts feedback)
    return { final: true, result: { ...second, summary: `${real}. ${second.summary}` } };
  }
  const text = `${MACHINE_BUSY}. ${what} ${how(second)} again [${runs}], and the machine is busy (${ref.what}; ${ref.report}). This is NOT a verdict about the pack: nothing was sent to the builder and no round was spent. Free the machine and run \`foreman resume\`: the same files are verified again.`;
  h.append({ type: "note", package: who, round, text: `${FOREMAN_NOTE}${text}` });
  return { final: true, result: { ...second, inconclusive: text, summary: text } };
}
