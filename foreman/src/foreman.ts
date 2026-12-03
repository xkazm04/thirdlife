// The package loop: packages in dependency order, up to N at once, each in ws/<package>/.
// builder run -> verification -> (failure: report back, next round) -> merge in-scope files -> whole pack V0..V2.
// Everything that happens is an event in job.jsonl first; a kill at any line resumes from the log.
import fs from "node:fs";
import path from "node:path";
import type { Acceptance, BudgetPolicy, Cause, JobEvent, Milestone, PackageSpec } from "./events.js";
import { JobLog, changeReason, type JobState, type PackageView } from "./joblog.js";
import type { RunResult } from "./builder/types.js";
import { deriveBashAllowlist } from "./builder/allowlist.js";
import { NEVER_STARTED, type VerifyResult } from "./verifier.js"; // D27 item 25
import { BudgetGate, budgetVerdict, spendStop } from "./budget.js"; import { afterPromotionPictures } from "./promohooks.js";
import { copyDir, hashFile, listFiles, matchesAny, pruneEmptyDirs, snapshot } from "./scope.js";
import { engineWritable, promotePack, readManifest } from "./promoter.js";
import { existingText, prepareReference, referenceText } from "./reference.js";
import { cardBriefSection, cardLimits, cardsPlannerText } from "./cards.js";
import { dropWorkspaces, earlierUnmade, packIsLastPromotion, restoreLastPromotion } from "./unmade.js"; // D27b items 41, 42
import { keepMeasures, runHandChecks, sendBackHands } from "./handcheck.js";
import { PKG_ROOT, REPO_ROOT, stripBom, toPosix } from "./paths.js";
import { CARRIED_FIELDS, MANIFEST_FILE, PACK_VERSION, kernelApiFor, acceptedCarriedFields, engineKnowsBase, carriedOf, composeManifest, depClosure, dependants, manifestText, mergeCarried, type Carried } from "./manifest.js";
import { builderFeelSection, servesLine } from "./roomtext.js"; // JOB.md 2026-11-21: builders read the design
import { briefText, critic, render, replanPackages, type GenerateCall, type PackageLine, type PlannerInput, type ReplanInput } from "./designer.js";
import { NEW_PACKAGE, grow, ownerOrNew, wireWaits, type GrowHost } from "./grow.js"; import { botsBriefText, botsEvents, botsPlanOf, type BotsPlan } from "./botsdefault.js"; // S1-bots A
import { FINAL_NOTE, changedFiles, fastFinal, fastMerge, fastPromotion, mergeNote, removedInRound, roundAcceptance, whatChangedNote } from "./fastchange.js"; // E4b: a data-only change // E4 (24-25 Nov): a change may add a package
import { removedSince } from "./removal.js"; import { promotionErrors } from "./promogate.js"; import { answeredThisChange, askedAgain, plainQuestion } from "./asktwice.js"; import { longerMatch, tofuGate } from "./tofugate.js"; import { withGrants } from "./scopegrant.js"; import { afterMerge, coreHintOf, foldable } from "./halfmade.js"; import { rivalSplit } from "./rivals.js"; import { finalLandNotes, landGate, movesRun } from "./landcheck.js"; import { blockedByOwner, ownerWaits, waitsWhy } from "./ownerfix.js"; import { ownTestAnswer } from "./owntest.js"; import { fairChecks, fairText } from "./fairseeds.js"; // D27 items 1 and 4; D27b items 23, 24, 26, 32 // H1 (E5e): what a change removed, named; H1d: promotion pictures with script errors refuse
import { criticRubric, inReach, phaseLine, phaseStep, replanPhases, stuckText, waitsForVerdict } from "./phases.js"; // JOB.md 2026-11-20: phases
import { writeGenerateCalls } from "./transcript.js"; import { drawnHandoffs, playSplit } from "./playsplit.js"; import { rateGate } from "./ratecheck.js"; import { copiedTextEvents, readOr, textSplit } from "./textowner.js"; import { narrowedNotes } from "./narrowed.js"; import { botsDone } from "./botsdone.js"; // D27 T3 items 37, 45, 44, 34
import { botFinish, botMoments, planShots } from "./shots.js";
import { coreRouteOf, templateOf } from "./templates.js";
import { cartridgeChange, coreDataGate, diffRound, jobCore, phaseCheck } from "./coregate.js";
import { changeCandidates, coreChangeOwner, skinSplit } from "./coreowner.js"; import { juiceNoteFor, juicePart } from "./juicepass.js"; /* S2-juice */ import { skinPartText } from "./skintext.js"; import { lastHandRows, retryEvents } from "./resumefix.js"; // E3f: on a core, a change never goes to the base
import { decideLook, filmLook, hudArgs, hudOn, sendBack, stripsOn, verdictOfLook } from "./quality.js"; // JOB.md 2026-11-21: the quality loop
import { QUALITY_PAUSE, qualityNext } from "./quality_state.js"; // L2b: each milestone filmed with its newest packages' own bots
import { isFakeRunner, verbsFor, type RunnerVerbs } from "./verbs.js";
import { drainInbox } from "./inbox.js";
import { FINAL_FAILED, PACK_TEST_FAILED, PACK_TEST_NOT_MINE, STARVED, isStarved, presentValuesText, starvedStalls } from "./p10.js";
export { FINAL_FAILED, PACK_TEST_FAILED, PACK_TEST_NOT_MINE, STARVED, isStarved, presentValuesText, starvedStalls };
import { verifyLogged, starvedDetail } from "./verifyloop.js"; // WP-09-02
import type { ForemanHost } from "./host.js"; import { wsMembers, ensureWs, dropOutOfScope, mergeSet, removedSet } from "./workspace.js"; // WP-09-02
import { kitBefore as kitFiguresBefore, kitRegression } from "./kitgate.js"; // WP-09-02
import { applyChangeRequests } from "./changeroute.js"; // WP-09-02
import { buildPrompt, baseRound, callBuilder } from "./buildercall.js"; // WP-09-02
import type { ForemanOptions } from "./options.js"; // P10b: the options type and the pure functions live in their own modules; everything exported here still is
import { MACHINE_BUSY, NOT_LOAD, PACK_STALL, classifyStalls, clockDetail, cpuLoad, diedSilently, frameFigures, medianOverHalfBudget, restsOnAClock, stallOf, waitForQuiet, type GateFailure, type Stall, type Verified } from "./machine.js";
import { FOREMAN_NOTE, builderConduct, clip, countKitUse, parseDeviations, statesKitReason, type KitFigures } from "./conduct.js";
import { packTest, packTestsFor, finalLimit, finalSent, sendBackFinal, type GateHost } from "./p10gate.js";
// Why a round runs is one typed fold over the log (rounds.ts); the fixed starts of `detail` live there and are re-exported.
import { CHANGE_ROUND, CRITIC_ROUND, DEP_CHANGED, KIT_REGRESSION, NO_VISIBLE_CHANGE, criticReopenFor, detailKind, hadCriticRound, isCriticReopenFor, queuedDetail, requeueDetail, roundCap, roundKindOf, roundKinds, type RoundKind } from "./rounds.js";
export { CHANGE_ROUND, CRITIC_ROUND, DEP_CHANGED, KIT_REGRESSION, NO_VISIBLE_CHANGE };
export type { ForemanOptions, KitFigures, Stall };
export { FOREMAN_NOTE, MACHINE_BUSY, NOT_LOAD, PACK_STALL, builderConduct, classifyStalls, clockDetail, countKitUse, diedSilently, frameFigures, medianOverHalfBudget, parseDeviations, restsOnAClock, stallOf, statesKitReason };

export class ForemanError extends Error {
  constructor(message: string) { super(message); this.name = "ForemanError"; } // one line: foreman.ts is at its size ratchet
}

/** Causes after which a failed package goes back to the Planner (a refusal, a budget stop or a cancel do not). */
const REPLAN_CAUSES: Cause[] = ["verify_failed", "builder_error", "builder_timeout", "builder_truncated", "no_visible_change", "kit_regression"];

const BUILDER_CAUSE: Record<Exclude<RunResult["outcome"], "ok">, Cause> = { timeout: "builder_timeout", truncated: "builder_truncated", error: "builder_error", refused: "builder_error" };

/** Whole-pack verification after every merge: V0 to V2. */
const PACK_GATE: Acceptance[] = [{ level: "V1", verb: "lint", args: [] }, { level: "V2", verb: "smoke", args: [] }];

function listDetail(label: string, files: string[]): string {
  const shown = files.slice(0, 20).join(", ");
  return `${label}: ${shown}${files.length > 20 ? ` (+${files.length - 20} more)` : ""}`;
}

export class Foreman {
  private readonly o: Required<Pick<ForemanOptions, "parallel" | "roundLimit" | "builderTimeoutMs" | "promote" | "rateLimitRetries" | "rateLimitBackoffMs" | "maxReplans">> &
    ForemanOptions;
  /** Milestones are worked one at a time (captures and the critic take seconds; the merge chain waits for them). */
  private milestoneBusy: Promise<void> = Promise.resolve();
  private log!: JobLog;
  private gate!: BudgetGate;
  private mergeChain: Promise<unknown> = Promise.resolve();
  private verbs: RunnerVerbs | undefined;
  private engineApi: string | undefined; // the engine's KERNEL_API (manifest.ts kernelApiFor): every pack.json of the job declares it
  private ranThisRun = false; // WP-09-07: this run wrote its job_state running (a refusal before that changes nothing)
  /** N3b: packages whose round ended inconclusive (machine busy) in THIS run: not started again until the next run. */
  private readonly busyThisRun = new Set<string>();
  private readonly jobDir: string;
  private readonly template: string;
  private readonly packContract: string;

  constructor(opts: ForemanOptions) {
    this.o = {
      parallel: 2,
      roundLimit: 4,
      builderTimeoutMs: 30 * 60_000,
      promote: true,
      rateLimitRetries: 5,
      rateLimitBackoffMs: 60_000,
      maxReplans: 3,
      ...opts,
    };
    this.jobDir = path.resolve(opts.jobDir);
    this.template = fs.readFileSync(path.join(PKG_ROOT, "prompts", "builder.md"), "utf8");
    this.packContract = opts.packContract ?? fs.readFileSync(path.join(REPO_ROOT, "contracts", "PACK.md"), "utf8");
  }

