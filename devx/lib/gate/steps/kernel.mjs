// kernel.selftest (WP-06-05): the kernel suite in shards, each judged against its own trailer, with a clock reread of clock-only
// cases alone. One step id, so history and --only stay valid.
//   TL_SELFTEST_SHARDS  number of shards (default 4)
//   TL_SELFTEST_PAR     shards at once (default 1, at most 3; the owner's ruling of 1 Dec allows parallel shards: run the gate
//                       under the machine's governor with as many slots)
// Cap per shard: the larger of 30 minutes and 8 times the shard's recorded seconds (selftest.weights.tsv via --list; 8 is the
// ratio measured on 21 Nov: 23.4 s per case at load 15.78 against 2.8 s quiet). Each shard's whole output stays in
// .tl/gate-kernel/shard-<i>.log. The step never returns clockOnly (the engine would rerun the whole suite): it rereads the
// clock-only cases itself, one at a time, and a clock check red twice on a busy machine is "could not run", not FAIL.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawn } from "node:child_process";
import { clockOnlyFile } from "../flaky.mjs";
import { judgeScript, NO_GODOT } from "../godot-step.mjs";
import { judge as judgeQuiet, sample } from "../../perf/quiet.mjs";

export const id = "kernel.selftest";
export const tiers = ["full"];
export const paths = ["engine/kernel/**", "engine/tools/selftest.sh", "engine/tools/selftest.plan.mjs", "engine/tools/selftest.manifest.tsv", "engine/tools/selftest.d/**", "engine/tools/tl.sh", "engine/project.godot", "contracts/RUNNER.md"];

export const MIN_CAP_MS = 30 * 60 * 1000;
export const CAP_FACTOR = 8;
const TRAILER = /^selftest: (\d+) passed, (\d+) failed/m;
const SCRIPT = "engine/tools/selftest.sh";

/** "shard i/n: S s, B blocks: ..." lines of selftest.sh --list --shard=1/n -> [{i, seconds, blocks}] */
export function parsePlan(stdout, n) {
  const out = [];
  for (const m of String(stdout).matchAll(/^shard (\d+)\/(\d+): (\d+) s, (\d+) blocks/gm)) if (Number(m[2]) === n) out.push({ i: Number(m[1]), seconds: Number(m[3]), blocks: Number(m[4]) });
  return out.length === n ? out : null;
}
export const capOf = (seconds) => Math.max(MIN_CAP_MS, CAP_FACTOR * seconds * 1000);

/** The block of each case a shard ran, from its cases.tsv. */
function blockOf(dir) {
  const m = new Map();
  try { for (const l of fs.readFileSync(path.join(dir, "cases.tsv"), "utf8").split(/\r?\n/)) { const [b, c] = l.split("\t"); if (c) m.set(c, b); } } catch { /* none */ }
  return m;
}

/** The testable core. io = {
 *    importCache() -> {code, stdout, stderr},  plan(n) -> {code, stdout},
 *    shard(i, n, dir, timeoutMs) -> Promise<{code, stdout, stderr, timedOut?, signal?}>,
 *    reread(name, block, dir) -> {code, stdout},  machine() -> Promise<{quiet, util, probe}>,  keep(i, text), mkdir(i) -> dir }
 *  -> step result {ok, notRun?, found, completed, detail} */
