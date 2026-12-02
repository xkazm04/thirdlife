// WP-09-02 (plan 09): `follow` (moved from cli.ts unchanged).
import fs from "node:fs";
import { toPosix } from "./paths.js";

/**
 * `follow`: prints each event of a job log as one JSON line as it is appended, starting after `from`, and returns 0
 * when an event after `from` puts the job in a terminal state and nothing follows it. It never opens the log for
 * writing and holds no lock. Only complete lines are read: a torn last line (a write in progress, or one cut by a
 * kill and later removed by the writer) is waited for, never printed. Each seq is printed at most once.
 */
export async function followLog(file: string, opts: { from?: number; pollMs?: number; idleMs?: number; out: (s: string) => void }): Promise<number> {
  const pollMs = opts.pollMs ?? 150;
  const from = opts.from ?? 0;
  let offset = 0;
  let printed = from;
  let terminal = false;
  let idleSince = Date.now();
  for (;;) {
    let size = 0;
    try {
      size = fs.statSync(file).size;
    } catch {
      size = 0;
    }
    // The writer cuts a torn tail off when it opens the log; we never read past a newline, so this only happens
    // when the file was replaced. Start over: seq numbers keep every event from being printed twice.
    if (size < offset) offset = 0;
    if (size > offset) {
      const fd = fs.openSync(file, "r");
      let buf: Buffer;
      try {
        buf = Buffer.alloc(size - offset);
        const n = fs.readSync(fd, buf, 0, buf.length, offset);
        buf = buf.subarray(0, n);
      } finally {
        fs.closeSync(fd);
      }
      const lastNl = buf.lastIndexOf(0x0a);
      if (lastNl >= 0) {
        for (const raw of buf.subarray(0, lastNl).toString("utf8").split("\n")) {
          const line = raw.endsWith("\r") ? raw.slice(0, -1) : raw;
          if (line.length === 0) continue;
          let ev: { seq?: unknown; type?: unknown; state?: unknown };
          try {
            ev = JSON.parse(line) as { seq?: unknown; type?: unknown; state?: unknown };
          } catch {
            process.stderr.write(`follow: a complete line of ${toPosix(file)} is not JSON; skipped\n`);
            continue;
          }
          if (typeof ev.seq !== "number") continue;
          terminal = ev.type === "job_state" && (ev.state === "done" || ev.state === "failed" || ev.state === "cancelled");
          if (ev.seq > printed) {
            opts.out(line);
            printed = ev.seq;
            idleSince = Date.now();
          } else if (ev.seq <= from) terminal = false;
        }
        offset += lastNl + 1;
      }
    }
    if (terminal && printed > from) return 0;
    if (opts.idleMs !== undefined && Date.now() - idleSince > opts.idleMs) return 4;
    await new Promise<void>((r) => setTimeout(r, pollMs));
  }
}
