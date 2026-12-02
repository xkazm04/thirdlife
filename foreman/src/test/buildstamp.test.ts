// WP-09-06: a build carries what it was built from, and a stale build cannot start a job.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { GUARDED, buildStatus, hashSource, stampBuild, staleGate, staleLine } from "../buildstamp.js";
import { PKG_ROOT } from "../paths.js";

const made: string[] = [];
after(() => { for (const d of made) fs.rmSync(d, { recursive: true, force: true, maxRetries: 5, retryDelay: 50 }); });

function pkg(files: Record<string, string>): string {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), "tl-stamp-"));
  made.push(root);
  for (const [rel, text] of Object.entries(files)) {
    fs.mkdirSync(path.dirname(path.join(root, rel)), { recursive: true });
    fs.writeFileSync(path.join(root, rel), text);
  }
  return root;
}

test("a stamp of another source is stale, its own is fresh, none is unstamped; tests are not source", () => {
  const root = pkg({ "src/a.ts": "export const a = 1;\n", "src/test/a.test.ts": "x" });
  assert.equal(buildStatus(root).status, "unstamped");
  fs.mkdirSync(path.join(root, "dist"));
  fs.writeFileSync(path.join(root, "dist", "BUILD.json"), JSON.stringify({ schema: "tl.foreman.build/1", srcHash: "0".repeat(40), builtAt: "2026-11-25T13:52:00.000Z", files: { "src/a.ts": "0".repeat(40) } }));
  const st = buildStatus(root);
  assert.equal(st.status, "stale");
  assert.equal(st.status === "stale" && st.changed, 1);
  assert.match(staleLine(st) ?? "", /^foreman: this build is older than its source \(built 2026-11-25T13:52:00.000Z, 1 source file\(s\) changed since\): run "npm run build" in foreman\/$/);
  const s = stampBuild(root);
  assert.deepEqual(Object.keys(s.files), ["src/a.ts"], "src/test is left out");
  assert.equal(buildStatus(root).status, "fresh");
  fs.writeFileSync(path.join(root, "src", "test", "a.test.ts"), "changed");
  assert.equal(buildStatus(root).status, "fresh", "a test edit does not make the build stale");
  fs.writeFileSync(path.join(root, "src", "b.ts"), "export const b = 2;\n");
  const st2 = buildStatus(root);
  assert.equal(st2.status === "stale" && st2.changed, 1, "an added file counts");
  assert.equal(hashSource(root).srcHash.length, 40);
});

test("a dist without src beside it counts as fresh (no-source); guarded commands refuse a stale build, others warn", () => {
  const bare = pkg({ "dist/BUILD.json": "{}" });
  assert.equal(buildStatus(bare).status, "no-source");
  assert.equal(staleGate("run", {}, bare, () => {}), undefined);
  const root = pkg({ "src/a.ts": "1" });
  const errs: string[] = [];
  for (const cmd of GUARDED) assert.equal(staleGate(cmd, {}, root, (s) => errs.push(s)), 2, cmd);
  assert.equal(errs.length, GUARDED.length);
  assert.equal(staleGate("run", { TL_FOREMAN_STALE_OK: "1" }, root, (s) => errs.push(s)), undefined, "the developer's way through");
  assert.equal(staleGate("status", {}, root, (s) => errs.push(s)), undefined, "a read-only command goes on");
  assert.match(errs.at(-1) ?? "", /warning only: "status"/);
  assert.equal(staleGate("help", {}, root, (s) => errs.push(s)), undefined);
});

test("a copy of dist beside a changed src, started as a process, refuses `run` with exit 2 and the line", () => {
  // The copy lives inside foreman/dist (ignored by git) so its imports find foreman/node_modules by walking up; the two
  // repo-relative imports of dist (../../devx/lib/cards/*.mjs) find a copy of that folder beside the package.
  const box = fs.mkdtempSync(path.join(PKG_ROOT, "dist", ".stamp-test-"));
  made.push(box);
  const root = path.join(box, "foreman");
  fs.cpSync(path.join(PKG_ROOT, "..", "devx", "lib", "cards"), path.join(box, "devx", "lib", "cards"), { recursive: true });
  for (const name of fs.readdirSync(path.join(PKG_ROOT, "dist")).filter((n) => n !== "test" && !n.startsWith(".stamp-test-"))) {
    fs.cpSync(path.join(PKG_ROOT, "dist", name), path.join(root, "dist", name), { recursive: true });
  }
  fs.copyFileSync(path.join(PKG_ROOT, "package.json"), path.join(root, "package.json"));
  for (const d of ["prompts", "data"]) fs.cpSync(path.join(PKG_ROOT, d), path.join(root, d), { recursive: true });
  fs.mkdirSync(path.join(root, "src"));
  fs.writeFileSync(path.join(root, "src", "paths.ts"), "export const changed = true;\n");
  stampBuild(root);
  const fresh = spawnSync(process.execPath, [path.join(root, "dist", "cli.js"), "probe", "--adapter", "fake"], { encoding: "utf8", env: { ...process.env, TL_FOREMAN_STALE_OK: "" } });
  assert.equal(fresh.status, 0, fresh.stderr);
  assert.match(fresh.stdout, /^build {7}[0-9a-f]{12} \S+ \(fresh\)$/m);
  fs.appendFileSync(path.join(root, "src", "paths.ts"), "\n");
  const r = spawnSync(process.execPath, [path.join(root, "dist", "cli.js"), "run", "x"], { encoding: "utf8", env: { ...process.env, TL_FOREMAN_STALE_OK: "" } });
  assert.equal(r.status, 2, r.stdout + r.stderr);
  assert.match(r.stderr, /^foreman: this build is older than its source \(built \S+, 1 source file\(s\) changed since\): run "npm run build" in foreman\/$/m);
  assert.equal(r.stdout, "", "nothing ran");
  const p = spawnSync(process.execPath, [path.join(root, "dist", "cli.js"), "probe", "--adapter", "fake"], { encoding: "utf8", env: { ...process.env, TL_FOREMAN_STALE_OK: "" } });
  assert.equal(p.status, 0, "probe only warns");
  assert.match(p.stdout, /^build {7}[0-9a-f]{12} \S+ \(STALE\)$/m);
});

test("this package's own build is stamped and fresh (npm run build / pretest stamp it)", () => {
  assert.equal(buildStatus(PKG_ROOT).status, "fresh");
});
