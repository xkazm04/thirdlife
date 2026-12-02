// WP-09-02 (plan 09): the helpers the foreman commands share (moved from cli.ts unchanged, so cli.ts has room).
import fs from "node:fs";
import path from "node:path";
import { ADAPTERS, BUDGET_KINDS, type AdapterName, type BudgetPolicy } from "./events.js";
import { JobLog } from "./joblog.js";
import { type Builder, type ProbeResult } from "./builder/types.js";
import { FakeBuilder } from "./builder/fake.js";
import { ClaudeCliBuilder } from "./builder/claude-cli.js";
import { MessagesApiBuilder } from "./builder/messages-api.js";
import { Verifier, resolveRunner } from "./verifier.js";
import { type GenerateCall } from "./designer.js";
import { writeGenerateCalls as writeCalls } from "./transcript.js";
import { cardsPlannerText } from "./cards.js";
import { existingText, prepareReference, referenceOf } from "./reference.js";
import { type SpawnFn } from "./proc.js";
import { REPO_ROOT } from "./paths.js";
import { verbsFor, type RunnerVerbs } from "./verbs.js";
import { RequestError } from "./requests.js";
import { UsageError, num, str, type Args } from "./cli_args.js";
import { type JobConfig, readJobConfig } from "./jobconfig.js";

export function siteDir(a: Args): string {
  return path.resolve(str(a, "site") ?? path.join(REPO_ROOT, "site"));
}

export function jobDirOf(a: Args, idx = 0): string {
  const j = a.pos[idx];
  if (!j) throw new UsageError("missing <job>");
  const direct = path.resolve(j);
  if (fs.existsSync(path.join(direct, "job.jsonl"))) return direct;
  const inSite = path.join(siteDir(a), j);
  if (fs.existsSync(path.join(inSite, "job.jsonl"))) return inSite;
  throw new UsageError(`no job.jsonl in ${direct} or ${inSite}`);
}

export function makeBuilder(a: Args, jobDir?: string, fallback: AdapterName = "claude-cli", spawn?: SpawnFn): Builder {
  const name = (str(a, "adapter") ?? fallback) as AdapterName;
  if (!(ADAPTERS as readonly string[]).includes(name)) throw new UsageError(`unknown adapter "${name}" (${ADAPTERS.join(", ")})`);
  if (name === "fake") {
    const script = str(a, "fake-script") ?? (jobDir ? path.join(jobDir, "fake-builder.json") : undefined);
    if (!script || !fs.existsSync(script)) throw new UsageError(`the fake adapter needs a script: --fake-script FILE (looked for ${script ?? "nothing"})`);
    return FakeBuilder.fromFile(script);
  }
  if (name === "messages-api") {
    const keyVar = str(a, "api-key-var");
    return new MessagesApiBuilder(keyVar !== undefined ? { keyVar } : {});
  }
  return new ClaudeCliBuilder({
    allowEdit: a.flags["allow-edit"] === true,
    billing: a.flags["force-subscription"] === true ? "subscription" : "inherit",
    hideEnv: (str(a, "hide-env") ?? process.env["TL_HIDE_ENV"] ?? "").split(",").map((s) => s.trim()).filter(Boolean),
    ...(spawn ? { spawn } : {}),
  });
}

/** A request the job cannot take (requests.ts) is a usage error of the command line. */
export function asUsage<T>(fn: () => T): T {
  try {
    return fn();
  } catch (e) {
    if (e instanceof RequestError) throw new UsageError(e.message);
    throw e;
  }
}

/** Runner choice, strongest first: command-line flags, the job's own config file, the environment, the defaults. */
export function makeVerifier(a: Args, spawn?: SpawnFn, cfg: JobConfig = {}): Verifier {
  const flagEngine = str(a, "engine-dir");
  const env: NodeJS.ProcessEnv = { ...process.env };
  if (cfg.godot) env["TL_GODOT"] = cfg.godot;
  if (cfg.engineDir) env["TL_ENGINE_DIR"] = cfg.engineDir;
  const r = resolveRunner(env, { fake: str(a, "runner") === "fake", ...(flagEngine ? { engineDir: flagEngine } : {}) });
  const t = num(a, "verify-timeout-ms");
  return new Verifier({ godot: r.godot, engineDir: r.engineDir, ...(t !== undefined ? { timeoutMs: t } : {}), ...(spawn ? { spawn } : {}) });
}

