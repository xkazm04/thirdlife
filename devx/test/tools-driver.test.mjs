// engine/tools/lib/driver.sh: the one Godot lookup, path rule, pack search and window lock of the operator's drivers
// (tl.sh, world.sh, view.sh, proc.sh, ui.sh, item.sh, export.sh, look.sh, k.sh, rink.sh, selftest.sh).
// Hermetic: every case runs COPIES of engine/tools/*.sh in a temporary engine folder whose hard-coded Godot path is
// rewritten to a trap script, so no case can start the real Godot (a real Godot given an empty project does not exit:
// measured 1 Dec, 20 s until killed). The fake Godot writes its argv to $FAKE_ARGV (one record per start).
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { fileURLToPath, pathToFileURL } from "node:url";
import { mkTmp } from "./tmp.mjs";

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const TOOLS = path.join(REPO, "engine", "tools");
const WIN = process.platform === "win32";
const BASH = WIN && fs.existsSync("C:/Program Files/Git/bin/bash.exe") ? "C:/Program Files/Git/bin/bash.exe" : "bash";
const LITERAL = /(?:C:|\/c)\/Users\/kazda\/kiro\/gtai-spike\/tools\/godot\/Godot_v4\.7\.2-stable_win64_console\.exe/g;
const fwd = (p) => p.split(path.sep).join("/");
const NOT_RUN = /^NOT RUN .*no Godot.*tl doctor/m;

