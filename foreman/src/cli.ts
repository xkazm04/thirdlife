#!/usr/bin/env node
// foreman: probe | rebase | new | react | redesign | approve | plan | prompts | run | resume | phase | change | follow | status | explain | verify | answer | comment | cancel | init-fixture
// WP-09-02: the helpers are in cli_common.ts, the job config in jobconfig.ts, run in cli_run.ts, follow in follow.ts,
// and plan, prompts and verify in cli_plan.ts, cli_prompts.ts and cli_verify.ts.
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import { EventError, type Milestone } from "./events.js";
import { JobLog, LogError, foldEvents, readLog, rebuildState } from "./joblog.js";
import { explain, explainText } from "./explain.js";
import { type ProbeResult } from "./builder/types.js";
import { FakeBuilder } from "./builder/fake.js";
import { Foreman, ForemanError } from "./foreman.js";
import { NEW_HELP, PHASE_HELP, creativityFlag, designCommand, designerInput, nextAfterBrief } from "./cli_design.js";
import { CRITIQUE_HELP, critiqueCommand } from "./cli_critique.js";
import { CALIBRATE_HELP, calibrateCommand } from "./cli_calibrate.js"; // WP-09-11
import { FILMCHECK_HELP, filmcheckCommand } from "./cli_filmcheck.js";
import { QUALITY_HELP, qualityCommand } from "./cli_quality.js";
import { REBASE_HELP, rebaseCommand } from "./cli_rebase.js";
import { cardLines, cardView } from "./handview.js";
import { KernelApiError } from "./manifest.js";
import { killAllChildren } from "./proc.js";
import { toPosix } from "./paths.js";
import { printProbe, staleGate } from "./buildstamp.js";
import { VerbsError } from "./verbs.js";
import { lockHolder, requestAnswer, requestChange } from "./requests.js";
import { statusTable } from "./status.js";
import { appendRoom, designRoom } from "./room.js";
import { takenFor } from "./concepts.js";
import { placeCommand } from "./place.js";
import { worldEditCommand } from "./world_edit.js";
import { UsageError, editorFlag, num, parseArgs, placeCallsFlag, str } from "./cli_args.js";
import { siteDir, jobDirOf, makeBuilder, asUsage, makeVerifier, designerEngineDir, writeGenerateCalls, ensureBilling } from "./cli_common.js";
import { JOB_CONFIG_FILE, readJobConfig, copyFixture } from "./jobconfig.js";
import { runJob, spendFlags } from "./cli_run.js";
import { spendFigures } from "./budget.js";
import { followLog } from "./follow.js";
import { planCommand } from "./cli_plan.js";
import { promptsCommand } from "./cli_prompts.js";
import { verifyCommand } from "./cli_verify.js";
export { lockHolder, statusTable, UsageError, parseArgs };
export { followLog } from "./follow.js";
export { JOB_CONFIG_FILE, copyFixture, readJobConfig, type JobConfig } from "./jobconfig.js";

