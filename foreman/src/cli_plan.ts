// WP-09-02 (plan 09): `plan` (the case of cli.ts main, moved unchanged).
import fs from "node:fs";
import path from "node:path";
import { JobLog } from "./joblog.js";
import { clipLimit, planCheck, planPackages, type PlanAnswer } from "./designer.js";
import { normalizeCorePlan, planCore } from "./coreplan.js";
import { cardLimits } from "./cards.js";
import { schemaErrors } from "./builder/json.js";
import { PKG_ROOT } from "./paths.js";
import { UsageError, num, str, type Args } from "./cli_args.js";
import { jobDirOf, makeBuilder, verbsOf, plannerContext, writeGenerateCalls, ensureBilling } from "./cli_common.js";

/** `foreman plan <job>`. */
export async function planCommand(a: Args, out: (s: string) => void): Promise<number> {
  const jobDir = jobDirOf(a);
  const from = str(a, "from");
  const log = JobLog.open(jobDir);
  try {
    const s = log.state;
    if (!s.brief || !s.sentence || !s.packId || !s.title) throw new UsageError("this job has no brief yet");
    if (!s.briefApprovedBy) throw new UsageError("the brief is not approved yet (foreman approve <job>)");
    let answer: PlanAnswer;
    const maxPackages = num(a, "max-packages");
    // The runner's option list is read from the engine before anything else happens: no file, no plan. Then the
    // reference copy (ref/) for both paths: a plan's `card` must be one of ref/cards/ (JOB.md 2026-11-17).
    const limits = { ...(maxPackages !== undefined ? { maxPackages: Math.max(1, Math.floor(maxPackages)) } : {}), verbs: verbsOf(a, jobDir) };
    const ctx = plannerContext(a, jobDir);
    const known = { ...limits, ...cardLimits(path.join(jobDir, "ref")), ...clipLimit(s.brief) };
    if (from !== undefined) {
      const doc = normalizeCorePlan(JSON.parse(fs.readFileSync(path.resolve(from), "utf8")) as PlanAnswer, planCore(known)); // E3b: a core plan's base package fixed from the base
      const errs = schemaErrors(JSON.parse(fs.readFileSync(path.join(PKG_ROOT, "prompts", "plan.schema.json"), "utf8")) as object, doc);
      if (errs.length === 0) errs.push(...planCheck(doc.packages, known, doc.card, doc.phases));
      if (errs.length > 0) {
        out(`plan rejected:\n${errs.map((e) => `  - ${e}`).join("\n")}`);
        return 1;
      }
      answer = doc;
    } else {
      const builder = makeBuilder(a, jobDir);
      const probe = await ensureBilling(log, builder);
      if (!probe.ok) {
        out(`builder not available: ${probe.notes.join("; ")}`);
        return 1;
      }
      const model = str(a, "model");
      const input = { sentence: s.sentence, packId: s.packId, title: s.title, brief: s.brief, reactions: s.reactions, ...(s.creativity && { creativity: s.creativity }), ...ctx, ...(s.reviews.length > 0 && { review: (s.reviews.at(-1) as { notes: string }).notes }) };
      const pt = num(a, "planner-timeout-ms") ?? num(a, "timeout-ms"); // N4: the Planner call's limit (default 20 min)
      const res = await planPackages(builder, input, { ...(model ? { model } : {}), ...(pt !== undefined ? { timeoutMs: pt } : {}), ...known });
      writeGenerateCalls(log, builder, res.calls, model);
      if (!res.ok) {
        out(`Planner failed: ${res.reason}`);
        return 1;
      }
      answer = res.value;
    }
    const { packages, card, phases } = answer;
    if (log.state.plan.length > 0) {
      const old = new Set(log.state.order);
      const next = new Set(packages.map((p) => p.id));
      log.append({
        type: "replan",
        reason: from !== undefined ? `new hand-written plan from ${path.basename(from)}` : "new plan from the Planner",
        added: [...next].filter((x) => !old.has(x)),
        removed: [...old].filter((x) => !next.has(x)),
        changed: [...next].filter((x) => old.has(x) && JSON.stringify(log.state.plan.find((p) => p.id === x)) !== JSON.stringify(packages.find((p) => p.id === x))),
      });
    }
    log.append({ type: "plan_set", packages, ...(card !== undefined ? { card } : {}), ...(phases !== undefined ? { phases } : {}) });
    for (const p of packages) if (!log.state.packages[p.id]?.announced) log.append({ type: "package_state", package: p.id, state: "queued", round: 1 });
    out(`plan set${card !== undefined ? ` (card ${card})` : ""}: ${packages.map((p) => `${p.id}${p.deps.length ? `<-${p.deps.join("+")}` : ""}`).join(", ")}`);
    for (const [i, ph] of (phases ?? []).entries()) out(`  phase ${i + 1} ${ph.id}: ${ph.packages.join(", ")}; try: ${ph.try}`);
    return 0;
  } finally {
    log.close();
  }
}