  private get s(): JobState {
    return this.log.state;
  }
  private dir(...parts: string[]): string {
    return path.join(this.jobDir, ...parts);
  }
  private rel(abs: string): string {
    return toPosix(path.relative(this.jobDir, abs));
  }
  private append(body: Parameters<JobLog["append"]>[0]): JobEvent {
    const ev = this.log.append(body);
    this.o.onEvent?.(ev);
    return ev;
  }
  /** P10b: what p10gate.ts needs of this Foreman (its functions were methods here). State and log are read live. */
  private get gateHost(): GateHost {
    const log = (): JobLog => this.log;
    const state = (): JobState => this.s;
    return {
      o: this.o,
      get s() {
        return state();
      },
      get events() {
        return log().events;
      },
      dir: (...parts) => this.dir(...parts),
      rel: (abs) => this.rel(abs),
      pkg: (id) => this.pkg(id),
      append: (body) => this.append(body),
      reopen: (id, reason, detail) => this.reopen(id, reason, detail),
      verifyLogged: (a, packDir, stem, where) => verifyLogged(this.host, a, packDir, stem, where),
      logGenerateCalls: (calls, model) => this.logGenerateCalls(calls, model),
    };
  }
  /** WP-09-02: the view of this Foreman the moved functions take (host.ts names what they may use). */
  private get host(): ForemanHost { return this as unknown as ForemanHost; }
  /** Report and transcript names carry the next seq, so a re-run never overwrites what an earlier event points at. */
  private reportPath(stem: string): string {
    return this.dir("reports", `${stem}-s${this.s.lastSeq + 1}.json`);
  }

  /** Runs (or resumes) the job to its end. Returns the final derived state. */
  async run(): Promise<JobState> {
    this.log = JobLog.open(this.jobDir, {
      ...(this.o.now ? { now: this.o.now } : {}),
      ...(this.o.afterAppend ? { afterAppend: this.o.afterAppend } : {}),
    });
    this.o.verifier.home = this.log.state.lot !== undefined ? "village" : "create"; // H2c: a village lot's job is one of many; a Create game is a dungeon (solo)
    try {
      let s = await this.runOpen();
      // P10 item 4: something was put into the inbox while the job was ending (an answer to the question it paused
      // for, a change request on the pack it just promoted): the same process goes on with it, as a resume would.
      for (let again = 0; again < 20 && s.jobState?.state !== "cancelled" && this.takeInbox() > 0; again++) s = await this.runOpen();
      return s;
    } catch (e) {
      // WP-09-07 (F13): a Foreman that dies of its own error leaves the job paused with the reason, not "running".
      if (this.ranThisRun && !this.log.isDead) {
        const n = this.s.lastSeq + 1, file = `reports/foreman-error-s${n}.txt`, msg = e instanceof Error ? e.message : String(e);
        try { fs.writeFileSync(this.dir(...file.split("/")), `${e instanceof Error ? (e.stack ?? e.message) : String(e)}\n`); } catch { /* the reason below still says it */ }
        try { this.append({ type: "job_state", state: "paused", reason: `foreman error: ${clip(msg.replace(/\s+/g, " "), 300)}; see ${file}; continue with: foreman resume ${path.basename(this.jobDir)}` }); } catch { /* a writer that cannot write: the error stays on stderr */ }
      }
      throw e;
    } finally {
      this.log.close();
    }
  }

  /**
   * P10 item 4: writes what waits in <job>/inbox.jsonl into the log, each entry as the event it would have been
   * (`answer`, `change_requested`). Synchronous, so it cannot fall between two events of a package. Returns the
   * number of events written.
   */
  private takeInbox(): number {
    const r = drainInbox(this.jobDir, () => this.log.events, () => this.s, (body) => this.append(body));
    return r.appended.length;
  }

  /** P10: the Planner's answer to "which package owns this change request", by the request's seq (this run only). */
  private readonly askedOwners = new Map<number, { owner: string; how: string; bots?: BotsPlan }>();

  /**
   * True when a pending change request could be applied now: its package (named, or already chosen by the Planner)
   * is finished, merged and idle. One that names none and has not been asked about yet is ready to be asked.
   */
  private changeReady(c: { seq?: number; package?: string; text?: string }, running?: ReadonlyMap<string, unknown>): boolean {
    if ((c.text !== undefined && wireWaits(this.s, c.text)) || ownerWaits(this.log.events, c)) return false; // E4: a wire request waits for the package it wires in; D27b item 24: so does a package that waits for another one's fix
    // No builder is in flight (the start of a run, or the scheduler has returned): as before P10, whatever state
    // the package is in. `foreman change --package X` on a job that failed on X is how X is asked to try again.
    if (running === undefined) return true;
    const id = c.package ?? (c.seq !== undefined ? this.askedOwners.get(c.seq)?.owner : undefined);
    if (id === undefined) return true;
    const p = this.s.packages[id];
    if (p !== undefined && foldable(p, c.text, running.has(id), this.log.events)) return true; // D27 round 3: a hand-off joins a round not yet built
    return p !== undefined && p.state === "promoted" && (p.mergedFiles ?? []).length > 0 && !(running?.has(id) ?? false);
  }

  private async runOpen(): Promise<JobState> {
    if (this.s.plan.length === 0) throw new ForemanError(`job ${this.s.job} has no plan_set yet (run \`foreman plan\`)`);
    // A finished job stays finished, unless a change request is waiting (N3): then it goes back to running.
    const waiting = this.s.changes.some((c) => c.state === "pending") || this.s.order.some((id) => this.pkg(id).state !== "promoted");
    if (this.s.jobState?.state === "done" && !waiting) return this.s;
    // A cancelled job stays cancelled unless the caller explicitly asks for its failed packages to be retried.
    if (this.s.jobState?.state === "cancelled" && !this.o.retryFailed) return this.s;
    if (waitsForVerdict(this.s)) return this.s; // a phase waits for the player's verdict: `foreman phase` answers it
    if (this.s.qualityHeld && this.s.jobState?.state === "paused") return this.s; // JOB.md 2026-11-21: `foreman quality` answers it
    // The runner's option list comes from the engine. Without it nothing is started and nothing is written.
    this.verbs = this.o.verbs ?? verbsFor(this.o.verifier.location);
    // JOB.md 2026-11-17: the kernel version every pack.json declares is the engine's own; unreadable, nothing starts.
    this.engineApi = kernelApiFor(this.o.verifier.location);
    for (const d of ["pack", "ws", "reports", "captures"]) fs.mkdirSync(this.dir(d), { recursive: true });
    const now = this.o.now ?? (() => new Date());
    const sleep = this.o.sleep ?? ((ms: number) => new Promise<void>((r) => setTimeout(r, ms)));
    const before = this.s.jobState;
    this.ranThisRun = true; // WP-09-07: from here an error of this run is recorded in the log
    this.append({
      type: "job_state",
      state: "running",
      reason: before ? (before.state === "done" ? "reopened by a change request (was done)" : `resumed (was ${before.state})`) : "started",
    });

    // The player's budget policy lives in the log: one given now is recorded, one recorded earlier still holds.
    const logged = this.s.budget;
    const isReal = (p: BudgetPolicy): boolean => p.kind !== "tokens_per_hour" || p.limit !== undefined;
    const policy = this.o.budget ?? (logged && isReal(logged.policy) ? logged.policy : undefined);
    const deps = { now, sleep, ...(this.o.isPlaying ? { isPlaying: this.o.isPlaying } : {}) };
    if (this.o.budget && JSON.stringify(logged?.policy) !== JSON.stringify(this.o.budget)) {
      this.append({ type: "budget", policy: this.o.budget, state: "running", reason: "policy set" });
    } else if (logged?.state === "paused" && budgetVerdict(policy, this.s, deps).allowed) {
      // Killed while paused, and the reason for the pause is gone: say so, or the log would stay paused for ever.
      this.append({ type: "budget", policy: logged.policy, state: "running", reason: "allowed again after a restart" });
    }
    this.gate = new BudgetGate(policy, this.log, deps);

    // pack/ is state on disk that the log cannot rebuild: if merged files are gone, continuing would be a lie.
    const lost: string[] = [];
    for (const id of this.s.order) {
      const p = this.pkg(id);
      if (p.state !== "promoted") continue;
      for (const f of p.mergedFiles ?? []) if (!fs.existsSync(this.dir("pack", f))) lost.push(`${id}: ${f}`);
    }
    if (lost.length > 0) {
      this.endJob("failed", clip(`pack/ no longer holds files the log says were merged (${lost.join(", ")}); restore pack/ or start a new job`, 400));
      return this.s;
    }
    for (const id of this.s.order) {
      if (!this.pkg(id).announced) this.append({ type: "package_state", package: id, state: "queued", round: 1 });
    }
    // H1i: failed packages queued again; a job that failed on a hand check sends the failing test's owner back (resumefix.ts)
    if (this.o.retryFailed) for (const e of retryEvents(this.s, this.log.events, lastHandRows(this.dir("reports")), (id) => fs.existsSync(this.wsDir(id)) && fs.existsSync(this.baselineFile(id)))) this.append(e as Parameters<JobLog["append"]>[0]);

    // Billing is in the log before the first builder_run, from the probe, in the real environment.
    const probe = await this.o.builder.probe();
    const b = this.s.billing;
    if (!b || b.adapter !== probe.adapter || b.mode !== probe.billing.mode || b.evidence !== probe.billing.evidence) {
      this.append({ type: "billing", adapter: probe.adapter, mode: probe.billing.mode, evidence: probe.billing.evidence });
    }
    if (!probe.ok) {
      this.endJob("failed", `builder ${probe.adapter} is not available: ${probe.notes.join("; ")}`);
      return this.s;
    }

    this.prepareReference();
    this.takeInbox();
    this.requeueReopened();
    await applyChangeRequests(this.host);

    for (;;) {
      // A milestone whose last merge is in the log but whose `milestone` event is not (a kill in between).
      await this.catchUpMilestones();
      this.requeueReopened();
      this.requeueNoVisibleChange();
      await this.schedule();
      // P10 item 4: what arrived while the last builders ran, before anything is decided about the job.
      const took = this.takeInbox();
      if ((await applyChangeRequests(this.host)) > 0) continue;
      // An answer that arrived just now: the scheduler looks at its package again.
      if (took > 0) continue;
      const stop = spendStop(this.s, this.log.events, this.o); // WP-09-02 seam: why the job must stop spending (none yet)
      if (stop !== undefined) { this.append({ type: "job_state", state: "paused", reason: stop }); break; }
      if (this.s.qualityHeld) { // JOB.md 2026-11-21: still NOT ok after the last revise round: the owner decides (also with run_through)
        this.append({ type: "job_state", state: "paused", reason: QUALITY_PAUSE });
        break;
      }
      const step = await phaseStep(Object.assign(this.gateHost, { grow: (c: { seq: number; text: string }, why: string, head: string) => grow(this.growHost, c, why, head), atPhaseDone: (ph: string) => phaseCheck(this.gateHost, ph) })); // a phase whose packages are all merged is done: pass, or wait for the player
      if (step === "paused") break;
      if (step === "continue") continue;
      const views = this.s.order.map((id) => this.pkg(id));
      if (views.every((p) => p.state === "promoted")) {
        await this.catchUpMilestones();
        if (this.s.qualityHeld) continue; // a look just held the job: the pause above, never a promotion
        // P10 item 2: a failed final verification after a change sends the failure back to a package.
        if (await this.finish()) continue;
        break;
      }
      const held = (p: PackageView): boolean => p.state === "blocked" && (p.cause === "question" || p.cause === "machine_busy");
      if (views.some(held) && !views.some((p) => p.state === "failed")) {
        const waiting = views.filter((p) => p.state === "blocked" && p.cause === "question").map((p) => p.id);
        const busy = views.filter((p) => p.state === "blocked" && p.cause === "machine_busy").map((p) => p.id);
        const reasons = [waiting.length > 0 ? `waiting for answers: ${waiting.join(", ")}` : "", busy.length > 0 ? `machine busy: the verification of ${busy.join(", ")} was inconclusive (the engine's reference pack broke its time limits too); resume when the machine is free, the builder is not run again` : ""];
        this.append({ type: "job_state", state: "paused", reason: reasons.filter(Boolean).join("; ") });
        break;
      }
      // Failed after the round limit: back to the Planner, once per package, at most maxReplans times per job.
      const re = await this.tryReplan();
      if (re.replanned) continue;
      const failed = views.filter((p) => p.state === "failed").map((p) => `${p.id} (${p.cause ?? "?"})`);
      const blocked = views.filter((p) => p.state === "blocked").map((p) => `${p.id} (${p.cause ?? "?"})`);
      this.endJob("failed", clip([stuckText(this.s), failed.length ? `failed: ${failed.join(", ")}` : "", blocked.length ? `blocked: ${blocked.join(", ")}` : "", re.reason].filter(Boolean).join("; "), 600), true);
      break;
    }
    return this.s;
  }