export async function runShards({ n = 4, par = 1, io }) {
  const imp = io.importCache();
  if (imp.code !== 0) return { ok: false, notRun: true, detail: `the class cache could not be built (tl.sh import exit ${imp.code}): ${(imp.stderr || imp.stdout || "").trim().split(/\r?\n/).slice(-2).join(" | ").slice(0, 200)}` };
  const p = io.plan(n);
  const plan = p.code === 0 ? parsePlan(p.stdout, n) : null;
  if (!plan) return { ok: false, notRun: true, detail: `selftest.sh --list --shard=1/${n} gave no plan of ${n} shards (exit ${p.code})` };
  const results = new Array(n);
  let next = 0;
  const worker = async () => {
    while (next < n) {
      const k = next++;
      const i = k + 1, dir = io.mkdir(i), cap = capOf(plan[k].seconds);
      const r = await io.shard(i, n, dir, cap);
      io.keep(i, `${r.stdout ?? ""}${r.stderr ? "\n[stderr]\n" + r.stderr : ""}`);
      results[k] = { i, dir, cap, r, v: judgeScript(r, { label: `shard ${i}/${n}`, trailer: TRAILER, timeoutMs: cap, script: SCRIPT }) };
    }
  };
  await Promise.all(Array.from({ length: Math.max(1, Math.min(par, n)) }, worker));
  const found = results.reduce((a, x) => a + (x.v.found ?? 0), 0), completed = results.reduce((a, x) => a + (x.v.completed ?? 0), 0);
  const secs = results.map((x) => `${Math.round((x.r.ms ?? 0) / 1000)} s`).join(", ");
  const killed = results.filter((x) => x.v.notRun);
  const stopped = results.filter((x) => !x.v.notRun && (!TRAILER.test(x.r.stdout ?? "") || x.r.timedOut));
  if (stopped.length) {
    const words = stopped.map((x) => x.r.timedOut ? `shard ${x.i}/${n} timed out after ${Math.round(x.cap / 1000)} s after ${x.v.completed} cases` : `shard ${x.i}/${n} stopped before its trailer after ${x.v.completed} cases (exit ${x.r.code})`);
    return { ok: false, found, completed, detail: `${words.join("; ")}; ${stopped.map((x) => x.v.detail).join(" | ")}`.slice(0, 600) };
  }
  if (killed.length) return { ok: false, notRun: true, found, completed, detail: killed.map((x) => x.v.detail).join(" | ") };
  // every shard finished: which cases failed, and are they all clock-only?
  const failed = [];
  for (const x of results) {
    const blocks = blockOf(x.dir);
    for (const m of String(x.r.stdout).matchAll(/^FAIL ([^\s:]+)/gm)) failed.push({ name: m[1], shard: x.i, block: blocks.get(m[1]) ?? null, clock: clockOnlyFile(path.join(x.dir, m[1] + ".json")) });
  }
  const badExit = results.filter((x) => x.r.code !== 0 && !failed.some((f) => f.shard === x.i));
  if (!failed.length && !badExit.length) return { ok: true, found, completed, detail: `${completed} cases passed in ${n} shards (${secs})` };
  const real = failed.filter((f) => !f.clock || !f.block);
  if (real.length || badExit.length) {
    const names = real.map((f) => `${f.name} (shard ${f.shard}/${n}${f.block ? ", " + f.block : ""})`);
    const extra = badExit.map((x) => `shard ${x.i}/${n} exited ${x.r.code} with no FAIL line`);
    const f0 = real.find((f) => f.block);
    const again = f0 ? `bash ${SCRIPT} --block=${f0.block} ${f0.name}` : `bash ${SCRIPT} --block=<block> <case>`;
    return { ok: false, found, completed, detail: `${failed.length} failed: ${[...names, ...extra].slice(0, 6).join(", ")}${failed.length > 6 ? " ..." : ""}; rerun one alone: ${again}; shards ${secs}` };
  }
  // clock-only, all of them: reread each case alone, after the last shard.
  const passed = [], red = [];
  for (const f of failed) {
    const r = io.reread(f.name, f.block, io.mkdir(`reread-${f.name}`));
    const ok = r.code === 0 && new RegExp(`^PASS ${f.name.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}(\\s|$)`, "m").test(r.stdout);
    if (ok) passed.push(f); else red.push({ ...f, clockAgain: r.clockAgain === true });
  }
  if (!red.length) return { ok: true, found, completed, detail: `flaky-retry-passed: ${passed.map((f) => f.name).join(", ")}; ${completed} cases in ${n} shards (${secs}); green on a reread alone` };
  const realAgain = red.filter((f) => !f.clockAgain);
  if (realAgain.length) return { ok: false, found, completed, detail: `${realAgain.map((f) => f.name).join(", ")} failed again on a reread alone, not on clock checks only` };
  const m = await io.machine();
  const fig = `use ${Math.round(m.util * 100)} %, probe ${m.probe}`;
  if (!m.quiet) return { ok: false, notRun: true, found, completed, detail: `could not run: ${red.map((f) => f.name).join(", ")} ${red.length > 1 ? "are clock checks" : "is a clock check"} and the machine is busy (${fig}): not judged` };
  return { ok: false, found, completed, detail: `${red.map((f) => f.name).join(", ")} failed its clock check twice on a quiet machine (${fig})` };
}

