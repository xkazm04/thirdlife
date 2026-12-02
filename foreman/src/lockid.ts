// WP-09-09 (night of 2 Dec, plan 09 F12): a dead Foreman's lock is recognized. foreman.lock holds a pid (its content
// stays a pid: engine/ui/job_model.gd reads it). Before this, "held" meant only that some process with that pid
// existed: after a hard kill or a reboot a reused pid made the lock look held, `run` and `resume` refused, and `change`
// and `answer` wrote to the inbox of a Foreman that did not exist. Now a live pid is asked who it is (Windows: one
// Get-CimInstance call, the form orphans.ts uses): a process proven NOT to be a Foreman (not node.exe, or a readable
// command line naming neither cli.js nor foreman) does not hold the lock. Anything unreadable stays held, as before:
// calling a live Foreman's lock stale would let two writers into one log.
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { removeWaiting } from "./removewait.js";

export type IsForeman = true | false | "unknown";
export interface Holder { alive: boolean; foreman: IsForeman }
export interface LockHolder extends Holder { pid?: number; stale: boolean }

function pidAlive(pid: number): boolean {
  try {
    process.kill(pid, 0);
    return true;
  } catch (e) {
    return (e as NodeJS.ErrnoException).code === "EPERM";
  }
}

/** Decides from a process's image name and command line (null: unreadable) whether it is a Foreman. */
export function foremanFrom(name: string | undefined, commandLine: string | null | undefined): IsForeman {
  if (name === undefined || name === "") return "unknown";
  if (name.toLowerCase() !== "node.exe" && name.toLowerCase() !== "node") return false;
  if (commandLine === null || commandLine === undefined || commandLine.trim() === "") return "unknown";
  return /cli\.js|foreman/i.test(commandLine) ? true : false;
}

/** Image name and command line of a live pid (Windows only); undefined when the call could not be read. */
function identity(pid: number): { gone: true } | { gone: false; name: string; commandLine: string | null } | undefined {
  const root = process.env["SystemRoot"] ?? process.env["windir"] ?? "C:\\Windows";
  const powershell = path.join(root, "System32", "WindowsPowerShell", "v1.0", "powershell.exe");
  const script = `$p = Get-CimInstance Win32_Process -Filter 'ProcessId=${pid}'; if ($p) { "ID|$($p.Name)|$($p.CommandLine)" } else { "NONE" }`;
  const r = spawnSync(powershell, ["-NoProfile", "-NonInteractive", "-Command", script], { encoding: "utf8", windowsHide: true, timeout: 30_000 });
  if (r.status !== 0 || typeof r.stdout !== "string") return undefined;
  const line = r.stdout.split(/\r?\n/).map((l) => l.trim()).find((l) => l === "NONE" || l.startsWith("ID|"));
  if (line === undefined) return undefined;
  if (line === "NONE") return { gone: true };
  const [, name = "", ...rest] = line.split("|");
  const cmd = rest.join("|");
  return { gone: false, name, commandLine: cmd === "" ? null : cmd };
}

/** Whether a pid is alive and whether it is a Foreman (true, false, or unknown when that cannot be read). */
export function holder(pid: number, platform: string = process.platform): Holder {
  if (!pidAlive(pid)) return { alive: false, foreman: "unknown" };
  if (platform !== "win32") return { alive: true, foreman: "unknown" };
  const id = identity(pid);
  if (id === undefined) return { alive: true, foreman: "unknown" };
  if (id.gone) return { alive: false, foreman: "unknown" };
  return { alive: true, foreman: foremanFrom(id.name, id.commandLine) };
}

/** Who holds a job's lock file. stale: no such process, or one proven not to be a Foreman (unknown counts as held). */
export function readLock(lockFile: string): LockHolder {
  if (!fs.existsSync(lockFile)) return { alive: false, foreman: "unknown", stale: true };
  const pid = Number(fs.readFileSync(lockFile, "utf8").trim());
  if (!Number.isInteger(pid) || pid <= 0) return { alive: false, foreman: "unknown", stale: true };
  if (pid === process.pid) return { pid, alive: true, foreman: true, stale: false };
  const h = holder(pid);
  return { pid, ...h, stale: !h.alive || h.foreman === false };
}

/**
 * Takes the lock for this process: created with the flag wx; on EEXIST the holder is asked, a stale lock (or this
 * process's own) is replaced and the create tried once more. Returns undefined when taken, else the live holder's pid.
 */
export function acquireLock(lockFile: string): number | undefined {
  for (let attempt = 0; attempt < 2; attempt++) {
    try {
      fs.writeFileSync(lockFile, String(process.pid), { flag: "wx" });
      return undefined;
    } catch (e) {
      if ((e as NodeJS.ErrnoException).code !== "EEXIST") throw e;
    }
    let h: LockHolder;
    try {
      h = readLock(lockFile);
    } catch {
      continue; // removed between the create and the read: try again
    }
    if (h.pid === process.pid) {
      fs.writeFileSync(lockFile, String(process.pid));
      return undefined;
    }
    if (!h.stale) return h.pid ?? -1;
    removeWaiting(lockFile); // a reader (Create) may hold it open for a moment (H1g)
  }
  return readLock(lockFile).pid ?? -1;
}