  // ---------- reference material ----------

  private refDir(): string {
    return this.dir("ref");
  }

  /** Copies the reference (API, law tables, examples, seeds, kit/rig/style documents) into <job>/ref/ (once). */
  private prepareReference(): void {
    prepareReference(this.refDir(), this.o.reference);
  }

  private referenceText(): string {
    return referenceText(this.refDir());
  }

  private kernelApiText(): string | undefined {
    const api = path.join(this.refDir(), "API.md");
    return fs.existsSync(api) ? fs.readFileSync(api, "utf8") : undefined;
  }

  // ---------- re-plan on failure ----------

  private logGenerateCalls(calls: GenerateCall[], model: string | undefined): void {
    writeGenerateCalls({ jobDir: this.jobDir, adapter: this.o.builder.name, lastSeq: () => this.s.lastSeq, append: (b) => this.append(b) }, calls, model);
  }

  /**
   * JOB.md: a package that fails after the round limit goes back to the Planner once (a `replan` covering it and
   * its dependants); at most `maxReplans` re-plans per job. Returns why nothing was re-planned when that is the case.
   */
  private async tryReplan(): Promise<{ replanned: boolean; reason: string }> {
    const s = this.s;
    const views = s.order.map((id) => this.pkg(id));
    const allFailed = views.filter((p) => p.state === "failed");
    if (allFailed.length === 0) return { replanned: false, reason: "" };
    const cannot = allFailed.filter((p) => !REPLAN_CAUSES.includes(p.cause as Cause) || (p.detail ?? "").startsWith("builder refused"));
    if (cannot.length > 0) return { replanned: false, reason: `no re-plan: ${cannot.map((p) => `${p.id} (${p.cause ?? "?"})`).join(", ")} is not a failure a new plan can fix` };
    const resumed = s.pendingReplan !== undefined;
    if (!resumed) {
      const again = allFailed.filter((p) => s.replanned.includes(p.id));
      if (again.length > 0) return { replanned: false, reason: `no re-plan: ${again.map((p) => p.id).join(", ")} already went back to the Planner once` };
      if (s.replans >= this.o.maxReplans) return { replanned: false, reason: `no re-plan: the limit of ${this.o.maxReplans} re-plan(s) for this job is used up` };
    }
    if (!s.brief || !s.sentence || !s.packId || !s.title) return { replanned: false, reason: "no re-plan: the log has no brief" };

    const failedIds = new Set(allFailed.map((p) => p.id));
    const depIds = new Set(allFailed.flatMap((p) => dependants(s.plan, p.id)).filter((id) => !failedIds.has(id) && this.pkg(id).state !== "promoted"));
    const kept = s.plan.filter((p) => !failedIds.has(p.id) && !depIds.has(p.id));
    const input: ReplanInput = {
      sentence: s.sentence,
      packId: s.packId,
      title: s.title,
      brief: s.brief,
      packContract: this.packContract,
      ...(this.kernelApiText() !== undefined ? { kernelApi: this.kernelApiText() as string } : {}),
      existing: existingText(this.refDir()),
      cards: cardsPlannerText(this.refDir()),
      builderTimeoutMs: this.o.builderTimeoutMs,
      ...(s.reviews.length > 0 ? { review: (s.reviews.at(-1) as { notes: string }).notes } : {}), // L1b: the producer's last warnings
      kept,
      failed: allFailed.map((p) => {
        const report = p.lastVerify && !p.lastVerify.ok ? this.readClipped(this.dir(p.lastVerify.report), 4000) : undefined;
        return { spec: this.spec(p.id), cause: p.cause ?? "?", detail: p.detail ?? "", ...(report !== undefined ? { lastReport: report } : {}) };
      }),
      dependants: s.plan.filter((p) => depIds.has(p.id)),
    };
    const model = this.o.plannerModel ?? this.o.model;
    const res = this.o.replanner
      ? await this.o.replanner(input)
      : await replanPackages(this.o.builder, input, {
          ...(model ? { model } : {}),
          ...(this.o.plannerTimeoutMs !== undefined ? { timeoutMs: this.o.plannerTimeoutMs } : {}),
          ...(this.o.maxPackages !== undefined ? { maxPackages: this.o.maxPackages } : {}),
          verbs: this.verbs ?? verbsFor(this.o.verifier.location),
          ...cardLimits(this.refDir()),
        });
    this.logGenerateCalls(res.calls, model);
    if (!res.ok) return { replanned: false, reason: `re-plan failed: ${clip(res.reason, 300)}` };

    const fresh = res.value.packages;
    const oldIds = new Set(s.order);
    const freshIds = new Set(fresh.map((p) => p.id));
    if (!resumed) {
      this.append({
        type: "replan",
        reason: clip(`failed after ${this.o.roundLimit} round(s): ${allFailed.map((p) => `${p.id} (${p.cause ?? "?"})`).join(", ")}`, 300),
        added: [...freshIds].filter((x) => !oldIds.has(x)),
        removed: [...failedIds, ...depIds].filter((x) => !freshIds.has(x)),
        changed: [...freshIds].filter((x) => oldIds.has(x)),
      });
    }
    this.append({ type: "plan_set", packages: [...kept, ...fresh], ...(s.card !== undefined ? { card: s.card } : {}), ...replanPhases(s, fresh, new Set([...failedIds, ...depIds])) }); // card and phases stay
    for (const p of fresh) this.append({ type: "package_state", package: p.id, state: "queued", round: 1, detail: "replanned" });
    return { replanned: true, reason: "" };
  }

  private readClipped(file: string, n: number): string | undefined {
    try {
      return clip(fs.readFileSync(file, "utf8"), n);
    } catch {
      return undefined;
    }
  }

  private pkg(id: string): PackageView {
    const p = this.s.packages[id];
    if (!p) throw new ForemanError(`unknown package ${id}`);
    return p;
  }
  private spec(id: string): PackageSpec {
    const p = this.s.plan.find((x) => x.id === id);
    if (!p) throw new ForemanError(`unknown package ${id}`);
    return withGrants(p, this.log.events, this.s.plan); // D27 item 7: the cartridge owner writes its rules sidecar in a change; H1f: a person's yes to a scope question widens it for this change
  }

  // ---------- scheduling ----------

