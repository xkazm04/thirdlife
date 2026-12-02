// WP-09-02 (plan 09): a job's own runner settings, <job>/foreman.config.json, and the fixture copy (moved from cli.ts unchanged).
import fs from "node:fs";
import path from "node:path";
import { schemaErrors } from "./builder/json.js";
import { FAKE_RUNNER, PKG_ROOT } from "./paths.js";
import { UsageError } from "./cli_args.js";

/** Optional per-job settings in <job>/foreman.config.json. Unknown keys are errors. */
export interface JobConfig {
  /** Runner executable for this job; "@fake" is the bundled fake runner. Beats TL_GODOT, loses to --runner. */
  godot?: string;
  /** Engine directory for this job (relative to the job directory). Beats TL_ENGINE_DIR, loses to --engine-dir. */
  engineDir?: string;
}
export const JOB_CONFIG_FILE = "foreman.config.json";

export function readJobConfig(jobDir: string): JobConfig {
  const file = path.join(jobDir, JOB_CONFIG_FILE);
  if (!fs.existsSync(file)) return {};
  const raw = JSON.parse(fs.readFileSync(file, "utf8")) as Record<string, unknown>;
  const errs = schemaErrors(
    { type: "object", additionalProperties: false, properties: { godot: { type: "string", minLength: 1 }, engineDir: { type: "string", minLength: 1 } } },
    raw,
  );
  if (errs.length > 0) throw new UsageError(`${file}: ${errs.join("; ")}`);
  const cfg: JobConfig = {};
  if (typeof raw["godot"] === "string") cfg.godot = raw["godot"] === "@fake" ? FAKE_RUNNER : path.resolve(jobDir, raw["godot"]);
  if (typeof raw["engineDir"] === "string") cfg.engineDir = path.resolve(jobDir, raw["engineDir"]);
  return cfg;
}

/**
 * Copies the three-package fixture job in its pristine form: the log up to plan_set, the fake builder's script and
 * the job config. Whatever a run left behind in fixtures/job-paddle (if someone ran it in place) is not copied.
 */
export function copyFixture(dest: string, phases = false): void {
  const src = path.join(PKG_ROOT, "fixtures", phases ? "job-phases" : "job-paddle"); // job-phases: JOB.md 2026-11-20, a crazy brief in three phases
  fs.mkdirSync(dest, { recursive: true });
  const head = fs.readFileSync(path.join(src, "job.jsonl"), "utf8").split("\n").filter((l) => l.length > 0).slice(0, phases ? 6 : 4);
  fs.writeFileSync(path.join(dest, "job.jsonl"), head.map((l) => l + "\n").join(""));
  for (const f of ["fake-builder.json", JOB_CONFIG_FILE]) fs.copyFileSync(path.join(src, f), path.join(dest, f));
}
