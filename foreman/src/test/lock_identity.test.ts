// WP-09-09 (night of 2 Dec, plan 09 F12): a dead Foreman's lock is recognized. A lock whose pid now belongs to a live
// process that is not a Foreman (a reused pid after a hard kill or a reboot) never blocks `resume` and never swallows
// a request into an inbox nobody reads. Red on main 797590ae: JobLog.open threw "another Foreman (pid N) holds" and
// requestChange wrote an inbox line.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import { spawn, type ChildProcess } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { cleanup, foremanFor, readEvents, tempDir, tempJob } from "./helpers.js";
import { JobLog } from "../joblog.js";
import { foremanFrom, holder, readLock } from "../lockid.js";
import { lockHolder, requestChange } from "../requests.js";

const kids: ChildProcess[] = [];
after(() => { for (const k of kids) k.kill(); cleanup(); });
const WIN = process.platform === "win32";

/** A live node process whose command line names `tag` (a stand-in for a reused pid, or for a live Foreman). */
async function live(tag: string): Promise<number> {
  const k = spawn(process.execPath, ["-e", "setTimeout(() => {}, 30000)", tag], { stdio: "ignore", windowsHide: true });
  kids.push(k);
  await new Promise((r) => k.once("spawn", r));
  return k.pid as number;
}

test("lock identity: image name and command line decide; anything unreadable is unknown", () => {
  assert.equal(foremanFrom("Godot_v4.7.2-stable_win64_console.exe", "godot --headless"), false, "not node.exe");
  assert.equal(foremanFrom("node.exe", "node -e setTimeout(() => {}, 30000)"), false, "node without cli.js or foreman");
  assert.equal(foremanFrom("node.exe", "\"C:\\Program Files\\nodejs\\node.exe\" C:/x/third-life/foreman/dist/cli.js run job"), true);
  assert.equal(foremanFrom("node.exe", null), "unknown", "a command line Windows would not show us");
  assert.equal(foremanFrom(undefined, undefined), "unknown");
  assert.deepEqual(holder(999999999), { alive: false, foreman: "unknown" });
  assert.equal(holder(process.pid, "linux").foreman, "unknown", "elsewhere a live pid is never proven foreign");
});

test("lock identity: a lock held by a live process that is not a Foreman is replaced by JobLog.open, and a change request is logged, not put in the inbox", { skip: !WIN && "the identity call is Windows only (Get-CimInstance); elsewhere a live pid stays held" }, async () => {
  const pid = await live("not-the-builder");
  assert.deepEqual(holder(pid), { alive: true, foreman: false });

  const dir = tempDir("lockid");
  fs.writeFileSync(path.join(dir, "foreman.lock"), String(pid));
  assert.equal(readLock(path.join(dir, "foreman.lock")).stale, true);
  const log = JobLog.open(dir);
  assert.equal(fs.readFileSync(path.join(dir, "foreman.lock"), "utf8"), String(process.pid), "the lock is ours now");
  log.close();

  const job = tempJob("lockid-change");
  await foremanFor(job, { promoteTo: "job" }).foreman.run(); // a change needs something merged
  fs.writeFileSync(path.join(job.jobDir, "foreman.lock"), String(pid));
  assert.equal(lockHolder(job.jobDir).alive, false);
  const said: string[] = [];
  assert.equal(requestChange(job.jobDir, "make the ball bigger", "court", (s) => said.push(s)), "log", said.join("\n"));
  assert.ok(readEvents(job.jobDir).some((e) => e.type === "change_requested" && e.text === "make the ball bigger"));
  assert.equal(fs.existsSync(path.join(job.jobDir, "inbox.jsonl")) && fs.readFileSync(path.join(job.jobDir, "inbox.jsonl"), "utf8").trim() !== "", false, "nothing in the inbox");
});

test("lock identity: a live Foreman's lock still holds (a command line naming foreman or cli.js); requests go to its inbox", { skip: !WIN && "the identity call is Windows only" }, async () => {
  const pid = await live("foreman/dist/cli.js run stand-in");
  assert.deepEqual(holder(pid), { alive: true, foreman: true });
  const dir = tempDir("lockid-held");
  fs.writeFileSync(path.join(dir, "foreman.lock"), String(pid));
  assert.throws(() => JobLog.open(dir), new RegExp(`another Foreman \\(pid ${pid}\\) holds`));
  assert.equal(fs.readFileSync(path.join(dir, "foreman.lock"), "utf8"), String(pid), "the live Foreman's lock is untouched");
  const job = tempJob("lockid-inbox");
  await foremanFor(job, { promoteTo: "job" }).foreman.run();
  fs.writeFileSync(path.join(job.jobDir, "foreman.lock"), String(pid));
  assert.equal(requestChange(job.jobDir, "make the ball bigger", "court", () => {}), "inbox");
});