  private async schedule(): Promise<void> {
    const running = new Map<string, Promise<void>>();
    let fatal: unknown;
    const dead = (p: PackageView): boolean => p.state === "failed" || (p.state === "blocked" && p.cause === "dependency");
    const pollMs = Math.max(20, this.o.inboxPollMs ?? 1000);
    for (;;) {
      if (fatal === undefined) {
        // P10 item 4: the safe point. Between two awaits nothing else runs, so an `answer` or a `change_requested`
        // written here cannot fall into the middle of a package's round. An answered package is started below, in
        // this same pass, while the other packages go on building. A change request re-opens its package only
        // when that package is finished and idle; until then it waits in the log as `pending`.
        this.takeInbox();
        if (this.s.changes.some((c) => c.state === "pending" && this.changeReady(c, running))) await applyChangeRequests(this.host, running);
      }
      if (fatal === undefined) {
        // A package whose dependency can no longer be built is blocked, and says which one.
        let changed = true;
        while (changed) {
          changed = false;
          for (const id of this.s.order) {
            const p = this.pkg(id);
            if (running.has(id) || p.state === "promoted" || dead(p)) continue;
            const bad = p.deps.find((d) => dead(this.pkg(d)));
            if (bad !== undefined) {
              this.append({ type: "package_state", package: id, state: "blocked", round: p.round, cause: "dependency", detail: `depends on ${bad}, which is ${this.pkg(bad).state}` });
              changed = true;
            }
          }
        }
        for (const id of this.s.order) {
          if (running.size >= this.o.parallel) break;
          const p = this.pkg(id);
          if (running.has(id) || p.state === "promoted" || p.state === "failed") continue;
          if (p.state === "blocked" && p.cause === "question" && p.openQuestion !== undefined) continue;
          if (this.busyThisRun.has(id) || !inReach(this.s, id)) continue; // a later phase waits for the player's pass
          if (!p.deps.every((d) => this.pkg(d).state === "promoted")) continue;
          if (spendStop(this.s, this.log.events, this.o) !== undefined) break; // WP-09-02 seam: a defined answer starts nothing new
          const task = this.runPackage(id)
            .catch((e: unknown) => {
              if (fatal === undefined) fatal = e;
            })
            .finally(() => {
              running.delete(id);
            });
          running.set(id, task);
        }
      }
      if (running.size === 0) break;
      // Wakes when a package ends, or after `inboxPollMs` to look into the inbox (a real timer: `sleep` is a test seam
      // for the pauses the Foreman takes on purpose, and may return at once).
      let timer: NodeJS.Timeout | undefined;
      const tick = new Promise<void>((r) => {
        timer = setTimeout(r, pollMs);
      });
      await Promise.race([...running.values(), tick]);
      clearTimeout(timer);
    }
    if (fatal !== undefined) throw fatal;
  }

  // ---------- one package ----------

  private wsDir(id: string): string {
    return this.dir("ws", id);
  }
  private baselineFile(id: string): string {
    return this.dir("ws", `${id}.baseline.json`);
  }

  /** Plan-order specs of the given package ids. */
  private specsOf(ids: Set<string>): PackageSpec[] {
    return this.s.plan.filter((p) => ids.has(p.id));
  }
  /**
   * The packages whose files are in pack/: the promoted ones, and one that was merged and then sent back for another
   * round (no visible change, the critic's extra round). Its files stay in pack/ until its next merge, so its
   * registers stay in the manifest too; otherwise another package merging meanwhile would be verified against a
   * manifest that does not match the files.
   */
  private promotedIds(): Set<string> {
    return new Set(this.s.order.filter((x) => this.pkg(x).state === "promoted" || (this.pkg(x).mergedFiles ?? []).length > 0));
  }

  /**
   * A package that was merged, sent back, and then failed for good: its files leave pack/ again (scopes are
   * disjoint, so every file it merged is its own) and the manifest is composed without it. Logged as a `merge`
   * with no files and everything in `removed`. pack/ is then what it was before the package's first merge.
   */
  private unmerge(id: string): void {
    const files = this.pkg(id).mergedFiles ?? [];
    if (files.length === 0) return;
    const packDir = this.dir("pack");
    for (const f of files) fs.rmSync(path.join(packDir, f), { force: true });
    pruneEmptyDirs(packDir);
    this.append({ type: "merge", package: id, files: [], removed: files });
    fs.mkdirSync(packDir, { recursive: true });
    fs.writeFileSync(path.join(packDir, MANIFEST_FILE), this.packManifestText());
  }
  /**
   * The pack's identity. The version is 0.1.0 until the first promotion and 0.1.<n> after the n-th: a change request
   * on a finished job therefore builds, verifies and promotes a pack with a new version (N3).
   */
  private jobIdentity(): { packId: string; title: string; version: string; kernelApi: string; base?: string } {
    const n = this.s.promotions.length;
    const version = n === 0 ? PACK_VERSION : PACK_VERSION.replace(/\d+$/, String(n));
    // E3g: a game on a core names its base, so lint counts only its own lines (when this engine's lint knows the key)
    const base = coreRouteOf(this.s.brief?.concept?.template)?.base;
    const knows = base !== undefined && (this.knowsBase ??= isFakeRunner(this.o.verifier.location) || engineKnowsBase(this.o.verifier.location.engineDir));
    return { packId: this.s.packId ?? "game.unnamed", title: this.s.title ?? this.s.packId ?? "Untitled", version, kernelApi: (this.engineApi ??= kernelApiFor(this.o.verifier.location)), ...(knows ? { base } : {}) };
  }
  private knowsBase: boolean | undefined;

  // ---------- the manifest fields a builder owns (PACK.md, 2026-11-11): footprint, params, on_leave, subject, moments ----------

