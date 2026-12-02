// WP-09-02 (plan 09): `prompts` (the case of cli.ts main, moved unchanged).
import { rebuildState } from "./joblog.js";
import { FakeBuilder } from "./builder/fake.js";
import { Foreman } from "./foreman.js";
import { renderDesignerPrompt, renderPlannerPrompt } from "./designer.js";
import { designerInput } from "./cli_design.js";
import { referenceOf } from "./reference.js";
import { toPosix } from "./paths.js";
import { printSources } from "./promptsrc.js";
import { UsageError, num, str, type Args } from "./cli_args.js";
import { jobDirOf, makeVerifier, verbsOf, engineDirFor, plannerContext, designerEngineDir } from "./cli_common.js";
import { readJobConfig } from "./jobconfig.js";

/** `foreman prompts <job>`: a dry check, no model call. */
export async function promptsCommand(a: Args, out: (s: string) => void): Promise<number> {
  if (a.flags["sources"] === true) return printSources(out); // WP-09-04: every section a prompt pastes, found or MISSING (exit 1). Else a dry check: the prompts as sent, no model call.
  const jobDir = jobDirOf(a);
  const s = rebuildState(jobDir);
  if (!s.brief || !s.sentence || !s.packId || !s.title) throw new UsageError("this job has no brief yet");
  const maxPackages = num(a, "max-packages");
  const timeoutMs = num(a, "timeout-ms") ?? num(a, "builder-timeout-ms");
  const ctx = plannerContext(a, jobDir);
  const bar = (title: string): string => `\n==================== ${title} ====================\n`;
  if (a.flags["designer"] === true) {
    out(bar(`DESIGNER PROMPT (job ${s.job}, as a redesign would send it now)`));
    out(renderDesignerPrompt(designerInput(designerEngineDir(a, jobDir), s.sentence, s.creativity, { brief: s.brief, reactions: s.reactions })));
    return 0;
  }
  if (a.flags["builder-only"] !== true) {
    out(bar(`PLANNER PROMPT (job ${s.job}, engine ${toPosix(engineDirFor(a, jobDir))})`));
    out(
      renderPlannerPrompt(
        { sentence: s.sentence, packId: s.packId, title: s.title, brief: s.brief, reactions: s.reactions, ...(s.creativity && { creativity: s.creativity }), ...ctx, ...(timeoutMs !== undefined ? { builderTimeoutMs: timeoutMs } : {}) },
        { ...(maxPackages !== undefined ? { maxPackages: Math.max(1, Math.floor(maxPackages)) } : {}), verbs: verbsOf(a, jobDir) },
      ),
    );
  }
  if (a.flags["planner-only"] !== true) {
    if (s.plan.length === 0) {
      out(bar("BUILDER PROMPT: none, this job has no plan yet"));
      return 0;
    }
    const verifier = makeVerifier(a, undefined, readJobConfig(jobDir));
    const roundLimit = num(a, "round-limit");
    const foreman = new Foreman({
      jobDir,
      builder: new FakeBuilder({ steps: [] }),
      verifier,
      ...(timeoutMs !== undefined ? { builderTimeoutMs: timeoutMs } : {}),
      ...(roundLimit !== undefined ? { roundLimit: Math.max(1, Math.floor(roundLimit)) } : {}),
      ...(a.flags["no-reference"] === true ? {} : { reference: referenceOf(verifier.location.engineDir) }),
    });
    for (const p of foreman.previewBuilderPrompts(str(a, "package"))) {
      out(bar(`BUILDER PROMPT: package ${p.package}, round ${p.round}`));
      out(p.prompt);
    }
  }
  return 0;
}
