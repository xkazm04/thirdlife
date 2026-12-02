// engine/tools/selftest.sh as an operator steers it: [plan]/[block] lines, --block (with the blocks its "# needs:" lines name),
// --failed (from the last run's record), and the positional case filter keeping its meaning.
// WP-06-01: a run without a name filter also checks its cases against fixtures/selftest-blocks/selftest.manifest.tsv and prints one
// more verdict (PASS selftest.manifest), so each such trailer counts one case more than before; nothing else moved.
// Hermetic: TL_SELFTEST_BLOCKS points the real runner at devx/test/fixtures/selftest-blocks, whose blocks only call verdict, so
// no case starts Godot (TL_GODOT names a path that does not exist; nothing would run it).
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { mkTmp } from "./tmp.mjs";

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const BLOCKS = path.join(REPO, "devx", "test", "fixtures", "selftest-blocks");
const WIN = process.platform === "win32";
const BASH = WIN && fs.existsSync("C:/Program Files/Git/bin/bash.exe") ? "C:/Program Files/Git/bin/bash.exe" : "bash";
const fwd = (p) => p.split(path.sep).join("/");

function sandbox() {
  const dir = fwd(mkTmp("tl_selftest_runner_"));
  return { dir, last: `${dir}/last.txt`, out: `${dir}/out` };
}
function run(sb, args = [], extra = {}) {
  const env = { ...process.env, TL_SELFTEST_BLOCKS: fwd(BLOCKS), TL_SELFTEST_LAST: sb.last, TL_SELFTEST_DIR: sb.out,
    TL_GODOT: `${sb.dir}/no_godot.exe`, ...extra };
  delete env.TL_SELFTEST_OUTER;   // a run of this test is never nested inside another selftest run
  const r = spawnSync(BASH, ["engine/tools/selftest.sh", ...args], { cwd: REPO, env, encoding: "utf8", timeout: 60000 });
  const out = (r.stdout ?? "").replace(/\r/g, "");
  return { code: r.status, out, lines: out.split("\n").filter(Boolean), stderr: r.stderr ?? "" };
}
const at = (lines, re) => lines.findIndex((l) => re.test(l));
const trailer = (out) => (out.match(/^selftest: \d+ passed, \d+ failed/m) ?? [""])[0];

test("case 1: a whole run prints its plan and each block around its cases; _ blocks never run; counts and exit unchanged", () => {
  const sb = sandbox();
  const r = run(sb);
  assert.match(r.lines[0], /^\[plan\] 3 blocks/, r.out);
  const startA = at(r.lines, /^\[block\] 010-a\.sh$/), one = at(r.lines, /^PASS a\.one/), two = at(r.lines, /^PASS a\.two/);
  const doneA = at(r.lines, /^\[block\] 010-a\.sh done: 2 passed, 0 failed/);
  assert.ok(startA >= 0 && startA < one && one < two && two < doneA, r.out);
  assert.ok(at(r.lines, /^FAIL b\.one/) > doneA, r.out);
  assert.doesNotMatch(r.out, /skipped\.ran|_040/);
  assert.match(r.out, /^PASS selftest\.manifest  \(4 cases of 3 blocks as listed\)$/m, "the case list law ran (fixtures/selftest-blocks/selftest.manifest.tsv)");
  assert.equal(trailer(r.out), "selftest: 4 passed, 1 failed");
  assert.equal(r.code, 1);
});

test("case 2: --block=020 sources only 020-b.sh", () => {
  const sb = sandbox();
  const r = run(sb, ["--block=020"]);
  assert.doesNotMatch(r.out, /a\.one/);
  assert.match(r.out, /^FAIL b\.one/m);
  assert.equal(trailer(r.out), "selftest: 1 passed, 1 failed");   // b.one, and PASS selftest.manifest over the block that ran
  assert.equal(r.code, 1);
});

test("case 3: --block=030 sources the block its '# needs:' line names first, and nothing else", () => {
  const sb = sandbox();
  const r = run(sb, ["--block=030"]);
  const a = at(r.lines, /^PASS a\.one/), c = at(r.lines, /^PASS c\.uses_a/);
  assert.ok(a >= 0 && c > a, r.out);
  assert.doesNotMatch(r.out, /b\.one|020-b/);
  assert.equal(trailer(r.out), "selftest: 4 passed, 0 failed");
  assert.equal(r.code, 0);
});

test("case 4: the last run's record names the failed block; --failed runs exactly it; no failed block -> exit 2", () => {
  const sb = sandbox();
  run(sb);
  assert.match(fs.readFileSync(sb.last, "utf8"), /^failed 020-b\.sh$/m);
  const f = run(sb, ["--failed"]);
  assert.doesNotMatch(f.out, /a\.one|c\.uses_a/);
  assert.match(f.out, /^FAIL b\.one/m);
  assert.equal(trailer(f.out), "selftest: 1 passed, 1 failed");
  assert.equal(f.code, 1);
  run(sb, ["--block=030"]);   // only passing blocks ran: the record keeps 020-b.sh failed (it did not run again)
  assert.match(fs.readFileSync(sb.last, "utf8"), /^failed 020-b\.sh$/m);
  fs.writeFileSync(sb.last, "passed 010-a.sh\npassed 030-c.sh\n");
  const none = run(sb, ["--failed"]);
  assert.match(none.out, /^selftest: the last run had no failed block/m);
  assert.equal(none.code, 2);
});

test("case 5: --block=999 matches no block: could not run (exit 2), never a pass", () => {
  const sb = sandbox();
  const r = run(sb, ["--block=999"]);
  assert.match(r.out, /^selftest: no block matches 999/m);
  assert.equal(r.code, 2);
});

test("GUARD: the positional filter keeps its meaning: every block sourced, only matching cases; no match exits 2", () => {
  const sb = sandbox();
  const a = run(sb, ["a."]);
  assert.match(a.out, /^PASS a\.one/m); assert.match(a.out, /^PASS a\.two/m);
  assert.doesNotMatch(a.out, /^(PASS|FAIL) (b|c)\./m);
  assert.match(a.out, /^\[block\] 030-c\.sh$/m, "every block is still sourced");
  assert.equal(trailer(a.out), "selftest: 2 passed, 0 failed");
  assert.equal(a.code, 0);
  const none = run(sb, ["nomatch"]);
  assert.match(none.out, /^selftest: no case matches the filter/m);
  assert.equal(none.code, 2);
});
