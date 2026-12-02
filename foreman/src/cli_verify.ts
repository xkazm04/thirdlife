// WP-09-02 (plan 09): `verify` (the case of cli.ts main, moved unchanged).
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { VERBS, type Verb } from "./events.js";
import { restsOnAClock } from "./foreman.js";
import { toPosix } from "./paths.js";
import { UsageError, str, type Args } from "./cli_args.js";
import { makeVerifier } from "./cli_common.js";

/** `foreman verify <pack dir>`. */
export async function verifyCommand(a: Args, out: (s: string) => void): Promise<number> {
  const dir = a.pos[0];
  if (!dir || !fs.existsSync(dir)) throw new UsageError("usage: foreman verify <pack dir>");
  const verifier = makeVerifier(a);
  const all = (str(a, "verbs") ?? "all") === "all";
  const verbs = all ? [...VERBS] : (str(a, "verbs") as string).split(",").map((v) => v.trim());
  for (const v of verbs) if (!(VERBS as readonly string[]).includes(v)) throw new UsageError(`unknown verb "${v}" (${VERBS.join(", ")})`);
  const reports = path.resolve(str(a, "reports") ?? fs.mkdtempSync(path.join(os.tmpdir(), "tl-foreman-verify-")));
  const packDir = path.resolve(dir);
  out(`runner   ${toPosix(verifier.location.exe)} ${verifier.location.preArgs.map(toPosix).join(" ")}`.trimEnd());
  out(`engine   ${toPosix(verifier.location.engineDir)}`);
  out(`reports  ${toPosix(reports)}`);
  // Without explicit arguments, bot runs every test of the manifest and capture renders every declared camera.
  let tests: string[] = [];
  let cameras: string[] = [];
  try {
    const m = JSON.parse(fs.readFileSync(path.join(packDir, "pack.json"), "utf8")) as { tests?: unknown; cameras?: unknown };
    if (Array.isArray(m.tests)) tests = m.tests.filter((x): x is string => typeof x === "string");
    if (Array.isArray(m.cameras)) cameras = m.cameras.filter((x): x is string => typeof x === "string");
  } catch {
    /* lint reports a missing or broken manifest */
  }
  const runs: { verb: Verb; args: string[]; name: string }[] = [];
  for (const v of verbs as Verb[]) {
    const given = str(a, `${v}-args`);
    if (given !== undefined) runs.push({ verb: v, args: given.split(" ").filter(Boolean), name: v });
    else if (v === "bot" && tests.length > 0) for (const t of tests) runs.push({ verb: v, args: [`--test=${t}`], name: `bot-${path.basename(t, ".gd")}` });
    else if (v === "capture") {
      if (cameras.length === 0 && all) out(`capture    -   skipped: the manifest declares no camera`);
      else if (cameras.length === 0) runs.push({ verb: v, args: [], name: v });
      for (const cam of cameras) {
        runs.push({ verb: v, args: [`--cam=${cam}`, `--out=${toPosix(path.join(reports, `capture-${cam}.png`))}`, ...(tests[0] !== undefined ? [`--test=${tests[0]}`] : [])], name: `capture-${cam}` });
      }
    } else runs.push({ verb: v, args: [], name: v });
  }
  let allOk = true;
  for (const run of runs) {
    let r = await verifier.run({ verb: run.verb, args: run.args, packDir, reportFile: path.join(reports, `${run.name}.json`) });
    let retried = "";
    if (!r.ok && run.verb === "capture") {
      // The capture window can die in the graphics driver under GPU load: one more try before it is a failure.
      retried = "  (second attempt; the first failed)";
      r = await verifier.run({ verb: run.verb, args: run.args, packDir, reportFile: path.join(reports, `${run.name}.json`) });
    }
    if (!r.ok && restsOnAClock(r)) {
      // JOB.md: a verdict whose only failure is clock-based is run once more; both runs are shown, the second decides.
      out(`${run.name.padEnd(10)} ${r.level}  FAILED  exit=${r.exitCode ?? "-"}  ${r.durationMs}ms  ${r.summary}  (clock-based: running it once more)  [${toPosix(r.reportFile)}]`);
      retried = "  (second run of a clock-based verdict; this one decides)";
      r = await verifier.run({ verb: run.verb, args: run.args, packDir, reportFile: path.join(reports, `${run.name}-again.json`) });
    }
    allOk &&= r.ok;
    out(`${run.name.padEnd(10)} ${r.level}  ${r.ok ? "ok    " : "FAILED"}  exit=${r.exitCode ?? "-"}  ${r.durationMs}ms  ${r.flags.length ? `flags=${r.flags.join(",")}  ` : ""}${r.summary}${retried}  [${toPosix(r.reportFile)}]`);
    if (!r.ok && !all) break;
  }
  return allOk ? 0 : 1;
}