  private readText(file: string): string | undefined {
    try {
      return fs.readFileSync(file, "utf8");
    } catch {
      return undefined;
    }
  }
  private acceptedSet: Set<string> | undefined;
  /** The optional manifest fields this engine accepts (see ForemanOptions.carriedFields). */
  private accepted(): Set<string> {
    this.acceptedSet ??= new Set(this.o.carriedFields ?? (isFakeRunner(this.o.verifier.location) ? [...CARRIED_FIELDS] : acceptedCarriedFields(this.o.verifier.location.engineDir)));
    return this.acceptedSet;
  }
  private carried(text: string | undefined): Carried {
    const all = carriedOf(text);
    const ok = this.accepted();
    return Object.fromEntries(Object.entries(all).filter(([k]) => ok.has(k))) as Carried;
  }
  /** The paragraph of the builder prompt about the optional manifest fields: only what this engine accepts. */
  private optionalFieldsText(): string {
    const ok = this.accepted();
    const dataRule =
      "Keep every value a player might want to tune (a speed, a size, a count, a time or score limit, a difficulty, a colour strength) in a JSON file of yours under `data/` and read it through the kernel (`ctx.read_json`); do NOT write such values as constants in a script.";
    if (ok.size === 0) {
      return [
        "**Values a player may tune.** " + dataRule,
        "The engine you are verified with does not accept the optional manifest fields (`params`, `footprint`, `on_leave`, `subject`, `moments`) yet: do NOT add them to `pack.json`, lint would refuse the pack. Instead end your answer's file list with one line per tunable value: `TUNABLE: <data file> <dotted path> <min> <max> <step> <label>`.",
      ].join("\n");
    }
    const lines = [
      `There is ONE exception: ${ok.size === 1 ? "one optional field" : `${ok.size} optional fields`} of \`pack.json\` ${ok.size === 1 ? "is" : "are"} yours to write (${[...ok].map((k) => `\`${k}\``).join(", ")}), and the Foreman carries ${ok.size === 1 ? "it" : "them"} through unchanged (it puts back everything else). Add ${ok.size === 1 ? "it" : "them"} to the \`pack.json\` in your working directory; do not touch the other keys. The shape is in the pack contract below (last section) and lint checks it:`,
    ];
    if (ok.has("params")) {
      lines.push(
        "- `params`: **declare what a player may tune.** " +
          dataRule +
          ' For each such value add one entry `{"name", "file", "path", "min", "max", "step", "label"}`: `file` is the JSON file under `data/`, `path` the dotted path of the value in it, `label` a few plain words for a slider. Three to eight good entries are better than every number you have. Add your entries to the list that is there; never remove another package\'s entries.',
      );
    } else lines.push("- " + dataRule + " (This engine does not take `params` in the manifest yet: do not write that key.)");
    const rest = (["subject", "moments", "footprint", "on_leave"] as const).filter((k) => ok.has(k));
    const what: Record<string, string> = {
      subject: "`subject` (the node under the pack's `World` that a picture of this game is about)",
      moments: "`moments` (the frames or events worth a picture)",
      footprint: "`footprint` (the ground the game needs)",
      on_leave: "`on_leave` (what the game does when the player walks away)",
    };
    if (rest.length > 0) lines.push(`- ${rest.map((k) => what[k]).join(", ")}: write ${rest.length === 1 ? "it" : "them"} when your package is the one that knows (usually the root package).`);
    const no = CARRIED_FIELDS.filter((k) => !ok.has(k));
    if (no.length > 0) lines.push(`Do NOT write ${no.map((k) => `\`${k}\``).join(", ")}: this engine's manifest check does not accept ${no.length === 1 ? "it" : "them"} yet.`);
    return lines.join("\n");
  }
  private carriedBaseFile(id: string): string {
    return this.dir("ws", `${id}.carried.json`);
  }
  /** The carried fields pack/ holds now. */
  private packCarried(): Carried {
    return this.carried(this.readText(this.dir("pack", MANIFEST_FILE)));
  }
  /** The carried fields the package's workspace started with (written when the workspace was cut or refreshed). */
  private carriedBase(id: string): Carried {
    return this.carried(this.readText(this.carriedBaseFile(id)));
  }
  /**
   * The carried fields as the builder left them in its workspace's pack.json. A manifest that no longer parses (or
   * was deleted) gives the fields the workspace started with: a broken file must not lose another package's params.
   */
  private wsCarried(id: string): Carried {
    const text = this.readText(path.join(this.wsDir(id), MANIFEST_FILE));
    if (text === undefined) return fs.existsSync(this.wsDir(id)) ? this.carriedBase(id) : this.packCarried();
    try {
      JSON.parse(stripBom(text));
    } catch {
      return this.carriedBase(id);
    }
    return this.carried(text);
  }

  /**
   * The manifest a package's workspace is verified with: the package itself plus everything it depends on (composed
   * by the Foreman), plus the five optional fields exactly as the builder wrote them. The composed part does not
   * depend on what else happened to be merged when the workspace was cut, so it is the same after a resume.
   */
  private wsManifestText(id: string, carried: Carried = this.wsCarried(id)): string {
    const ids = depClosure(this.s.plan, id);
    for (const x of wsMembers(this.host, id)) ids.add(x);
    return manifestText(composeManifest(this.jobIdentity(), this.specsOf(ids), carried));
  }

  private membersFile(id: string): string {
    return this.dir("ws", `${id}.members.json`);
  }
  /**
   * The manifest of pack/ once `id` is merged: every promoted package plus this one, with the optional fields of
   * pack/ and this package's changes to them (three-way, so another package's params survive a stale workspace).
   */
  private packManifestText(plus?: string): string {
    const ids = this.promotedIds();
    if (plus !== undefined) ids.add(plus);
    const carried = plus !== undefined ? mergeCarried(this.carriedBase(plus), this.wsCarried(plus), this.packCarried()) : this.packCarried();
    return manifestText(composeManifest(this.jobIdentity(), this.specsOf(ids), carried));
  }

  /** The last round a package may use (rounds.ts): one round per re-opening by a failed final verification (`finalRounds` counts those per job). */
  private cap(id: string): number {
    return roundCap(this.pkg(id), roundKinds(this.log.events), this.o.roundLimit);
  }

  private async runPackage(id: string): Promise<void> {
    const spec = this.spec(id);
    const first = this.pkg(id);
    let round = first.round;
    // Left running or verifying by a kill: the same round restarts and the log says so.
    // N3b: a round that ended "machine busy" is verified again in the next run; its builder is not run again.
    let resumed = first.state === "running" || first.state === "verifying" || (first.state === "blocked" && first.cause === "machine_busy");
    const wsThere = fs.existsSync(this.wsDir(id)) && fs.existsSync(this.baselineFile(id));
    // If the builder already answered ok for this round, its work is in ws/: verify it, do not pay for it twice.
    let skipBuilder = resumed && first.builtRounds.includes(round) && wsThere;

    for (;;) {
      if (!skipBuilder) {
        await this.gate.wait((reason) => {
          this.append({ type: "package_state", package: id, state: "blocked", round, cause: "budget", detail: reason });
        });
        const cur = this.pkg(id);
        const fresh = round === 1 && !resumed && cur.state === "queued";
        ensureWs(this.host, id, fresh);
        // P10 item 5: starved calls the engine counted in the round before (a round that failed for another reason).
        const before = [resumed ? "resumed" : "", starvedDetail(this.host, id).replace(/ of this round:/, ` of round ${round - 1}:`)].filter(Boolean).join("; ");
        this.append({ type: "package_state", package: id, state: "running", round, ...(before ? { detail: before } : {}) });
        resumed = false;
        const diff = spec.kind === "base" ? undefined : await diffRound(this.gateHost, id, round, this.wsDir(id));
        if (diff === undefined && this.pkg(id).openQuestion !== undefined) return; // H1: the diff's next try asked the person again (a removal)
        const res = spec.kind === "base" ? baseRound(this.host, id, spec, round) : diff ?? (await callBuilder(this.host, id, spec, round)); // E3: the base, and a cartridge diff, are the Foreman's
        if (res.outcome === "ok") this.recordNote(id, round, res.text);
        if (res.outcome === "ok" && this.raiseQuestion(id, round, res.text)) return;
        if (res.outcome !== "ok") {
          const cause: Cause = res.error?.kind === "rate_limit" ? "budget" : BUILDER_CAUSE[res.outcome];
          const why = `builder ${res.outcome}: ${clip(res.error?.message ?? "no detail", 300)}`;
          if (await this.keepAfterCriticRound(id, round, why)) return;
          if (this.isCriticKitRetry(id, round) && (await this.keepEarlier(id, round, why))) return;
          if (res.outcome === "refused" || cause === "budget" || round >= this.cap(id)) {
            if (await this.keepEarlier(id, round, why)) return;
            this.append({ type: "package_state", package: id, state: "failed", round, cause, detail: why });
            this.unmerge(id);
            return;
          }
          round += 1;
          continue;
        }
      }

      // Resumed after the builder answered: if that answer was a question the kill cut off before it was logged,
      // it is still in the transcript, and it still has to be asked.
      if (skipBuilder) this.recordNote(id, round, this.loggedAnswer(id, round));
      if (skipBuilder && this.raiseQuestion(id, round, this.loggedAnswer(id, round))) return;
      const dropped = dropOutOfScope(this.host, id);
      keepMeasures(this.gateHost, id, round, this.wsDir(id)); // N27: the plan's tofu bot is the Foreman's once merged
      const details = [skipBuilder && resumed ? "resumed" : "", dropped.length > 0 ? listDetail("dropped out-of-scope files", dropped) : ""].filter(Boolean);
      this.append({ type: "package_state", package: id, state: "verifying", round, ...(details.length > 0 ? { detail: details.join("; ") } : {}) });
      skipBuilder = false;
      resumed = false;

      let failure: GateFailure | undefined = await coreDataGate(this.gateHost, id, round, this.wsDir(id), mergeSet(this.host, id)); // E3: a cartridge edit is validated first
      for (const a of failure !== undefined ? [] : roundAcceptance(this.s, spec, round)) { // E4b: a diff round keeps lint + the player check
        const vr = await verifyLogged(this.host, a, this.wsDir(id), `${id}-r${round}-${a.verb}`, { package: id, round });
        const bounds = tofuGate(this.gateHost, id, a, vr); // H1e: the plan's tofu bounds are the Foreman's, not the bot's ok
        if (!vr.ok || bounds !== undefined) {
          failure = bounds ?? vr;
          break;
        }
      }
      if (!failure) failure = (await movesRun(this.gateHost, id, round), landGate(this.gateHost, id, round)) ?? (await rateGate(this.gateHost, id, round, this.wsDir(id))) ?? (await this.serialMerge(() => this.mergeAndGate(id, round))); // D27 item 4: a new attack must land (D27b item 23: counted by its own moves test); D27 T3: a rate the person asked for must move
      if (!failure) return;
      if (failure.inconclusive !== undefined) {
        // N3b: no verdict. The round is not lost, the builder gets no feedback for it, and nothing is merged: the
        // package waits (blocked, cause machine_busy) and the job pauses; `resume` verifies the same files again.
        this.busyThisRun.add(id);
        this.starvedByPackage.delete(id);
        this.append({ type: "package_state", package: id, state: "blocked", round, cause: "machine_busy", detail: clip(failure.inconclusive, 900) });
        return;
      }
      if (failure.kitRegression !== undefined) {
        // N3 item 3: the round passed every check but made the kit figures worse without saying why. It is not
        // merged; the package gets the next round with the figures as feedback (a `failed`, then a `queued`).
        this.append({ type: "package_state", package: id, state: "failed", round, cause: "kit_regression", detail: clip(failure.kitRegression, 900) });
        // The critic's extra round gets exactly ONE more round for a kit regression; after that the job goes on.
        if (this.isCriticKitRetry(id, round) && (await this.keepEarlier(id, round, "kit_regression again in the one more round"))) return;
        if (round < this.cap(id)) {
          this.append({ type: "package_state", package: id, state: "queued", round: round + 1, detail: clip(failure.kitRegression, 900) });
          round += 1;
          continue;
        }
        if (await this.keepEarlier(id, round, "kit_regression")) return;
        this.unmerge(id);
        return;
      }
      if (await this.keepAfterCriticRound(id, round, `${failure.verb} (${failure.level}): ${clip(failure.summary, 200)}`)) return;
      if (this.isCriticKitRetry(id, round) && (await this.keepEarlier(id, round, `${failure.verb} (${failure.level}): ${clip(failure.summary, 200)}`))) return;
      if ((blockedByOwner(this.gateHost, id, round, failure) || round >= this.cap(id)) && (await this.keepEarlier(id, round, `${waitsWhy(this.log.events, id, round)}${failure.verb} (${failure.level}): ${clip(failure.summary, 200)}`))) return; // D27b item 24: a script error in another package's file goes to its owner
      if (round >= this.cap(id)) {
        this.append({
          type: "package_state",
          package: id,
          state: "failed",
          round,
          cause: "verify_failed",
          detail: clip([`${failure.verb} (${failure.level}) did not pass after ${round} rounds: ${failure.summary}`, starvedDetail(this.host, id)].filter(Boolean).join(". "), 600),
        });
        this.unmerge(id);
        return;
      }
      round += 1;
    }
  }

  /** A builder that ends its answer with a `QUESTION:` line is not done: the package waits for the player. */
  private raiseQuestion(id: string, round: number, text: string | undefined): boolean {
    const question = /^QUESTION:\s*(.+)$/m.exec(text ?? "")?.[1]?.trim();
    if (!question) return false;
    // Already asked and answered (the answer is newer than this run): do not ask again.
    const events = this.log.events;
    const runAt = [...events].reverse().find((e) => e.type === "builder_run" && e.package === id && e.round === round && e.outcome === "ok")?.seq ?? 0;
    if (events.some((e) => e.type === "answer" && e.package === id && e.seq > runAt)) return false;
    const before = answeredThisChange(events, id, runAt); // H1d: one question per change, then routing or plain words
    if (before !== undefined && runAt > 0) return askedAgain(this.gateHost, jobCore(this.gateHost), id, round, question, before), true;
    if (!events.some((e) => e.type === "question" && e.package === id && e.seq > runAt)) for (const q of ownTestAnswer(this.s.plan, id, round, plainQuestion(question)) ?? [{ type: "question", package: id, text: plainQuestion(question) }]) this.append(q as Parameters<JobLog["append"]>[0]); // D27b item 26: a question about the Foreman's own test is the Foreman's
    this.append({ type: "package_state", package: id, state: "blocked", round, cause: "question", detail: clip(question, 200) });
    return true;
  }

  /** The text of the last ok builder answer for a round, read back from its transcript. */
  private loggedAnswer(id: string, round: number): string | undefined {
    const run = [...this.log.events].reverse().find((e) => e.type === "builder_run" && e.package === id && e.round === round && e.outcome === "ok");
    if (!run || run.type !== "builder_run" || run.transcript === undefined) return undefined;
    try {
      const t = JSON.parse(fs.readFileSync(this.dir(run.transcript), "utf8")) as { result?: { text?: unknown } };
      return typeof t.result?.text === "string" ? t.result.text : undefined;
    } catch {
      return undefined;
    }
  }

  /** Merges are one at a time: the candidate that is verified is exactly what pack/ becomes. */
  private serialMerge<T>(fn: () => Promise<T>): Promise<T> {
    const next = this.mergeChain.then(fn, fn);
    this.mergeChain = next.catch(() => {});
    return next;
  }

  /**
   * Builds the candidate (pack/ plus this package's in-scope files), verifies it at V0 to V2, and only then
   * copies the files into pack/ and writes `merge` and `promoted`. pack/ never holds unverified files.
   */
  private async mergeAndGate(id: string, round: number): Promise<GateFailure | undefined> {
    const files = mergeSet(this.host, id);
    const ws = this.wsDir(id);
    const hadMerged = (this.pkg(id).mergedFiles ?? []).length > 0;
    // Files this package merged in an earlier round (a round after a milestone sent it back) and has deleted since
    // are removed too: the baseline predates them, so removedSet alone would leave them in pack/.
    const dropped = (this.pkg(id).mergedFiles ?? []).filter((f) => !fs.existsSync(path.join(ws, f)));
    const removed = [...new Set([...removedSet(this.host, id), ...dropped])].sort().filter((f) => fs.existsSync(path.join(this.dir("pack"), f)));
    const packDir = this.dir("pack");
    const candidate = this.dir("ws", `_candidate_${id}`);
    const manifest = this.packManifestText(id);
    fs.rmSync(candidate, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 }); // WP-09-07
    copyDir(packDir, candidate);
    for (const f of files) {
      fs.mkdirSync(path.dirname(path.join(candidate, f)), { recursive: true });
      fs.copyFileSync(path.join(ws, f), path.join(candidate, f));
    }
    for (const f of removed) fs.rmSync(path.join(candidate, f), { force: true });
    fs.writeFileSync(path.join(candidate, MANIFEST_FILE), manifest);
    const kitBefore = kitFiguresBefore(this.host, id, round);
    try {
      for (const a of PACK_GATE) {
        const vr = await verifyLogged(this.host, a, candidate, `${id}-r${round}-pack-${a.verb}`, { round, after: id });
        if (!vr.ok) return vr;
        // The pack the runner loaded must be the pack this job was created for, from the first merge on.
        const seen = vr.report?.["pack"];
        if (a.verb === "lint" && typeof seen === "string" && seen !== this.s.packId) {
          return { ...vr, ok: false, summary: `the runner reports pack id "${seen}" but this job was created for "${this.s.packId ?? "?"}": the merge is refused` };
        }
        if (a.verb === "lint") {
          const worse = kitRegression(this.host, id, round, kitBefore, vr, candidate);
          if (worse !== undefined) return { ...vr, ok: false, summary: worse, kitRegression: worse };
        }
      }
      // P10 item 1: after a change, every test of the pack runs on the candidate before it becomes pack/.
      for (const t of fastMerge(this.s, files) ? [] : packTestsFor(this.gateHost, id, candidate, hadMerged)) { // E4b: none for a data-only change
        const bad = await packTest(this.gateHost, id, round, t, candidate);
        if (bad !== undefined) return bad;
      }
    } finally {
      fs.rmSync(candidate, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 }); // WP-09-07
    }
    for (const f of files) {
      fs.mkdirSync(path.dirname(path.join(packDir, f)), { recursive: true });
      fs.copyFileSync(path.join(ws, f), path.join(packDir, f));
    }
    for (const f of removed) fs.rmSync(path.join(packDir, f), { force: true });
    pruneEmptyDirs(packDir);
    fs.mkdirSync(packDir, { recursive: true });
    fs.writeFileSync(path.join(packDir, MANIFEST_FILE), manifest);
    this.append({ type: "merge", package: id, files, ...(removed.length > 0 ? { removed } : {}) });
    for (const e of drawnHandoffs(this.log.events, id, afterMerge(this.s.plan, this.log.events, id, round, files, (this.pkg(id).changes ?? []).at(-1), coreHintOf(this.s.plan, jobCore(this.gateHost), (...p) => this.dir(...p))))) this.append(e as Parameters<JobLog["append"]>[0]); for (const e of [...narrowedNotes(this.log.events, id, round), ...botsDone(this.log.events, id, round), ...copiedTextEvents(this.s.plan, this.log.events, id, round)]) this.append(e as Parameters<JobLog["append"]>[0]); // H1f: what a yes widened; H1g: the rest of a half-made change goes on; D27 T3 44: a narrowed ask is NOT made; 34: a rivals' part the owner made needs no round; 45: a copy of another package's text goes back once
    const starved = starvedDetail(this.host, id);
    this.append({ type: "package_state", package: id, state: "promoted", round, ...(starved ? { detail: starved } : {}) });
    // N3: a package that was merged before and is merged again has changed under the packages that depend on it.
    if (hadMerged && fastMerge(this.s, files) && !removedInRound(this.log.events, id, round)) { // D27: a removal re-verifies the dependants
      // E4b: a data-only change: the dependants' files and the milestone's look did not change (fastchange.ts)
      this.append({ type: "note", package: id, round, text: clip(mergeNote(files, dependants(this.s.plan, id)), 1000) });
      return undefined;
    }
    if (hadMerged) await this.reverifyDependants(id);
    await this.maybeMilestone(this.spec(id).milestone, id);
    return undefined;
  }

  // ---------- P10 item 5: what the machine did to a round ----------

  private readonly starvedByPackage = new Map<string, { stalls: number; ms: number; runs: number }>();

  // ---------- N3: re-opening a finished package ----------

  /** A promoted package goes back to work: `reopened`, then `queued` at the next round with the reason as feedback. */
  private reopen(id: string, reason: string, detail: string): void {
    const round = this.pkg(id).round + 1;
    this.append({ type: "reopened", package: id, reason: clip(reason, 600) });
    this.append({ type: "package_state", package: id, state: "queued", round, detail: clip(detail, 1500) });
  }

  /** A `reopened` whose `queued` is missing (a kill between the two events): write the `queued` now. */
  private requeueReopened(): void {
    for (const id of this.s.order) {
      const p = this.pkg(id);
      if (p.roundBase === undefined || p.roundBase !== p.round + 1 || p.state === "queued" || p.state === "running" || p.state === "verifying") continue;
      this.append({ type: "package_state", package: id, state: "queued", round: p.roundBase, detail: clip(requeueDetail(this.log.events, this.s, id), 1500) });
    }
  }

  private rootId(): string {
    return this.s.plan.find((p) => p.deps.length === 0)?.id ?? (this.s.order[0] as string);
  }

  /** E4: what grow.ts needs of this Foreman; the planner's input is built as for a re-plan. State is read live. */
  private get growHost(): GrowHost {
    const state = (): JobState => this.s;
    const model = this.o.plannerModel ?? this.o.model;
    const input = (): PlannerInput | undefined => {
      const s = this.s;
      if (!s.brief || !s.sentence || !s.packId || !s.title) return undefined;
      const api = this.kernelApiText();
      return { sentence: s.sentence, packId: s.packId, title: s.title, brief: s.brief, packContract: this.packContract, ...(api !== undefined ? { kernelApi: api } : {}),
        existing: existingText(this.refDir()), cards: cardsPlannerText(this.refDir()), builderTimeoutMs: this.o.builderTimeoutMs };
    };
    return {
      get s() {
        return state();
      },
      builder: this.o.builder,
      ...(model ? { model } : {}),
      limits: { ...(this.o.plannerTimeoutMs !== undefined ? { timeoutMs: this.o.plannerTimeoutMs } : {}), verbs: this.verbs ?? verbsFor(this.o.verifier.location), ...cardLimits(this.refDir()) },
      plannerInput: input,
      append: (body) => this.append(body),
      logGenerateCalls: (calls, m) => this.logGenerateCalls(calls, m),
    };
  }

  /** One line per package for the critic and the "who owns this" question. */
  private packageLines(): PackageLine[] {
    return this.s.plan.map((p) => {
      const merged = this.pkg(p.id).mergedFiles ?? [];
      return { id: p.id, title: p.title, milestone: p.milestone, deps: p.deps, files: merged.length > 0 ? merged : p.scope };
    });
  }

  /**
   * After a finished package was merged AGAIN: the acceptance of every promoted package that depends on it is run
   * once more, now on the merged pack. One that still passes is left alone; one that fails is re-opened with the
   * failing report as feedback, and only then rebuilt.
   */
  private async reverifyDependants(id: string): Promise<void> {
    const packDir = this.dir("pack");
    for (const d of dependants(this.s.plan, id)) {
      const p = this.pkg(d);
      if (p.state !== "promoted") continue;
      let failure: VerifyResult | undefined;
      for (const a of this.spec(d).acceptance) {
        const vr = await verifyLogged(this.host, a, packDir, `${d}-r${p.round}-reverify-${a.verb}`, { package: d, round: p.round });
        if (!vr.ok) {
          failure = vr;
          break;
        }
      }
      // N3b: "machine busy" is no verdict; the final verification runs every check on the whole pack again.
      if (failure && (failure as Verified).inconclusive !== undefined) continue;
      if (failure) {
        const why = `${failure.verb} (${failure.level}) now fails on the merged pack: ${clip(failure.summary, 300)}`;
        this.reopen(d, `its dependency ${id} was changed and merged again, and ${why}`, `${DEP_CHANGED}: package ${id}, which yours depends on, was changed and merged again after your package was finished. Your acceptance check ${why}`);
      }
    }
  }

  /**
   * A package that was finished, went back to work (a change request, the critic, a changed dependency) and did not
   * pass within its rounds: the job is not thrown away for it. The files merged before stay in pack/ (they were
   * verified), the package is `promoted` again, and the `detail` says that the change was not made.
   */
  private async keepEarlier(id: string, round: number, why: string): Promise<boolean> {
    const p = this.pkg(id);
    const sentBack = p.roundBase !== undefined || hadCriticRound(roundKinds(this.log.events), id);
    if (!sentBack || (p.mergedFiles ?? []).length === 0) return false;
    this.append({ type: "package_state", package: id, state: "promoted", round, detail: clip(`re-opened, but no round passed (${why}); the files merged before it stay in pack/ and ${why.startsWith("waits for ") ? "the change runs again once that fix is merged" : "the change was NOT made"}`, 500) }); dropWorkspaces(this.gateHost, [id]); // D27b item 41: its unmade round leaves no trace in its workspace
    await this.maybeMilestone(this.spec(id).milestone, id);
    return true;
  }

  // ---------- N3 item 3: kit use cannot fall silently ----------

  private kitFile(id: string): string {
    return this.dir("ws", `${id}.kit.json`);
  }

  // ---------- milestones: captures, then the V5 critic, then the event ----------

  /**
   * The PREVIOUS milestone (the last one in the log), when every capture here is byte-identical to its capture of
   * the same camera and frame (JOB.md, second round). Different frames or cameras cannot be compared and do not count.
   */
  private identicalToPrevious(m: Milestone, captures: string[]): string | undefined {
    const tail = (rel: string, milestone: string): string => path.basename(rel).slice(milestone.length);
    // L2b: only the first test's shot (<m>-<cam>-f<frame>.png) is the same every milestone; a package's own bot is not.
    const firstShot = (list: string[], ms: string): string[] => list.filter((c) => /^-[a-z0-9_]+-f\d+\.png$/.test(tail(c, ms)));
    captures = firstShot(captures, m);
    const prev = [...this.s.milestones].reverse().find((x) => x.milestone !== m); // 21 Nov: not a revise round's own earlier look
    if (captures.length === 0 || !prev || firstShot(prev.captures, prev.milestone).length !== captures.length) return undefined;
    const same = captures.every((c) => {
      const twin = prev.captures.find((p) => tail(p, prev.milestone) === tail(c, m));
      return twin !== undefined && fs.existsSync(this.dir(twin)) && hashFile(this.dir(twin)) === hashFile(this.dir(c));
    });
    return same ? prev.milestone : undefined;
  }

  /**
   * JOB.md (second round): captures are taken at 25 % and 75 % of the frame at which the first bot finished in its
   * last passing report, so the image shows the game in play; 120 and 480 when there is no such report.
   */
  captureFramesFor(bot: string | undefined): number[] {
    if (this.o.captureFrames) return this.o.captureFrames;
    const f = bot !== undefined ? botFinish(this.jobDir, this.log.events, bot) : undefined;
    return f !== undefined ? [Math.max(1, Math.round(f * 0.25)), Math.max(2, Math.round(f * 0.75))] : [120, 480];
  }

  /** A package left `failed` with cause no_visible_change and rounds to spare (a kill between the two events): next round. */
  private requeueNoVisibleChange(): void {
    for (const id of this.s.order) {
      const p = this.pkg(id);
      if (p.state === "failed" && (p.cause === "no_visible_change" || p.cause === "kit_regression") && p.round < this.cap(id)) {
        this.append({ type: "package_state", package: id, state: "queued", round: p.round + 1, detail: p.detail ?? NO_VISIBLE_CHANGE });
      }
    }
  }

  /**
   * True for the round that follows a kit regression in the critic's extra round. JOB.md lets the critic cost one
   * round; a kit regression in it gives one more (N3 item 3), and after that one the job continues whatever happens.
   */
  private isCriticKitRetry(id: string, round: number): boolean {
    return roundKindOf(this.log.events, id, round) === "critic_kit_retry";
  }

  private isCriticRound(id: string, round: number): boolean {
    return roundKindOf(this.log.events, id, round) === "critic";
  }

  /**
   * JOB.md: after the critic's extra round the job continues whatever happens. If that round does not produce a
   * verified merge, the package stays as it was merged before it (pack/ never changed), and the milestone is written.
   */
  private async keepAfterCriticRound(id: string, round: number, why: string): Promise<boolean> {
    if (!this.isCriticRound(id, round)) return false;
    this.append({ type: "package_state", package: id, state: "promoted", round, detail: clip(`the extra round after the critic did not pass (${why}); the files merged before it stay in pack/`, 400) });
    await this.maybeMilestone(this.spec(id).milestone, id);
    return true;
  }

  /** The deviations a builder states under `DEVIATIONS:` become a `note` event (once per builder run). */
  private recordNote(id: string, round: number, text: string | undefined): void {
    const note = parseDeviations(text);
    if (note === undefined) return;
    const events = this.log.events;
    const runAt = [...events].reverse().find((e) => e.type === "builder_run" && e.package === id && e.round === round && e.outcome === "ok")?.seq ?? 0;
    if (events.some((e) => e.type === "note" && e.package === id && e.round === round && e.seq > runAt)) return;
    this.append({ type: "note", package: id, round, text: note });
  }

  /** The notes of every package this one depends on (directly or through another): part of its brief. */
  private depNotesText(id: string): string {
    const deps = depClosure(this.s.plan, id);
    deps.delete(id);
    const notes = this.s.notes.filter((n) => deps.has(n.package) && !n.text.startsWith(FOREMAN_NOTE));
    if (notes.length === 0) return "None stated: build against the contracts as written.";
    return [
      "The builders of these packages said they did NOT follow their contract to the letter. Where a note and a contract disagree, the note is what the files in your working directory really do:",
      ...notes.map((n) => `- ${n.package} (round ${n.round}): ${clip(n.text, 3000).replace(/\n/g, "\n  ")}`),
    ].join("\n");
  }

  private async catchUpMilestones(): Promise<void> {
    const seen = new Set<string>();
    for (const p of this.s.plan) {
      if (seen.has(p.milestone)) continue;
      seen.add(p.milestone);
      const members = this.s.plan.filter((x) => x.milestone === p.milestone);
      const last = [...members].reverse().find((x) => this.pkg(x.id).state === "promoted");
      if (last) await this.maybeMilestone(p.milestone, last.id);
    }
  }

  private maybeMilestone(m: Milestone, lastPackage: string): Promise<void> {
    const next = this.milestoneBusy.then(() => this.runMilestone(m, lastPackage));
    this.milestoneBusy = next.catch(() => {});
    return next;
  }

  /**
   * JOB.md: when the last package of a milestone is merged, `capture` for each declared camera (with the first bot
   * playing), then the V5 critic on those images, then `milestone` with the capture paths. A capture that fails is
   * tried once more (the window can die in the graphics driver under GPU load); the critic does not gate the job.
   */
  private async runMilestone(m: Milestone, lastPackage: string): Promise<void> {
    const members = this.s.plan.filter((p) => p.milestone === m).map((p) => p.id);
    if (members.length === 0 || !members.every((x) => this.pkg(x).state === "promoted")) return;
    // N3: a revise round for this milestone went to another package (the one the critic named) and is not over yet.
    const stillOut = this.log.events.some((e) => e.type === "reopened" && isCriticReopenFor(e.reason, m) && this.s.packages[e.package] !== undefined && !["promoted", "failed"].includes(this.pkg(e.package).state));
    if (stillOut) return;
    // JOB.md 2026-11-21, the quality loop (quality_state.ts decides from the log, quality.ts acts).
    const q = qualityNext(this.log.events, m, members);
    if (q.next === "closed" || q.next === "held") return;
    if (q.next === "send") return sendBack(this.gateHost, m, members, lastPackage, q.round, { ...q.look, verdict: verdictOfLook(this.gateHost, q.look) }, q.note);
    let cameras: string[] = [];
    let tests: string[] = [];
    try {
      const mf = readManifest(this.dir("pack"));
      cameras = mf.cameras;
      tests = mf.tests;
    } catch {
      /* no manifest: no captures */
    }
    const shots = planShots(this.s.plan, this.log.events, members, tests, (b) => botFinish(this.jobDir, this.log.events, b), this.o.captureFrames, (b) => botMoments(this.jobDir, this.log.events, b), templateOf(this.s.brief?.concept?.template?.id)?.filmFirst); // N4 rounds 8, 16: film the exchange, its signature contacts first
    const film = await filmLook(this.gateHost, m, shots, cameras, lastPackage, this.o.strips !== false && stripsOn(this.verbs), hudOn(this.verbs)); // H1: filmed as a person sees it
    const { captures, notes } = film;
    // Rendering is deterministic, so a milestone that changed nothing a camera can see gives the very same bytes
    // as the milestone before it. Seen in the first real job: an art pass that passed V0 to V3 and drew nothing.
    const sameAs = this.identicalToPrevious(m, captures);
    if (sameAs !== undefined && m === "art_pass") {
      // JOB.md: an art pass that changed nothing a camera can see fails that round; its packages go to the next one
      // with this as the feedback. No `milestone` event is written: the milestone has not been reached.
      const detail = `${NO_VISIBLE_CHANGE}: every capture of the art_pass milestone (${captures.map((c) => path.basename(c)).join(", ")}) is byte-identical to the "${sameAs}" milestone's capture of the same camera and frame. An art pass must change what the camera sees.`;
      for (const id of members) {
        const round = this.pkg(id).round;
        this.append({ type: "package_state", package: id, state: "failed", round, cause: "no_visible_change", detail: clip(detail, 600) });
        if (round < this.cap(id)) this.append({ type: "package_state", package: id, state: "queued", round: round + 1, detail: clip(detail, 600) });
        else this.unmerge(id);
      }
      return;
    }
    if (sameAs !== undefined) notes.push(`NO VISIBLE CHANGE: every capture is byte-identical to the "${sameAs}" milestone's (same camera, same frame)`);
    await decideLook(this.gateHost, m, members, lastPackage, film, shots, q.round, notes);
  }

  // ---------- builder calls ----------

  // ---------- the end of a job ----------

  private async finish(): Promise<boolean> {
    // Promoted already and pack/ has not changed since: nothing to verify or promote again. A merge after the last
    // promotion (a change request) goes through the whole final verification and a NEW promotion.
    if (this.s.promoted && (!this.s.mergedSincePromotion || packIsLastPromotion(this.gateHost))) {
      const unmade = this.s.changes.length > 0 ? "; no merge since the last promotion (a change that was asked for was not made: see the package's detail)" : "";
      this.endJob("done", `all packages promoted${unmade}`);
      return false;
    }
    const nth = this.s.promotions.length + 1;
    const packDir = this.dir("pack");
    let tests: string[] = [];
    try {
      tests = readManifest(packDir).tests;
    } catch {
      /* lint below reports a broken manifest */
    }
    // The whole pack once more, now through V4: every bot the manifest lists must play the game to its end.
    // E5 (25 Nov): a game on a core is held to what its base is held to; the base (thirdjam's whole match) fails the
    // invariants frame budgets by itself, so the final verification of every core game would fail on it.
    const core = coreRouteOf(this.s.brief?.concept?.template) !== undefined;
    const final: Acceptance[] = [
      ...PACK_GATE,
      ...(core ? [] : [{ level: "V3", verb: "invariants", args: [] } as Acceptance]),
      ...tests.map((t): Acceptance => ({ level: "V4", verb: "bot", args: [`--test=${t}`] })),
    ];
    const fast = fastPromotion(this.s, this.log.events); // E4b: every merge since the last promotion was data only
    if (fast) this.append({ type: "note", package: this.lastReopened(), round: this.pkg(this.lastReopened()).round, text: FINAL_NOTE });
    for (const a of fast ? fastFinal(final) : final) {
      const stem = a.verb === "bot" ? `final-bot-${path.basename(a.args[0] ?? "x", ".gd")}` : `final-${a.verb}`;
      const vr = await verifyLogged(this.host, a, packDir, stem, { round: 1 });
      if (!vr.ok && vr.inconclusive !== undefined) {
        // N3b: the machine was busy during the final verification: the job waits, it has not failed.
        this.append({ type: "job_state", state: "paused", reason: clip(`machine busy: the final verification (${a.verb}) was inconclusive; resume when the machine is free. ${vr.inconclusive}`, 600) });
        return false;
      }
      if (!vr.ok) {
        // P10 item 2: after a change (an earlier promotion exists) the failure goes back to a package while rounds
        // are left; when they are spent the change was not made and the job ends on the earlier promotion.
        const back = sendBackFinal(this.gateHost, a, vr);
        if (back === "sent") return true;
        if (back === "spent") {
          const p = this.s.promoted;
          this.endJob("done", clip(`the change was NOT made: the final verification still fails at ${a.verb} (${vr.level}) after ${finalSent(this.gateHost)} round(s) that it sent back to a package (limit ${finalLimit(this.gateHost)}); the job ends on the earlier promotion ${p?.packId ?? "?"} ${p?.version ?? "?"} (${p?.dest ?? "?"}), which is untouched and still the pack to play.${restoreLastPromotion(this.gateHost)} Last failure: ${vr.summary}`, 900));
          return false;
        }
        this.endJob("failed", clip(`final verification failed at ${a.verb} (${vr.level}): ${vr.summary}`, 400), true);
        return false;
      }
    }
    const hands = fast ? { rows: [], failure: "" } : await runHandChecks(this.gateHost, packDir); // lane C2: the card's hand checks (handcheck.ts)
    if ("inconclusive" in hands && hands.inconclusive !== undefined) return this.append({ type: "job_state", state: "paused", reason: clip(`machine busy: the hand check was inconclusive; resume when the machine is free. ${hands.inconclusive}`, 600) }), false; // WP-09-08
    if (hands.failure) return sendBackHands(this.gateHost, hands.rows) || (this.endJob("failed", clip(hands.failure, 700), true), false);
    // N3: a pack that is promoted AGAIN (after a change request) is photographed first, so that whoever asked for the
    // change can look at it: the declared cameras at the usual frames, into captures/promotion<n>-<cam>-f<frame>.png.
    // No critic, no gate; the paths are in a `note` on the package that was re-opened last.
    const owner = this.lastReopened();
    const shots = await this.captureSet(`promotion${nth}`, nth > 1 ? owner : undefined, tests[0], fast || nth === 1); // H1e: a first promotion takes ONE picture (the window check), part of the final checks
    const errs = promotionErrors(this.gateHost, `promotion${nth}`); // H1d: the game in a window throws script errors
    await afterPromotionPictures(this.gateHost, nth, shots, { bot: tests[0], frames: this.captureFramesFor(tests[0]), verbs: this.verbs, fast, owner }); // WP-09-02 seam; WP-09-13: the screen read
    if (errs !== undefined) return this.endJob("failed", clip(`promotion refused: ${errs}. ${nth > 1 ? `Earlier version v${this.s.promoted?.version ?? "?"} stays the one to play.` : "Nothing was promoted."}`, 900), true), false;
    if (nth > 1) {
      for (const n of [...finalLandNotes(this.gateHost), ...earlierUnmade(this.log.events, owner, this.pkg(owner).round)]) this.append(n); // D27 item 4: a move handed on is judged by the final bot run; D27b item 42: an earlier change that ended NOT made is told
      this.append({ type: "note", package: owner, round: this.pkg(owner).round, text: whatChangedNote(this.log.events, this.jobIdentity().version, removedSince(path.resolve(this.jobDir, this.s.promotions.at(-1)?.dest ?? "pack"), this.dir("pack")), changedFiles(path.resolve(this.jobDir, this.s.promotions.at(-1)?.dest ?? "pack"), this.dir("pack"))) }); // E3f: one line for Create; H1: each removal on its own line; D27 11: only files that changed
      if (shots.length > 0) this.append({ type: "note", package: owner, round: this.pkg(owner).round, text: `${FOREMAN_NOTE}pictures of the pack as it is promoted the ${nth}${nth === 2 ? "nd" : nth === 3 ? "rd" : "th"} time (after the change): ${shots.join(", ")}` });
    }
    if (this.o.promote) {
      // JOB.md (second round): promotion goes to <job>/promoted/<pack id>/ by default, and also when the engine
      // directory was asked for but cannot be written, so a job can always end `promoted`.
      const engineDir = this.o.verifier.location.engineDir;
      const asked = this.o.promoteTo ?? "job";
      const toEngine = asked === "engine" && engineWritable(engineDir);
      let pr;
      try {
        // N3: an earlier promotion under the job directory is never overwritten. The first goes to promoted/<pack id>/
        // (as before), the n-th to promoted/<pack id>@<version>/ beside it; the last `promoted` event names the
        // current one. The engine's packs/ holds one pack per id, so there the newer one replaces the older.
        const dirName = nth > 1 ? `${this.s.packId ?? "pack"}@${this.jobIdentity().version}` : undefined;
        pr = toEngine ? promotePack(packDir, engineDir, this.s.packId) : promotePack(packDir, this.jobDir, this.s.packId, "promoted", dirName);
      } catch (e) {
        this.endJob("failed", clip(`promotion refused: ${e instanceof Error ? e.message : String(e)}`, 400));
        return false;
      }
      this.append({ type: "promoted", packId: pr.packId, version: pr.version, dest: pr.dest });
      const where = toEngine ? "into the engine (packs/)" : `under the job directory (${pr.dest})${asked === "engine" ? "; the engine directory is not writable" : ""}`;
      this.endJob("done", `pack verified V0 to V4 and promoted ${where}${nth > 1 ? ` (promotion ${nth} of this job; the earlier one is kept)` : ""}`);
    } else {
      this.endJob("done", "pack verified V0 to V4; promotion was not requested");
    }
    return false;
  }

  /**
   * Captures of pack/ for every declared camera at the usual frames, named <label>-<cam>-f<frame>.png. Each is a
   * `verify` event (capture, V5); a capture that fails is tried once more and then left out. Returns the paths.
   */
  /** The package re-opened last (a change's owner), else the first of the plan. */
  private lastReopened(): string {
    const last = [...this.log.events].reverse().find((e) => e.type === "reopened");
    return last && last.type === "reopened" && this.s.packages[last.package] ? last.package : (this.s.order[0] as string);
  }

  private async captureSet(label: string, after: string | undefined, bot: string | undefined, one = false): Promise<string[]> {
    const packDir = this.dir("pack");
    let cameras: string[] = [];
    try {
      cameras = readManifest(packDir).cameras;
    } catch {
      /* no manifest: no captures */
    }
    const out: string[] = [];
    for (const cam of one ? cameras.slice(0, 1) : cameras) {
      for (const frame of one ? this.captureFramesFor(bot).slice(0, 1) : this.captureFramesFor(bot)) { // E4b: ONE look for a data-only change
        const file = this.dir("captures", `${label}-${cam}-f${frame}.png`);
        let ok = false;
        for (let attempt = 1; attempt <= 2 && !ok; attempt++) {
          fs.mkdirSync(path.dirname(file), { recursive: true });
          fs.rmSync(file, { force: true });
          const vr = await this.o.verifier.run({
            verb: "capture",
            args: [`--cam=${cam}`, `--frame=${frame}`, `--out=${toPosix(file)}`, `--res=${this.o.captureRes ?? "1280x720"}`, ...(bot !== undefined ? [`--test=${bot}`] : []), ...hudArgs(hudOn(this.verbs))], // H1: the person sees the HUD
            packDir,
            reportFile: this.reportPath(`${label}-capture-${cam}-f${frame}`),
          });
          ok = vr.ok && fs.existsSync(file);
          this.append({ type: "verify", round: 1, level: vr.level, verb: vr.verb, ok, report: this.rel(vr.reportFile), ...(vr.exitCode !== undefined ? { exitCode: vr.exitCode } : {}), ...(after !== undefined ? { after } : {}) });
        }
        if (ok) out.push(this.rel(file));
      }
    }
    return out;
  }

  /** The end of a job. The reducer closes the budget's derived state on this event (joblog.ts). */
  private endJob(state: "done" | "failed", reason: string, unmade = false): void {
    // unmade: an ending without a promotion; after a change, pack/ goes back to the last promotion first (unmade.ts).
    const restored = unmade ? restoreLastPromotion(this.gateHost) : "";
    this.append({ type: "job_state", state, reason: restored ? `${reason} The change was NOT made.${clip(restored, 400)}` : reason });
  }

  /**
   * Dry check: the builder prompt of every package of the plan, assembled exactly as a run would assemble it for the
   * package's current round (reference copy prepared, composed manifest, notes of dependencies, self-check
   * commands). No builder is called and no event is written.
   */
  previewBuilderPrompts(only?: string): { package: string; round: number; prompt: string }[] {
    this.log = JobLog.open(this.jobDir, this.o.now ? { now: this.o.now } : {});
    this.o.verifier.home = this.log.state.lot !== undefined ? "village" : "create"; // H2c, as run() sets it
    try {
      if (this.s.plan.length === 0) throw new ForemanError(`job ${this.s.job} has no plan_set yet (run \`foreman plan\`)`);
      this.prepareReference();
      return this.s.plan
        .filter((p) => only === undefined || p.id === only)
        .map((p) => {
          const round = this.pkg(p.id).round;
          const derived = deriveBashAllowlist(this.o.verifier.location, p.acceptance.map((x) => ({ ...x, args: this.o.verifier.argsFor(x.verb, x.args) })), this.wsDir(p.id), this.dir("reports", `self-${p.id}`));
          return { package: p.id, round, prompt: buildPrompt(this.host, p.id, p, round, derived.commands) };
        });
    } finally {
      this.log.close();
    }
  }
}