/** The runner's verbs for a job-level command (plan, prompts): from the runner this job would be verified with. */
export function verbsOf(a: Args, jobDir: string): RunnerVerbs {
  return verbsFor(makeVerifier(a, undefined, readJobConfig(jobDir)).location);
}

/** The engine directory a job-level command (plan, prompts) reads its reference from: flag, job config, environment, default. */
export function engineDirFor(a: Args, jobDir: string): string {
  const cfg = readJobConfig(jobDir);
  const env: NodeJS.ProcessEnv = { ...process.env, ...(cfg.engineDir ? { TL_ENGINE_DIR: cfg.engineDir } : {}) };
  const flagEngine = str(a, "engine-dir");
  return resolveRunner(env, flagEngine ? { engineDir: flagEngine } : {}).engineDir;
}

/** What the Planner is told beyond the brief: the kernel API, what exists and the cards (from <job>/ref, prepared here if missing), the time limit. */
export function plannerContext(a: Args, jobDir: string): { kernelApi?: string; existing: string; cards: string; builderTimeoutMs?: number } {
  const refDir = path.join(jobDir, "ref");
  if (a.flags["no-reference"] !== true) prepareReference(refDir, referenceOf(engineDirFor(a, jobDir)));
  const api = path.join(refDir, "API.md");
  const t = num(a, "builder-timeout-ms");
  return { ...(fs.existsSync(api) ? { kernelApi: fs.readFileSync(api, "utf8") } : {}), existing: existingText(refDir), cards: cardsPlannerText(refDir), ...(t !== undefined ? { builderTimeoutMs: t } : {}) };
}

/** The engine a Designer call reads (new, redesign, prompts --designer): --engine-dir, the job's config, TL_ENGINE_DIR, the default. */
export function designerEngineDir(a: Args, jobDir?: string): string {
  return jobDir !== undefined ? engineDirFor(a, jobDir) : resolveRunner(process.env, str(a, "engine-dir") ? { engineDir: str(a, "engine-dir") as string } : {}).engineDir;
}

export function writeGenerateCalls(log: JobLog, builder: Builder, calls: GenerateCall[], model: string | undefined): void {
  writeCalls({ jobDir: log.jobDir, adapter: builder.name, lastSeq: () => log.state.lastSeq, append: (b) => log.append(b) }, calls, model);
}

export async function ensureBilling(log: JobLog, builder: Builder): Promise<ProbeResult> {
  const probe = await builder.probe();
  const b = log.state.billing;
  if (!b || b.adapter !== probe.adapter || b.mode !== probe.billing.mode || b.evidence !== probe.billing.evidence) {
    log.append({ type: "billing", adapter: probe.adapter, mode: probe.billing.mode, evidence: probe.billing.evidence });
  }
  return probe;
}

export function parseBudget(v: string | undefined): BudgetPolicy | undefined {
  if (v === undefined) return undefined;
  const i = v.indexOf(":");
  const kind = (i === -1 ? v : v.slice(0, i)) as BudgetPolicy["kind"];
  const rest = i === -1 ? undefined : v.slice(i + 1);
  if (!(BUDGET_KINDS as readonly string[]).includes(kind)) throw new UsageError(`unknown budget kind "${kind}" (${BUDGET_KINDS.join(", ")})`);
  if (kind === "tokens_per_hour") {
    const n = Number(rest);
    if (rest === undefined || !Number.isFinite(n) || n < 1) throw new UsageError("tokens_per_hour needs a limit: --budget tokens_per_hour:200000");
    return { kind, limit: Math.floor(n) };
  }
  if (kind === "overnight") {
    const window = rest ?? "22:00-07:00";
    if (!/^\d{1,2}:\d{2}-\d{1,2}:\d{2}$/.test(window)) throw new UsageError("overnight needs a window: --budget overnight:22:00-07:00");
    return { kind, limit: window };
  }
  return { kind };
}