const HELP = `foreman <command>

  probe [--adapter claude-cli|messages-api|fake] [--api-key-var NAME] [--json]
        adapter, version, authorization and billing mode; spends no tokens
  place|world-edit --in ASK.json --out ANSWER.json [--adapter A] [--fake-script FILE] [--model M] [--timeout-ms N]
  new "<sentence>" [--answers JSON] [--lot JSON] [--site DIR] [--adapter A] [--auto-approve] [--model M]
        creates site/<job_id>/ and asks the Designer for a brief
${NEW_HELP}
  approve <job>                      the player approves the latest brief and the reactions that stand on it
  plan <job> [--from plan.json] [--adapter A] [--model M] [--max-packages N] [--builder-timeout-ms N] [--timeout-ms N]
        asks the Planner for packages, or takes a hand-written plan; a plan over the limit is sent back once.
        --timeout-ms (or --planner-timeout-ms) is the limit of the Planner call itself (default 1200000, 20 min);
        run and resume take --planner-timeout-ms for a re-plan (their --timeout-ms is the builder's).
        --builder-timeout-ms is the time limit of one builder run that the Planner sizes packages for (give the
        same number as run's --timeout-ms; default 1800000). Prepares <job>/ref/ from the engine directory.
  prompts <job> [--max-packages N] [--timeout-ms N] [--round-limit N] [--package ID] [--planner-only|--builder-only|--designer|--sources]
        dry check: the Planner prompt and every package's builder prompt (--designer: what a redesign sends); no model
  run <job> [--spend-cap N] [--spend-factor K] [--change-cap N] [--adapter fake|claude-cli] [--parallel N] [--runner fake] [--fake-script FILE] [--allow-edit]
            [--budget tokens_per_hour:N|only_while_playing|overnight:HH:MM-HH:MM] [--round-limit N]
            [--timeout-ms N] [--model M] [--no-promote] [--retry-failed] [--force-subscription] [--quiet]
            [--promote-to job|engine]   job (default): <job>/promoted/<pack id>/; engine: <engine>/packs/<pack id>/,
                                        falling back to the job directory when the engine is not writable
            [--hide-env NAME,PREFIX_*]   more variables the claude CLI must not see (also TL_HIDE_ENV); edit runs
                                         never inherit names containing KEY, TOKEN, SECRET or PASSWORD
            [--max-replans N] [--max-packages N]   re-plans per job (default 3), packages a re-plan may leave
            [--no-critic] [--capture-res WxH] [--no-reference] [--planner-model M] [--critic-model M]
            [--clock-retries N] [--clock-pause-ms MS] [--reference-pack DIR] [--reference-busy-p99-ms X] [--reference-busy-tick-ms Y]
                              a clock-based failure (frame budget, watchdog time limit) that repeats is checked
                              against the machine: smoke runs on the engine's reference pack (default
                              <engine>/kernel/examples/pack_min). If that trips a time limit too, or its frame p99
                              is X ms or more (default 2; calm it is a few tenths), or one of its ticks took Y ms
                              or more (default 2; calm about 0.1), the verdict is
                              "inconclusive: machine busy": wait MS, 2 MS, 4 MS (default 20000) and try again, up to
                              N times (default 3); then the package is blocked (cause machine_busy), the job pauses
                              (exit 3) and "resume" verifies the same files again without running the builder
            [--no-kit-gate]   do not fail a round for more bypasses or less kit use (default: such a round fails
                              with cause kit_regression unless the builder's DEVIATIONS say why)
            [--pack-tests after_change|always|never]   when every test of the pack runs on a merge candidate, besides
                              the package's own acceptance (default after_change: for a package that was re-opened).
                              A test of another package that fails with the files in and passes without them
                              refuses the merge and goes back to the merging package
            [--final-rounds N]   how often a failed final verification after a promotion sends the failure back to a
                              package, one round each (default: the round limit); then the change was not made and
                              the job ends done on the earlier promotion
            [--inbox-poll-ms N]  how often <job>/inbox.jsonl is read while builders run (default 1000)
  resume <job> [same options as run]  continues from job.jsonl; promoted packages are never rebuilt
${PHASE_HELP}
${CRITIQUE_HELP}
${CALIBRATE_HELP}
${FILMCHECK_HELP}
${QUALITY_HELP}
${REBASE_HELP}
  change <job> "<text>" [--decision JSON] [--package ID] [--no-run] [same options as run]
        a change request on a job with at least one merged package, also a finished (done) one. With --package that
        package is re-opened; without it the Planner is asked which package owns the problem (one short call). The
        owner runs its normal rounds with the text as part of its brief; every package that depends on it is then
        verified again and rebuilt only if it now fails; the job ends done again with a NEW promotion beside the
        earlier one (promoted/<pack id>@<version>/). --no-run only records the request (then: foreman resume).
        While another Foreman process is running the job, the request is written to <job>/inbox.jsonl instead and
        that Foreman takes it at its next safe point (within about a second): nothing is refused, nothing is run here.
  follow <job> [--from SEQ] [--poll-ms N] [--idle-ms N]
        prints every event of job.jsonl after SEQ as one JSON line, as it is appended, and exits 0 when the job
        reaches a terminal state (done, failed, cancelled) in an event after SEQ. Holds no lock; a torn last line
        is waited for, not printed. --idle-ms: give up (exit 4) when nothing new arrives for that long.
  status <job> [--json]              one row per package: state, round, last cause
  explain <job> [--package ID] [--json]
        per package and round: why it ran, builder outcome, time, tokens (raw and weighted), last check; the
        weighted cost by reason; and the one command to type next. Reads job.jsonl only and writes nothing.
  verify <pack dir> [--verbs all|lint,smoke,...] [--runner fake] [--reports DIR] [--<verb>-args "..."]
        default: all five verbs (every manifest test as a bot, every manifest camera as a capture)
  answer <job> <package> "<text>" [--change PACKAGE]
        answers a builder's question. --change turns the answer into a change request for PACKAGE as well ("yes,
        that package may be changed"): PACKAGE is re-opened with the text when the job is resumed.
        While another Foreman process is running the job, the answer goes through <job>/inbox.jsonl: that Foreman
        logs it and starts the asking package again while its other packages keep building (no resume needed).
  comment <job> <milestone> "<text>" the player's comment on a milestone the job has reached (a comment event)
  cancel <job> [--reason TEXT]       marks every unfinished package failed (cause cancelled) and the job cancelled
  init-fixture <dest dir> [--phases] copies the three-package fixture job to a fresh directory (--phases: the crazy
                                     four-package job in three phases that stops for foreman phase after each)

<job> is a job directory or a job id under --site (default: <repo>/site).
The runner's verbs and options are read from <engine>/kernel/runner/verbs.json (tl.verbs/1); plan, run, resume,
change and prompts stop with an error when that file is missing.
Environment: TL_GODOT (runner executable; a .js file is run with node), TL_ENGINE_DIR, TL_CLAUDE_BIN,
TL_PLAYING_FILE (only_while_playing: the player is in the world while this file exists).`;

