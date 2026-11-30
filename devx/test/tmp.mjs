// Shared temp-dir helper for the devx tests: every directory made here is removed when the test process exits,
// so a suite run leaves nothing behind in os.tmpdir(). Not a test file (the runner globs *.test.mjs).
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const made = new Set();
let hooked = false;

/** Removes one directory now (Windows holds handles briefly, so retry). */
export function rmTmp(dir) {
  made.delete(dir);
  fs.rmSync(dir, { recursive: true, force: true, maxRetries: 5, retryDelay: 50 });
}

/** fs.mkdtempSync(os.tmpdir()/<prefix>XXXXXX) that is deleted at process exit. */
export function mkTmp(prefix) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), prefix));
  made.add(dir);
  if (!hooked) {
    hooked = true;
    process.on("exit", () => { for (const d of [...made]) { try { rmTmp(d); } catch { /* best effort */ } } });
  }
  return dir;
}