/** One child, async: {code, stdout, stderr, ms, timedOut?, signal?} like ctx.run, never throws. */
function spawnAsync(cmd, args, { cwd, env, timeout }) {
  return new Promise((resolve) => {
    const t0 = Date.now();
    let stdout = "", stderr = "", timedOut = false;
    let child;
    try { child = spawn(cmd, args, { cwd, env: { ...process.env, ...env }, shell: false }); } catch (e) { resolve({ code: 2, stdout, stderr: String(e), ms: 0 }); return; }
    child.stdout.on("data", (d) => { stdout += d; });
    child.stderr.on("data", (d) => { stderr += d; });
    const t = setTimeout(() => { timedOut = true; child.kill(); }, timeout);
    child.on("error", (e) => { stderr += String(e); });
    child.on("close", (code, signal) => {
      clearTimeout(t);
      resolve({ code: code ?? 1, stdout, stderr, ms: Date.now() - t0, ...(timedOut ? { timedOut: true } : {}), ...(signal ? { signal } : {}) });
    });
  });
}

export async function run(ctx) {
  if (!ctx.resolveGodot()) return { ok: false, notRun: true, detail: NO_GODOT };
  const n = Math.max(1, Number(process.env.TL_SELFTEST_SHARDS) || 4);
  const par = Math.min(3, Math.max(1, Number(process.env.TL_SELFTEST_PAR) || 1));
  const script = path.join(ctx.ENGINE, "tools", "selftest.sh");
  const logs = path.join(ctx.REPO, ".tl", "gate-kernel");
  fs.mkdirSync(logs, { recursive: true });
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "tl_gate_kernel_"));
  const sh = process.platform === "win32" && fs.existsSync("C:/Program Files/Git/bin/bash.exe") ? "C:/Program Files/Git/bin/bash.exe" : "bash";
  const godot = ctx.resolveGodot();
  const env = (dir) => ({ TL_QUIET: "1", TL_GODOT: godot, TL_SELFTEST_DIR: dir, TL_SELFTEST_LAST: path.join(dir, "last.txt") });
  try {
    return await runShards({ n, par, io: {
      importCache: () => ctx.bash(path.join(ctx.ENGINE, "tools", "tl.sh"), ["import"], { cwd: ctx.REPO, timeout: 15 * 60 * 1000 }),
      plan: (k) => ctx.bash(script, ["--list", `--shard=1/${k}`], { cwd: ctx.REPO, timeout: 60 * 1000 }),
      shard: (i, k, dir, cap) => spawnAsync(sh, [script, `--shard=${i}/${k}`], { cwd: ctx.REPO, env: env(dir), timeout: cap }),
      reread: (name, block, dir) => {
        const r = ctx.bash(script, [`--block=${block}`, name], { cwd: ctx.REPO, timeout: MIN_CAP_MS, env: env(dir) });
        return { ...r, clockAgain: clockOnlyFile(path.join(dir, name + ".json")) };
      },
      machine: async () => judgeQuiet([await sample(1500), await sample(1500)]),
      keep: (i, text) => fs.writeFileSync(path.join(logs, `shard-${i}.log`), text),
      mkdir: (i) => { const d = path.join(tmp, String(i)); fs.mkdirSync(d, { recursive: true }); return d; },
    } });
  } finally { fs.rmSync(tmp, { recursive: true, force: true }); }
}