// ------------------------------------------------------------------------------------------------ the sandbox
const FAKE = `#!/bin/bash
# fake Godot: one record per start ("<<<" then one argument per line); a --log-file gets "[view] start"
{ echo "<<<"; for a in "$@"; do printf '%s\\n' "$a"; done; } >> "\${FAKE_ARGV:?}"
prev=""; for a in "$@"; do [ "$prev" = "--log-file" ] && echo "[view] start" > "$a"; prev="$a"; done
exit 0
`;
function sandbox() {
  const root = fwd(fs.realpathSync.native(mkTmp("tl_driver_test_")));
  const eng = `${root}/engine`;
  const sb = { root, eng, fake: `${root}/fake_godot`, argv: `${root}/argv.txt`, trap: `${root}/trap.txt`, tmp: `${root}/tmp` };
  const copy = (from, to) => {
    fs.mkdirSync(to, { recursive: true });
    for (const f of fs.readdirSync(from)) if (f.endsWith(".sh")) {
      fs.writeFileSync(`${to}/${f}`, fs.readFileSync(path.join(from, f), "utf8").replace(LITERAL, `${root}/trap_godot`));
    }
  };
  copy(TOOLS, `${eng}/tools`);
  if (fs.existsSync(path.join(TOOLS, "lib"))) copy(path.join(TOOLS, "lib"), `${eng}/tools/lib`);
  for (const p of ["seeds/seed_paddle", "seeds/seed_drive", "kernel/world/packs/w_pile", "kernel/examples", "packs"]) {
    fs.mkdirSync(`${eng}/${p}`, { recursive: true });
    if (/seed_|w_pile/.test(p)) fs.writeFileSync(`${eng}/${p}/pack.json`, '{"tests": ["tests/bot.gd"]}\n');
  }
  fs.mkdirSync(sb.tmp, { recursive: true });
  fs.writeFileSync(sb.fake, FAKE, { mode: 0o755 });
  fs.writeFileSync(`${root}/trap_godot`, `#!/bin/bash\necho "$*" >> "${sb.trap}"\nexit 1\n`, { mode: 0o755 });
  return sb;
}
const GODOT_NAMES = ["godot", "godot4"].flatMap((n) => [n, `${n}.exe`, `${n}.cmd`, `${n}.bat`]);
function noGodotPath() {
  const key = Object.keys(process.env).find((k) => k.toUpperCase() === "PATH") ?? "PATH";
  return (process.env[key] ?? "").split(path.delimiter).filter((d) => d && !GODOT_NAMES.some((n) => fs.existsSync(path.join(d, n))));
}
/** The environment of one run: no TL_GODOT, no local.json, no fallback, no godot on PATH, TEMP inside the sandbox. */
function envOf(sb, extra = {}) {
  const drop = new Set(["PATH", "TEMP", "TMP", "TMPDIR", "TL_GODOT", "TL_ENGINE_DIR", "TL_LOCAL_JSON", "TL_GODOT_FALLBACK",
    "TL_WINDOW_LOCK", "TL_RAW", "TL_JSON", "TL_QUIET", "TL_WINDOW_POS", "TL_UI_QUIT_AFTER", "FAKE_ARGV"]);
  const e = {};
  for (const [k, v] of Object.entries(process.env)) if (!drop.has(k.toUpperCase())) e[k] = v;
  Object.assign(e, { PATH: noGodotPath().join(path.delimiter), TEMP: sb.tmp, TMP: sb.tmp, TMPDIR: sb.tmp, FAKE_ARGV: sb.argv,
    TL_LOCAL_JSON: `${sb.root}/no_local.json`, TL_GODOT_FALLBACK: `${sb.root}/no_godot.exe` });
  for (const [k, v] of Object.entries(extra)) { if (v === undefined) delete e[k]; else e[k] = v; }
  return e;
}
function sh(sb, script, args, extra = {}, timeout = 90000) {
  const r = spawnSync(BASH, [`${sb.eng}/tools/${script}`, ...args], { cwd: sb.root, env: envOf(sb, extra), encoding: "utf8", timeout });
  return { code: r.status, out: (r.stdout ?? "") + (r.stderr ?? ""), stderr: r.stderr ?? "", timedOut: r.error?.code === "ETIMEDOUT" };
}
const records = (sb) => (fs.existsSync(sb.argv) ? fs.readFileSync(sb.argv, "utf8").replace(/\r/g, "").split("<<<\n").filter(Boolean) : []);
const trapped = (sb) => (fs.existsSync(sb.trap) ? fs.readFileSync(sb.trap, "utf8") : "");
const esc = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
/** argv records with the sandbox folder, the run tags and the window-lock-free bits made stable. */
function normal(sb, recs) {
  return recs.map((r) => r.replace(new RegExp(esc(sb.root), "gi"), "<ROOT>").replace(/tl(view|world)_\d+_\d+/g, "tl$1_TAG")).join("<<<\n");
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
function lockHeldBy(sb, holder) {
  fs.mkdirSync(`${sb.tmp}/thirdlife_window.lock`, { recursive: true });
  fs.writeFileSync(`${sb.tmp}/thirdlife_window.lock/pid`, `${holder}\n`);
}
function deadPid() { return spawnSync(process.execPath, ["-e", ""]).pid; }

// ------------------------------------------------------------------------------------------------ behaviour cases
test("case 1: with TL_GODOT unset, .tl/local.json's godot is the one world.sh, tl.sh and item.sh start", () => {
  const sb = sandbox();
  fs.writeFileSync(`${sb.root}/local.json`, JSON.stringify({ godot: sb.fake }));
  const extra = { TL_LOCAL_JSON: `${sb.root}/local.json` };
  const runs = [["world.sh", ["run", "--packs=seed_paddle", "--frames=10"]], ["tl.sh", ["smoke", "--pack=engine/seeds/seed_paddle"]],
    ["item.sh", ["check", "engine/seeds/seed_paddle"]]];
  for (const [script, args] of runs) {
    const before = records(sb).length;
    const r = sh(sb, script, args, extra);
    assert.ok(records(sb).length > before, `${script} ${args.join(" ")} did not start the local.json Godot (exit ${r.code}): ${r.out.slice(0, 300)}`);
  }
  assert.equal(trapped(sb), "", "the hard-coded fallback ran");
});

test("case 2: no Godot anywhere: every driver exits 2 with one NOT RUN line naming tl doctor", () => {
  const sb = sandbox();
  const runs = [["world.sh", ["run", "--packs=seed_paddle", "--frames=10"]], ["view.sh", ["shot", "--packs=seed_paddle", `--out=${sb.root}/v.png`]],
    ["proc.sh", ["run", "--pack=seed_paddle"]], ["item.sh", ["check", "engine/seeds/seed_paddle"]], ["ui.sh", ["selftest"]],
    ["k.sh", ["validate"]], ["look.sh", ["slip", "1.4"]]];
  const bad = [];
  for (const [script, args] of runs) {
    const r = sh(sb, script, args);
    const lines = r.out.split(/\r?\n/).filter((l) => NOT_RUN.test(l));
    if (r.code !== 2 || lines.length !== 1) bad.push(`${script} ${args[0]}: exit ${r.code}, ${lines.length} NOT RUN lines: ${r.out.slice(0, 160).replace(/\s+/g, " ")}`);
  }
  assert.deepEqual(bad, []);
  assert.equal(trapped(sb), "", "the hard-coded fallback ran");
  assert.equal(records(sb).length, 0, "a Godot was started");
});

test("case 3: proc.sh finds a bare pack name in kernel/world/packs as world.sh does", () => {
  const sb = sandbox();
  const r = sh(sb, "proc.sh", ["run", "--pack=w_pile", "--frames=10"], { TL_GODOT: sb.fake });
  const want = `--pack=${sb.eng}/kernel/world/packs/w_pile\n`;
  assert.ok(records(sb).some((rec) => rec.toLowerCase().includes(want.toLowerCase())), `no start with ${want.trim()} (exit ${r.code}): ${r.out.slice(0, 300)}`);
});

async function waitsForLiveLock(script, args) {
  const sb = sandbox();
  lockHeldBy(sb, `win:${process.pid}`);
  const child = spawn(BASH, [`${sb.eng}/tools/${script}`, ...args], { cwd: sb.root, env: envOf(sb, { TL_GODOT: sb.fake }) });
  let err = ""; child.stderr.on("data", (d) => { err += d; }); child.stdout.on("data", () => {});
  const ended = new Promise((res) => child.on("exit", res));
  await sleep(3000);
  const early = records(sb).length;
  const said = err.includes("[lock] another test window is open");
  fs.rmSync(`${sb.tmp}/thirdlife_window.lock`, { recursive: true, force: true });
  const done = await Promise.race([ended.then(() => true), sleep(60000).then(() => false)]);
  if (!done) child.kill();
  assert.ok(said, `${script} did not say it waits for the lock: ${err.slice(0, 200)}`);
  assert.equal(early, 0, `${script} started the Godot while another test window held the lock`);
  assert.ok(done, `${script} did not end after the lock was released`);
  assert.ok(records(sb).length > 0, `${script} never started the Godot after the lock was released`);
}
test("case 4: ui.sh shot waits for a live window lock", () => waitsForLiveLock("ui.sh", ["shot", "--out=tmp/x.png"]));
test("case 4: k.sh cap waits for a live window lock", () => waitsForLiveLock("k.sh", ["cap", "main", "hero"]));

test("GUARD case 5: a lock whose holder is gone is taken over by world.sh tour, view.sh shot and ui.sh shot", () => {
  const sb = sandbox();
  fs.writeFileSync(`${sb.root}/walk.json`, "{}\n");
  const runs = [["world.sh", ["tour", `${sb.root}/walk.json`, `--out-dir=${sb.root}/pics`, "--pictures-only"]],
    ["view.sh", ["shot", "--packs=seed_paddle", `--out=${sb.root}/v.png`]], ["ui.sh", ["shot", `--out=${sb.root}/u.png`]]];
  const bad = [];
  for (const [script, args] of runs) {
    const dead = deadPid();
    lockHeldBy(sb, `win:${dead}`);
    const r = sh(sb, script, args, { TL_GODOT: sb.fake });
    if (!r.stderr.includes(`[lock] the holder (win:${dead}) is gone`)) bad.push(`${script}: ${r.stderr.slice(0, 160)}`);
    if (fs.existsSync(`${sb.tmp}/thirdlife_window.lock`)) bad.push(`${script} left the lock behind`);
  }
  assert.deepEqual(bad, []);
});

// ------------------------------------------------------------------------------------------------ argv golden
// Recorded from the pre-change scripts (BASE 8e72ffa3) with the same fake; <ROOT> = the sandbox (cwd, engine = <ROOT>/engine).
const GOLDEN = {
  "tl.sh smoke": "--headless\n--path\n<ROOT>/engine\nres://kernel/host/host.tscn\n--\nsmoke\n--pack=C:/x/y\n--seed=2\n--report=<ROOT>/r.json\n",
  "world.sh run": "--headless\n--fixed-fps\n60\n--path\n<ROOT>/engine\nres://kernel/host/host.tscn\n--\nworld\n--packs=<ROOT>/engine/seeds/seed_paddle,<ROOT>/engine/kernel/world/packs/w_pile\n--out=<ROOT>/o.jsonl\n",
  "view.sh shot": "--position\n0,1440\n--resolution\n1920x1080\n--rendering-driver\nd3d12\n--audio-driver\nDummy\n--fixed-fps\n60\n--log-file\n<ROOT>/tmp/tlview_TAG.log\n--path\n<ROOT>/engine\nres://kernel/host/host.tscn\n--\nworld-view\n--packs=<ROOT>/engine/seeds/seed_drive\n--out=<ROOT>/s.png\n--also=0:hero:<ROOT>/t.png\n--tag=tlview_TAG\n",
  // three attempts: the fake writes no picture
  "ui.sh shot": Array(3).fill("--position\n0,1440\n--resolution\n1920x1080\n--rendering-driver\nd3d12\n--path\n<ROOT>/engine\nres://ui/host.tscn\n--\n--jobs=<ROOT>/j\n--out=<ROOT>/u.png\n--bg=none\n").join("<<<\n"),
  "item.sh card": "--headless\n--path\n<ROOT>/engine\nres://kernel/share/item_tool.tscn\n--\ncard\n<ROOT>/d\n--lint=<ROOT>/l.json\n",
};
test("GUARD case 6: every driver's Godot command line is byte-identical to the pre-change one", () => {
  const runs = { "tl.sh smoke": ["tl.sh", ["smoke", "--pack=/c/x/y", "--seed=2", "--report=r.json"]],
    "world.sh run": ["world.sh", ["run", "--packs=seed_paddle,w_pile", "--out=o.jsonl"]],
    "view.sh shot": ["view.sh", ["shot", "--packs=seed_drive", "--out=s.png", "--also=0:hero:t.png"]],
    "ui.sh shot": ["ui.sh", ["shot", "--jobs=j", "--out=u.png", "--bg=none"]],
    "item.sh card": ["item.sh", ["card", "d", "--lint=l.json"]] };
  for (const [name, [script, args]] of Object.entries(runs)) {
    const sb = sandbox();
    sh(sb, script, args, { TL_GODOT: sb.fake });
    assert.equal(normal(sb, records(sb)), GOLDEN[name], `${name}: the Godot command line changed`);
  }
});

// ------------------------------------------------------------------------------------------------ the lookup itself
const LIB = `${fwd(TOOLS)}/lib/driver.sh`;
function tlGodot(env) {
  const r = spawnSync(BASH, ["-c", `source "${LIB}" && tl_godot`], { env, encoding: "utf8" });
  return { code: r.status, out: (r.stdout ?? "").trim(), err: r.stderr ?? "" };
}
test("GUARD case 7: TL_GODOT wins over local.json and the fallback; local.json over the fallback; the fallback over PATH", () => {
  const sb = sandbox();
  for (const n of ["a", "b", "c"]) fs.writeFileSync(`${sb.root}/godot_${n}.exe`, "");
  fs.mkdirSync(`${sb.root}/bin`); fs.writeFileSync(`${sb.root}/bin/godot`, FAKE, { mode: 0o755 });
  fs.writeFileSync(`${sb.root}/local.json`, JSON.stringify({ godot: `${sb.root}/godot_a.exe` }));
  const pathed = [fwd(path.join(sb.root, "bin")), ...noGodotPath()].join(path.delimiter);
  const base = { TL_LOCAL_JSON: `${sb.root}/local.json`, TL_GODOT_FALLBACK: `${sb.root}/godot_b.exe`, PATH: pathed };
  assert.equal(tlGodot(envOf(sb, { ...base, TL_GODOT: `${sb.root}/godot_c.exe` })).out, `${sb.root}/godot_c.exe`);
  assert.equal(tlGodot(envOf(sb, base)).out, `${sb.root}/godot_a.exe`);
  assert.equal(tlGodot(envOf(sb, { ...base, TL_LOCAL_JSON: `${sb.root}/none.json` })).out, `${sb.root}/godot_b.exe`);
  const viaPath = tlGodot(envOf(sb, { ...base, TL_LOCAL_JSON: `${sb.root}/none.json`, TL_GODOT_FALLBACK: `${sb.root}/none.exe` })).out;
  assert.equal(fwd(viaPath).toLowerCase(), `${sb.root}/bin/godot`.toLowerCase());
  const none = tlGodot(envOf(sb));
  assert.equal(none.code, 1); assert.equal(none.out, "");
});

test("GUARD case 7: selftest.sh exports the one resolved TL_GODOT to its blocks", () => {
  const sb = sandbox();
  fs.mkdirSync(`${sb.eng}/tools/selftest.d`, { recursive: true });
  fs.writeFileSync(`${sb.eng}/tools/selftest.d/100-probe.sh`, '# probe: what a block sees\nverdict probe.tl_godot "" "TL_GODOT=${TL_GODOT:-unset}"\n');
  fs.writeFileSync(`${sb.root}/local.json`, JSON.stringify({ godot: sb.fake }));
  const viaLocal = sh(sb, "selftest.sh", [], { TL_LOCAL_JSON: `${sb.root}/local.json` });
  assert.match(viaLocal.out, new RegExp(`PASS probe\\.tl_godot  \\(TL_GODOT=${esc(sb.fake)}\\)`));
  const given = sh(sb, "selftest.sh", [], { TL_LOCAL_JSON: `${sb.root}/local.json`, TL_GODOT: `${sb.root}/given` });
  assert.match(given.out, new RegExp(`TL_GODOT=${esc(sb.root)}/given\\)`));
});

test("GUARD case 8: only lib/driver.sh defines the lock and pack lookup or names the hard-coded Godot", () => {
  const bad = [];
  for (const f of fs.readdirSync(TOOLS).filter((f) => f.endsWith(".sh"))) {
    const t = fs.readFileSync(path.join(TOOLS, f), "utf8");
    if (/^\s*(win_lock|win_unlock|lock_alive|resolve_pack)\s*\(\)/m.test(t)) bad.push(`${f} defines its own lock or pack lookup`);
    if (/gtai-spike/.test(t)) bad.push(`${f} names the gtai-spike Godot`);
  }
  assert.deepEqual(bad, []);
  assert.ok(fs.existsSync(LIB), "engine/tools/lib/driver.sh is missing");
});

test("REVISION: tl_godot prints the path devx/lib/ctx.mjs resolveGodot() returns, under the same environment", () => {
  const sb = sandbox();
  fs.mkdirSync(`${sb.root}/bin`); fs.writeFileSync(`${sb.root}/bin/godot`, FAKE, { mode: 0o755 });
  const fallback = fs.readFileSync(path.join(REPO, "devx", "lib", "ctx.mjs"), "utf8").match(/GODOT_FALLBACKS = \["([^"]+)"\]/)[1];
  const pathed = [path.join(sb.root, "bin"), ...noGodotPath()].join(path.delimiter);
  const ctxUrl = pathToFileURL(path.join(REPO, "devx", "lib", "ctx.mjs")).href;
  // ctx reads <repo>/.tl/local.json and its own fallback list: the shell side is given the same two
  const same = { TL_LOCAL_JSON: fwd(path.join(REPO, ".tl", "local.json")), TL_GODOT_FALLBACK: fallback, PATH: pathed };
  for (const extra of [same, { ...same, TL_GODOT: sb.fake }]) {
    const env = envOf(sb, extra);
    const js = spawnSync(process.execPath, ["--input-type=module", "-e", `import { resolveGodot } from ${JSON.stringify(ctxUrl)}; process.stdout.write(resolveGodot() ?? "")`],
      { env, encoding: "utf8" });
    assert.equal(js.status, 0, js.stderr);
    const shOut = tlGodot(env);
    assert.equal(shOut.out, js.stdout, `TL_GODOT ${extra.TL_GODOT ? "set" : "unset"}: tl_godot ${JSON.stringify(shOut.out)} vs resolveGodot ${JSON.stringify(js.stdout)} ${shOut.err}`);
  }
});