function slugify(sentence: string): string {
  const words = sentence
    .toLowerCase()
    .normalize("NFKD")
    .replace(/[^a-z0-9]+/g, " ")
    .trim()
    .split(/\s+/)
    .filter((w) => w.length > 0 && !["a", "an", "the", "in", "on", "of", "and", "with", "game"].includes(w))
    .slice(0, 4);
  const slug = words.join("-").replace(/^[^a-z]+/, "");
  return slug.length > 0 ? slug.slice(0, 40) : "game";
}

export async function main(argv: string[], out: (s: string) => void = (s) => process.stdout.write(s + "\n")): Promise<number> {
  const a = parseArgs(argv);
  if (a.flags["help"] === true || a.cmd === "help") {
    out(HELP);
    return 0;
  }
  const stale = staleGate(a.cmd); if (stale !== undefined) return stale; // WP-09-06: a stale build cannot start a job
  switch (a.cmd) {
    case "probe": {
      const names = str(a, "adapter") ? [str(a, "adapter") as string] : ["claude-cli", "messages-api"];
      const results: ProbeResult[] = [];
      for (const n of names) {
        const b = n === "fake" ? new FakeBuilder({ steps: [] }) : makeBuilder({ ...a, flags: { ...a.flags, adapter: n } });
        results.push(await b.probe());
      }
      if (a.flags["json"] === true) out(JSON.stringify(results, null, 1));
      else
        results.forEach((p, i) => {
          if (i > 0) out("");
          printProbe(p, out);
        });
      return results.some((p) => p.ok) ? 0 : 1;
    }

    case "place": case "world-edit":
      return (a.cmd === "place" ? placeCommand : worldEditCommand)(str(a, "in"), str(a, "out"), () => makeBuilder(a), { model: str(a, "model"), timeoutMs: num(a, "timeout-ms") });

    case "new": {
      const sentence = a.pos[0];
      if (!sentence || sentence.trim().length === 0) throw new UsageError('usage: foreman new "<sentence>"');
      const answers = editorFlag(a, "answers");
      const lot = editorFlag(a, "lot");
      const placeCalls = placeCallsFlag(a);
      const creativity = creativityFlag(a);
      const slug = slugify(sentence);
      const d = new Date();
      const ymd = `${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, "0")}${String(d.getDate()).padStart(2, "0")}`;
      const site = siteDir(a);
      let n = 1;
      while (fs.existsSync(path.join(site, `${slug}-${ymd}-${n}`))) n += 1;
      const jobId = `${slug}-${ymd}-${n}`;
      const jobDir = path.join(site, jobId);
      const builder = makeBuilder(a, undefined);
      const log = JobLog.open(jobDir);
      try {
        // At most 80 characters (pack.schema.json), cut at a word boundary; the words before a colon when there is one.
        const whole = sentence.trim().replace(/\s+/g, " ").replace(/^./, (c) => c.toUpperCase());
        // Lane editor, 19 Nov: and only the first sentence: the workbench sends "<idea>. Decided: <answers>.", and the
        // sign by the gate read "Ice hockey, three against three by the river. Decided".
        const head = ((whole.includes(":") ? (whole.split(":")[0] as string) : whole).split(/\.\s/)[0] as string).trim().replace(/\.$/, "");
        const title = (head.length <= 80 ? head : head.slice(0, 80).replace(/\s+\S*$/, "")) || whole.slice(0, 80);
        log.append({ type: "job_created", sentence: sentence.trim(), packId: `game.${slug.replace(/-/g, "_")}`, title,
          ...(answers && { answers }), ...(lot && { lot }), ...(creativity && { creativity }), ...(a.flags["run-through"] === true && { run_through: true as const }) });
        out(`job ${jobId} created in ${toPosix(jobDir)}`);
        const probe = await ensureBilling(log, builder);
        out(`billing: ${probe.billing.mode} (${probe.billing.evidence})`);
        if (!probe.ok) {
          log.append({ type: "job_state", state: "failed", reason: `builder ${probe.adapter} is not available: ${probe.notes.join("; ")}` });
          out(`builder not available: ${probe.notes.join("; ")}`);
          return 1;
        }
        // Lane editor, 19 Nov: the editor's "Find a place" calls were made before the job existed; they are job-level
        // builder runs (no package, no round) so the job's cost holds them (tl ledger sums builder_run tokens).
        for (const c of placeCalls ?? []) {
          log.append({ type: "builder_run", adapter: c.adapter, mode: "generate", model: c.model, outcome: "ok", durationMs: c.durationMs,
            ...(c.tokensIn !== undefined ? { tokensIn: c.tokensIn } : {}), ...(c.tokensOut !== undefined ? { tokensOut: c.tokensOut } : {}) });
        }
        if (placeCalls) out(`place calls logged: ${placeCalls.length}`);
        const model = str(a, "model");
        const t = num(a, "timeout-ms");
        const res = await designRoom(builder, { ...designerInput(designerEngineDir(a), sentence.trim(), creativity), ...takenFor(site, sentence, creativity, jobDir) }, { ...(model ? { model } : {}), ...(t !== undefined ? { timeoutMs: t } : {}) });
        writeGenerateCalls(log, builder, res.calls, model);
        if (!res.ok) {
          log.append({ type: "job_state", state: "failed", reason: res.reason.slice(0, 400) });
          out(`Designer failed: ${res.reason}`);
          return 1;
        }
        appendRoom((b) => log.append(b), res.value);
        out(JSON.stringify(res.value, null, 1));
        if (a.flags["auto-approve"] === true) {
          log.append({ type: "brief_approved", by: "auto" });
          out("brief approved (auto)");
        } else out(`brief set; ${nextAfterBrief(jobId)}`);
        return 0;
      } finally {
        log.close();
      }
    }

    case "approve": {
      const log = JobLog.open(jobDirOf(a));
      try {
        if (!log.state.brief) throw new UsageError("this job has no brief yet");
        if (log.state.briefApprovedBy) out(`already approved by ${log.state.briefApprovedBy}`);
        else {
          log.append({ type: "brief_approved", by: "player" });
          out(`brief approved by player${Object.keys(log.state.reactions).length > 0 ? ` with ${Object.keys(log.state.reactions).length} reaction(s) to its aspects; the Planner sees them` : ""}`);
        }
        return 0;
      } finally {
        log.close();
      }
    }

    case "react":
    case "redesign":
    case "phase":
      return designCommand(a, out, { jobDirOf, makeBuilder: (x, j) => makeBuilder(x, j), ensureBilling, writeGenerateCalls, engineDir: designerEngineDir, runJob });

    case "plan": return planCommand(a, out);

    case "prompts": return promptsCommand(a, out);

    case "change": {
      // N3 item 1: record the request, then continue the job exactly as `resume` would (unless --no-run).
      // P10 item 4: while another Foreman runs the job, the request goes into its inbox and nothing is run here.
      const jobDir = jobDirOf(a);
      const text = a.pos[1];
      if (!text || text.trim().length === 0) throw new UsageError('usage: foreman change <job> "<text>" [--package ID]');
      const decision = editorFlag(a, "decision");
      if (asUsage(() => requestChange(jobDir, text.trim(), str(a, "package"), out, decision)) === "inbox") return 0;
      if (a.flags["no-run"] === true) {
        out(`continue with: foreman resume ${path.basename(jobDir)}`);
        return 0;
      }
      return runJob({ ...a, cmd: "resume", pos: [a.pos[0] as string] }, out);
    }

    case "quality":
      return qualityCommand(a, out, { jobDirOf });

    case "critique-set": return calibrateCommand(a, out); // WP-09-11: existing looks side by side

    case "critique": {
      const jobDir = jobDirOf(a);
      return critiqueCommand(a, out, { jobDir, builder: makeBuilder(a, jobDir), verifier: makeVerifier(a, undefined, readJobConfig(jobDir)) });
    }

    case "filmcheck":
      return filmcheckCommand(a, out, jobDirOf);

    case "follow": {
      const jobDir = jobDirOf(a);
      const idle = num(a, "idle-ms");
      return followLog(path.join(jobDir, "job.jsonl"), { from: Math.max(0, Math.floor(num(a, "from") ?? 0)), pollMs: Math.max(10, num(a, "poll-ms") ?? 150), out, ...(idle !== undefined ? { idleMs: idle } : {}) });
    }

    case "run":
    case "resume":
      return runJob(a, out);

    case "status": {
      const jobDir = jobDirOf(a);
      const state = rebuildState(jobDir);
      if (a.flags["json"] === true) out(JSON.stringify(state, null, 1));
      else {
        out(statusTable(state, cardLines(cardView(jobDir, state, readLog(jobDir).events))));
        // The log cannot know that its writer died. The lock file can: say which it is.
        const holder = lockHolder(jobDir);
        const open = state.jobState?.state === "running";
        if (holder.alive) out(`\nforeman  running (pid ${holder.pid})`);
        else if (open) out(`\nforeman  NOT running${holder.pid !== undefined ? ` (pid ${holder.pid} is gone: it was killed)` : ""}; the log stops at event ${state.lastSeq}. Continue with: foreman resume ${state.job}`);
      }
      return 0;
    }

    case "explain": {
      const jobDir = jobDirOf(a);
      const { events, tornTail } = readLog(jobDir);
      const state = foldEvents(path.basename(jobDir), events, tornTail);
      const only = str(a, "package");
      if (only !== undefined && !state.order.includes(only)) throw new UsageError(`no package "${only}" in ${state.job} (${state.order.join(", ")})`);
      const spend = spendFigures(state, events, spendFlags(a)); // WP-09-10: the caps the person would run with
      const ex = { ...explain(state, events, lockHolder(jobDir), only), ...(spend ? { spend } : {}), card: cardLines(cardView(jobDir, state, events)) };
      out(a.flags["json"] === true ? JSON.stringify(ex, null, 1) : explainText(ex));
      return 0;
    }

    case "verify": return verifyCommand(a, out);

    case "rebase": return rebaseCommand(a, makeVerifier(a, undefined, a.pos[0] !== undefined ? readJobConfig(jobDirOf(a)) : {}), a.pos[0] !== undefined ? jobDirOf(a) : undefined, out); // H2

    case "answer": {
      const pkgId = a.pos[1];
      const text = a.pos[2];
      if (!pkgId || !text) throw new UsageError('usage: foreman answer <job> <package> "<text>"');
      asUsage(() => requestAnswer(jobDirOf(a), pkgId, text, str(a, "change"), out));
      return 0;
    }

    case "comment": {
      const milestone = a.pos[1];
      const text = a.pos[2];
      if (!milestone || !text) throw new UsageError('usage: foreman comment <job> <milestone> "<text>"');
      const log = JobLog.open(jobDirOf(a));
      try {
        const reached = log.state.milestones.map((m) => m.milestone);
        if (!reached.includes(milestone)) throw new UsageError(`this job has no "${milestone}" milestone yet (reached: ${reached.join(", ") || "none"})`);
        log.append({ type: "comment", milestone: milestone as Milestone, text, by: "player" });
        out(`comment on ${milestone} recorded`);
        return 0;
      } finally {
        log.close();
      }
    }

    case "cancel": {
      // Works on a job no Foreman is running (the log's single-writer lock refuses otherwise): stop that one first.
      const log = JobLog.open(jobDirOf(a));
      try {
        const st = log.state.jobState?.state;
        if (st === "done" || st === "cancelled") {
          out(`job is already ${st}`);
          return 0;
        }
        for (const id of log.state.order) {
          const p = log.state.packages[id];
          if (!p || p.state === "promoted" || p.state === "failed") continue;
          log.append({ type: "package_state", package: id, state: "failed", round: p.round, cause: "cancelled", detail: `cancelled while ${p.state}` });
        }
        log.append({ type: "job_state", state: "cancelled", reason: str(a, "reason") ?? "cancelled by the player" });
        out(`job ${log.job} cancelled; promoted packages stay in pack/`);
        return 0;
      } finally {
        log.close();
      }
    }

    case "init-fixture": {
      const dest = a.pos[0];
      if (!dest) throw new UsageError("usage: foreman init-fixture <dest dir>");
      const abs = path.resolve(dest);
      if (fs.existsSync(abs) && fs.readdirSync(abs).length > 0) throw new UsageError(`${abs} exists and is not empty`);
      copyFixture(abs, a.flags["phases"] === true);
      out(`fixture job copied to ${toPosix(abs)}`);
      out(`next: node dist/cli.js run ${toPosix(abs)} --adapter fake`);
      out(`(its ${JOB_CONFIG_FILE} selects the fake runner; the finished pack is promoted to ${toPosix(path.join(abs, "promoted"))}/<pack id>/)`);
      return 0;
    }

    default:
      throw new UsageError(`unknown command "${a.cmd}"\n\n${HELP}`);
  }
}

const invoked = process.argv[1] !== undefined && import.meta.url === pathToFileURL(fs.realpathSync(process.argv[1])).href;
if (invoked) {
  process.on("exit", killAllChildren);
  for (const sig of ["SIGINT", "SIGTERM", "SIGBREAK"] as const) {
    process.on(sig, () => {
      killAllChildren();
      process.exit(130);
    });
  }
  main(process.argv.slice(2)).then(
    (code) => {
      process.exitCode = code;
    },
    (e: unknown) => {
      // Expected refusals (bad usage, a log that does not read, a job without a plan) are one line, not a stack.
      if (e instanceof UsageError || e instanceof LogError || e instanceof ForemanError || e instanceof EventError || e instanceof VerbsError || e instanceof KernelApiError) process.stderr.write(`${e.name === "Error" ? "" : `${e.name}: `}${e.message}\n`);
      else process.stderr.write(`${e instanceof Error ? (e.stack ?? e.message) : String(e)}\n`);
      process.exitCode = 2;
    },
  );
}
