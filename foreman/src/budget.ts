// Budget policy: when the Foreman may spend tokens. Pauses and resumes are `budget` events in the log.
import type { BudgetPolicy, JobEvent } from "./events.js";
import type { ForemanOptions } from "./options.js";
import { weightedTokens, type JobLog, type JobState } from "./joblog.js";

export interface BudgetDeps {
  now: () => Date;
  sleep: (ms: number) => Promise<void>;
  /** For only_while_playing: whether the player is in the world right now. Phase 3 supplies the real signal. */
  isPlaying?: () => boolean;
}

export type BudgetVerdict = { allowed: true } | { allowed: false; reason: string; waitMs: number };

const HOUR = 3_600_000;

export function parseWindow(limit: unknown): { from: number; to: number } | undefined {
  const m = /^(\d{1,2}):(\d{2})-(\d{1,2}):(\d{2})$/.exec(typeof limit === "string" ? limit : "22:00-07:00");
  if (!m) return undefined;
  const from = Number(m[1]) * 60 + Number(m[2]);
  const to = Number(m[3]) * 60 + Number(m[4]);
  if (from >= 1440 || to >= 1440 || from === to) return undefined;
  return { from, to };
}

/** Pure decision from the policy, the derived state (its token ledger) and the clock. */
export function budgetVerdict(policy: BudgetPolicy | undefined, state: JobState, deps: Pick<BudgetDeps, "now" | "isPlaying">): BudgetVerdict {
  if (!policy) return { allowed: true };
  const now = deps.now().getTime();
  switch (policy.kind) {
    case "tokens_per_hour": {
      if (typeof policy.limit !== "number") return { allowed: true };
      const recent = state.tokenLedger
        .map((e) => ({ t: Date.parse(e.ts), tokens: e.tokens }))
        .filter((e) => e.t > now - HOUR)
        .sort((a, b) => a.t - b.t);
      let used = recent.reduce((a, e) => a + e.tokens, 0);
      if (used < policy.limit) return { allowed: true };
      const total = used;
      let waitUntil = now;
      for (const e of recent) {
        used -= e.tokens;
        waitUntil = e.t + HOUR;
        if (used < policy.limit) break;
      }
      return {
        allowed: false,
        reason: `tokens_per_hour: ${total} tokens used in the last hour, limit ${policy.limit}`,
        waitMs: Math.max(1, waitUntil - now + 1),
      };
    }
    case "only_while_playing": {
      if (deps.isPlaying?.() ?? false) return { allowed: true };
      return { allowed: false, reason: "only_while_playing: the player is not in the world", waitMs: 5000 };
    }
    case "overnight": {
      const w = parseWindow(policy.limit);
      if (!w) return { allowed: false, reason: `overnight: limit ${JSON.stringify(policy.limit)} is not "HH:MM-HH:MM"`, waitMs: 60_000 };
      const d = deps.now();
      const minute = d.getHours() * 60 + d.getMinutes();
      const inside = w.from < w.to ? minute >= w.from && minute < w.to : minute >= w.from || minute < w.to;
      if (inside) return { allowed: true };
      const until = (w.from - minute + 1440) % 1440;
      return {
        allowed: false,
        reason: `overnight: outside the window ${typeof policy.limit === "string" ? policy.limit : "22:00-07:00"}`,
        waitMs: Math.max(1000, until * 60_000 - d.getSeconds() * 1000),
      };
    }
  }
}

/** Policy with no limit: what a `budget` event names when a rate limit pauses a job that has no policy set. */
export const NO_POLICY: BudgetPolicy = { kind: "tokens_per_hour" };

/**
 * One gate per job. Every builder call passes through `wait()`. A pause is written once however many packages
 * are waiting, and so is the resume.
 */
export class BudgetGate {
  private pause: Promise<void> | undefined;

  constructor(
    private readonly policy: BudgetPolicy | undefined,
    private readonly log: JobLog,
    private readonly deps: BudgetDeps,
  ) {}

  get paused(): boolean {
    return this.pause !== undefined;
  }

  /** Resolves when spending is allowed. `onBlocked` runs once if the caller has to wait. */
  async wait(onBlocked?: (reason: string) => void): Promise<void> {
    let told = false;
    for (;;) {
      if (!this.pause) {
        const v = budgetVerdict(this.policy, this.log.state, this.deps);
        if (v.allowed) return;
        this.startPause(v.reason, async () => {
          for (;;) {
            const again = budgetVerdict(this.policy, this.log.state, this.deps);
            if (again.allowed) return;
            await this.deps.sleep(again.waitMs);
          }
        });
      }
      if (!told && onBlocked) onBlocked(this.log.state.budget?.reason ?? "budget");
      told = true;
      await this.pause;
    }
  }

