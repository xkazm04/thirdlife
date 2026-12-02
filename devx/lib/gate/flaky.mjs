// Clock-only failure detection for the Godot-backed steps (kernel selftest, seeds, packs).
// Evidence (contracts/RUNNER.md "Wall-clock exceptions"): only a tick over 250 ms on a machine without a process clock, a run the
// machine starved, and the frame-time budgets (the four checks of CLOCK_CHECKS) read a clock.
// The shell scripts print `FAIL <case>: <why>` and keep each case's report in $TL_SELFTEST_DIR/<case>.json, so we read those.
// WP-06-04: the verdict reads the report as JSON, not a text marker: clock-only means ONLY clock checks failed.
import fs from "node:fs";
import path from "node:path";

/** The checks that judge frame time (wall time between physics callbacks: engine/kernel/host/invariants.gd). */
export const CLOCK_CHECKS = ["invariants.frame_budget", "invariants.many_budget", "invariants.solo_budget", "invariants.solo_frame_budget"];

// Text markers for a FAIL line or a report text that cannot be parsed as one report (item.sh, ui.sh print no report files).
export const CLOCK_MARKERS = [/"reason":"tick_timeout"/, ...CLOCK_CHECKS.map((id) => new RegExp(`"id":"${id.replace(/\./g, "\\.")}","ok":false`)), /"message":"starved: /];

/** True when a tl.verify/1 report failed for the clock alone:
 *  (a) outcome failed, at least one check failed, every failed check is a CLOCK_CHECK and every error is of kind "budget";
 *  (b) outcome not_run and an error message starts with "starved:" (the machine starved the run: RUNNER.md);
 *  (c) watchdog.reason tick_timeout WITHOUT watchdog.cpu_ms (the wall-time fallback of a machine without a process clock).
 *  A tick_timeout that carries cpu_ms is processor time: the pack's own failure (contracts/RUNNER.md:122), never clock-only. */
export function clockOnlyReport(report) {
  if (!report || typeof report !== "object") return false;
  const errors = Array.isArray(report.errors) ? report.errors : [];
  const wd = report.watchdog;
  if (wd && typeof wd === "object" && wd.reason === "tick_timeout") return wd.cpu_ms === undefined;
  if (report.outcome === "not_run") return errors.some((e) => typeof e?.message === "string" && e.message.startsWith("starved:"));
  if (report.outcome !== "failed") return false;
  const failedChecks = (Array.isArray(report.checks) ? report.checks : []).filter((c) => c && c.ok === false);
  if (!failedChecks.length) return false;
  return failedChecks.every((c) => CLOCK_CHECKS.includes(c.id)) && errors.every((e) => e?.kind === "budget");
}

/** A report file -> clockOnlyReport of its JSON; a file that is missing or does not parse is real (false). */
export function clockOnlyFile(file) {
  try { return clockOnlyReport(JSON.parse(fs.readFileSync(file, "utf8"))); } catch { return false; }
}

export function failedCases(stdout) {
  return [...String(stdout).matchAll(/^FAIL ([^\s:]+)/gm)].map((m) => m[1]);
}

/** -> {failed:[names], clockOnly:boolean}. clockOnly needs >=1 failed case and EVERY failed case's report to be clock-only.
 *  A failure we cannot read (no report, no FAIL line, a report that does not parse) is never clock-only: unknown means real. */
export function classify(stdout, reportDir) {
  const failed = failedCases(stdout);
  if (!failed.length) return { failed, clockOnly: false };
  return { failed, clockOnly: failed.every((name) => clockOnlyFile(path.join(reportDir, name + ".json"))) };
}