  /** A rate limit reported by the builder: pause everything for `ms`, then resume. */
  async pauseFor(reason: string, ms: number): Promise<void> {
    if (!this.pause) this.startPause(reason, () => this.deps.sleep(ms));
    await this.pause;
  }

  private startPause(reason: string, until: () => Promise<void>): void {
    const policy = this.policy ?? NO_POLICY;
    this.log.append({ type: "budget", policy, state: "paused", reason });
    const p = (async () => {
      try {
        await until();
        this.log.append({ type: "budget", policy, state: "running", reason: `resumed after: ${reason}` });
      } finally {
        this.pause = undefined;
      }
    })();
    this.pause = p;
    // The awaiting callers see the rejection; this stops an unhandled one if nobody is waiting yet.
    p.catch(() => {});
  }
}

// ---------- WP-09-10 (plan 09 F8): a job that outruns its estimate pauses for the person ----------
// What a job may spend between two decisions of a person. Spent = the weighted tokens of every builder_run after the
// latest window start: brief_approved, the last promoted, the last change_requested, or a job_state running that
// follows a pause whose reason starts "spend:" (the person typed resume: that is the decision). A phase pass, a quality
// answer and a builder's question do not open a window: they decide content, not spend. The cap: before the first
// promotion --spend-cap, else --spend-factor times the Designer's estimate; after a promotion --change-cap. No flag, no
// cap (decision 5: the numbers are the owner's; nothing sets them by default).
export const SPEND_PAUSE = "spend:";
export type SpendCaps = Pick<ForemanOptions, "spendCap" | "spendFactor" | "changeCap">;

/** The decision the spend window starts at: its index in the log (-1: the job's start) and the words for it. */
export function spendWindow(events: readonly JobEvent[]): { at: number; what: string } {
  for (let i = events.length - 1; i >= 0; i--) {
    const e = events[i] as JobEvent;
    if (e.type === "brief_approved") return { at: i, what: `the brief was approved (event ${e.seq})` };
    if (e.type === "promoted") return { at: i, what: `version ${e.version} was promoted (event ${e.seq})` };
    if (e.type === "change_requested") return { at: i, what: `the change request of event ${e.seq}` };
    if (e.type === "job_state" && e.state === "running") {
      const before = events.slice(0, i).reverse().find((x) => x.type === "job_state");
      if (before?.type === "job_state" && before.state === "paused" && (before.reason ?? "").startsWith(SPEND_PAUSE)) return { at: i, what: `the resume of event ${e.seq} after a spend pause` };
    }
  }
  return { at: -1, what: "the job began" };
}

/** Weighted tokens of every builder_run after index `at`. */
export function spentSince(events: readonly JobEvent[], at: number): number {
  let w = 0;
  for (const e of events.slice(at + 1)) if (e.type === "builder_run" && (e.tokensIn !== undefined || e.tokensOut !== undefined)) w += weightedTokens(e.tokensIn ?? 0, e.tokensOut ?? 0, e.tokensCacheRead);
  return w;
}

/** The cap that holds now (undefined: none). */
export function spendCap(state: JobState, o: SpendCaps): number | undefined {
  if (state.promotions.length > 0) return o.changeCap;
  if (o.spendCap !== undefined) return o.spendCap;
  return o.spendFactor !== undefined && state.estimate?.tokens !== undefined ? Math.round(o.spendFactor * state.estimate.tokens) : undefined;
}

/** What the window has spent against the cap, or undefined without a cap (explain's head line). */
export function spendFigures(state: JobState, events: readonly JobEvent[], o: SpendCaps): { spent: number; cap: number; since: string } | undefined {
  const cap = spendCap(state, o);
  if (cap === undefined) return undefined;
  const w = spendWindow(events);
  return { spent: spentSince(events, w.at), cap, since: w.what };
}

/**
 * The seam of WP-09-02, now real: why the job must stop spending, or undefined. Called in Foreman.schedule() before
 * a package task is started (a defined answer starts nothing new; running builders finish) and in Foreman.runOpen()
 * after schedule() returned and the inbox was taken (a defined answer appends job_state paused with it as the reason).
 */
export function spendStop(state: JobState, events: readonly JobEvent[], o: SpendCaps): string | undefined {
  const f = spendFigures(state, events, o);
  if (f === undefined || f.spent <= f.cap) return undefined;
  return `${SPEND_PAUSE} ${f.spent} weighted tokens since ${f.since}, cap ${f.cap}; the estimate was ${state.estimate?.tokens ?? "not given"}. Continue with: foreman resume ${state.job}`;
}
