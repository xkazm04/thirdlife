// WP-06-07: the committed hash ledger. Hermetic: temp repos, fake verb runs, no Godot.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { formatLedger, judgePack, packLine, parseLedger, readObserved, rowsOf, twoRecordings } from "../lib/gate/hashes.mjs";
import { run } from "../lib/gate/steps/packs.mjs";
import { execute as packCmd } from "../lib/commands/pack.mjs";
import { execute as hashesCmd, parseArgs } from "../lib/commands/hashes.mjs";
import { mkTmp } from "./tmp.mjs";

const M = "Test CPU/8t/win32";
const hex = (seed) => seed.repeat(64).slice(0, 64);
// one verify line per verb; the hash depends on the verb and test so rows are told apart
function verify(verb, args, salt = "") {
  const t = (args.find((a) => a.startsWith("--test=")) ?? "").replace(/\W/g, "");
  const h = hex((salt + verb + t).split("").map((c) => (c.charCodeAt(0) % 16).toString(16)).join("") + "0");
  const metrics = verb === "lint" ? {} : { state_hash: h, ...(verb === "invariants" ? { bot_state_hash: hex("bead"), bot_frames: 900 } : {}) };
  return { code: 0, stdout: "Godot\n" + JSON.stringify({ schema: "tl.verify/1", ok: true, outcome: "passed", kernelApi: "1.32", ...(verb === "lint" ? {} : { frames: 600 }), metrics, checks: [] }), stderr: "" };
}
function repo(packs = { hockey: ["tests/bot_a.gd", "tests/bot_b.gd"] }) {
  const r = mkTmp("tl_hashes_");
  for (const [name, tests] of Object.entries(packs)) {
    fs.mkdirSync(path.join(r, "engine", "packs", name), { recursive: true });
    fs.writeFileSync(path.join(r, "engine", "packs", name, "pack.json"), JSON.stringify({ tests }));
  }
  return r;
}
const bashOf = (salt = {}) => (script, args) => verify(args[0], args.slice(2), salt[args[0]] ?? "");
const ctxOf = (r, bash, extra = {}) => ({ REPO: r, ENGINE: path.join(r, "engine"), resolveGodot: () => "godot", bash, machine: async () => ({ quiet: true, util: 0.1, probe: 1 }), machineId: M, ...extra });
async function step(r, bash, extra) {
  const old = process.env.TL_GATE_PACKS_DIR; process.env.TL_GATE_PACKS_DIR = path.join(r, "engine", "packs");
  try { return await run(ctxOf(r, bash, extra)); } finally { if (old === undefined) delete process.env.TL_GATE_PACKS_DIR; else process.env.TL_GATE_PACKS_DIR = old; }
}
async function quietly(fn) {
  const out = [], orig = console.log, origErr = console.error;
  console.log = (s) => out.push(String(s)); console.error = (s) => out.push(String(s));
  try { const exit = await fn(); return { exit, out, json: JSON.parse(out.at(-1)) }; } finally { console.log = orig; console.error = origErr; }
}
const writeLedger = (r, pack, l) => { fs.mkdirSync(path.join(r, "devx", "hashes"), { recursive: true }); fs.writeFileSync(path.join(r, "devx", "hashes", `${pack}.json`), formatLedger(l)); };
/** The rows a clean run of `pack` gives, as the observation file holds them after one run of the step. */
async function recorded(r) { await step(r, bashOf()); return readObserved(r).packs; }

test("rowsOf: smoke, a bot and invariants give <16 hex>@<frames>; invariants also gives invariants.bot; lint gives none", () => {
  const v = (verb) => JSON.parse(verify(verb, []).stdout.split("\n")[1]);
  assert.deepEqual(Object.keys(rowsOf("invariants", v("invariants"))), ["invariants", "invariants.bot"]);
  assert.equal(rowsOf("invariants", v("invariants"))["invariants.bot"], "beadbeadbeadbead@900");
  assert.match(rowsOf("smoke", v("smoke")).smoke, /^[0-9a-f]{16}@600$/);
  assert.deepEqual(rowsOf("lint", v("lint")), {});
});

test("a ledger: unknown keys and malformed rows are errors; the file has sorted rows, one per line, and reads back", () => {
  const l = { machine: M, kernelApi: "1.32", why: "first ledger", rows: { "smoke": "0123456789abcdef@600", "bot:bot_a": "fedcba9876543210@900" } };
  const text = formatLedger(l);
  assert.ok(text.indexOf('"bot:bot_a"') < text.indexOf('"smoke"'), "rows sorted");
  assert.equal(text.split("\n").filter((x) => x.includes("@")).length, 2, "one row per line");
  assert.deepEqual(parseLedger(text).rows, l.rows);
  assert.throws(() => parseLedger(JSON.stringify({ ...JSON.parse(text), extra: 1 })), /unknown key\(s\) extra/);
  assert.throws(() => parseLedger(JSON.stringify({ ...JSON.parse(text), rows: { smoke: "abc@1" } })), /row smoke/);
  assert.throws(() => parseLedger(JSON.stringify({ ...JSON.parse(text), schema: "tl.hashes/0" })), /schema/);
});

test("judgePack: same, moved, new; gone only in a complete run; unstable rows are not compared; another machine is not compared", () => {
  const ledger = { machine: M, rows: { smoke: "1111111111111111@600", "bot:a": "2222222222222222@600", "bot:old": "3333333333333333@600" }, unstable: { "bot:wobbly": ["4444444444444444@600", "5555555555555555@600"] } };
  const obs = { machine: M, complete: true, rows: { smoke: "1111111111111111@600", "bot:a": "9999999999999999@600", "bot:new": "6666666666666666@600", "bot:wobbly": "7777777777777777@600" } };
  const j = judgePack("g", obs, ledger);
  assert.equal(j.status, "moved");
  assert.deepEqual(j.moved, [{ key: "bot:a", was: "2222222222222222@600", now: "9999999999999999@600" }]);
  assert.deepEqual(j.new, ["bot:new"]); assert.deepEqual(j.gone, ["bot:old"]); assert.deepEqual(j.skipped, ["bot:wobbly"]);
  assert.equal(judgePack("g", { ...obs, complete: false }, ledger).gone.length, 0, "a partial run is not a removal");
  assert.equal(judgePack("g", { ...obs, machine: "Other/4t/linux" }, ledger).status, "other-machine");
  assert.match(packLine(judgePack("g", { ...obs, machine: "Other/4t/linux" }, ledger), obs).text, /hashes not compared: the ledger is for Test CPU/);
  assert.equal(judgePack("g", obs, null).status, "no-ledger");
  const line = packLine(j, obs);
  assert.equal(line.status, "FAIL");
  assert.match(line.text, /^\[1\/3\] hashes moved: bot:a 22222222..@600 -> 99999999..@600; if intended: node devx\/bin\/tl.mjs hashes accept --pack g --why/);
});

test("two recordings: rows equal in both are the ledger; a row that differs is unstable with both values", () => {
  const r = twoRecordings({ smoke: "1111111111111111@600", "bot:a": "2222222222222222@600", "bot:x": "8888888888888888@600" },
    { smoke: "1111111111111111@600", "bot:a": "3333333333333333@600" });
  assert.deepEqual(r.rows, { smoke: "1111111111111111@600" });
  assert.deepEqual(r.unstable, { "bot:a": ["2222222222222222@600", "3333333333333333@600"] });
  assert.deepEqual(r.missing, ["bot:x"]);
});

test("the step: a unit whose hash differs from the ledger fails the step, names the row and the accept command", async () => {
  const r = repo();
  // the ledger is written from the fake runs' own lines (not from an observation), so this test is red on a step that compares nothing
  const v = (verb, args = []) => JSON.parse(verify(verb, args).stdout.split("\n")[1]);
  const rows = { ...rowsOf("smoke", v("smoke")), ...rowsOf("bot:bot_a", v("bot", ["--test=tests/bot_a.gd"])), ...rowsOf("invariants", v("invariants")) };
  writeLedger(r, "hockey", { machine: M, rows: { ...rows, "bot:bot_b": "0000000000000000@600" } });
  const res = await step(r, bashOf());
  assert.equal(res.ok, false); assert.equal(res.found, 5); assert.equal(res.completed, 5, "every run done: the move is the failure");
  assert.match(res.detail, /^hashes moved: hockey bot:bot_b 00000000..@600 -> [0-9a-f]{8}..@600; if intended: node devx\/bin\/tl.mjs hashes accept --pack hockey --why/);
});

test("the step: the true ledger is green and says how many rows it compared; a missing ledger is a note, not a pass of the rows", async () => {
  const r = repo({ hockey: ["tests/bot_a.gd"], parkour: [] });
  const obs = await recorded(r);
  assert.match((await step(r, bashOf())).detail, /hashes: 0 of 0 rows as recorded \(0 ledgers\), no ledger: hockey, parkour/);
  writeLedger(r, "hockey", { machine: M, rows: obs.hockey.rows });
  writeLedger(r, "parkour", { machine: M, rows: obs.parkour.rows });
  const res = await step(r, bashOf());
  assert.equal(res.ok, true);
  assert.match(res.detail, /hashes: 7 of 7 rows as recorded \(2 ledgers\)/);
});

test("the step: a ledger of another machine is not compared (no FAIL), and the detail says so", async () => {
  const r = repo();
  const obs = await recorded(r);
  writeLedger(r, "hockey", { machine: "Other/4t/linux", rows: { ...obs.hockey.rows, smoke: "0000000000000000@600" } });
  const res = await step(r, bashOf());
  assert.equal(res.ok, true);
  assert.match(res.detail, /not compared \(ledger of another machine\): hockey/);
});

test("tl pack check: a moved row is a FAIL line hashes:<pack> and exit 1; the recorded rows are PASS [n/n] as recorded", async () => {
  const r = repo({ parkour: ["tests/bot_a.gd"] });
  const first = await quietly(() => packCmd(["check", "parkour"], { ctx: ctxOf(r, bashOf()), machineId: M }));
  assert.equal(first.exit, 0); assert.ok(first.out.some((l) => /^NOTE  hashes:parkour .*no ledger/.test(l)));
  writeLedger(r, "parkour", { machine: M, rows: readObserved(r).packs.parkour.rows });
  const same = await quietly(() => packCmd(["check", "parkour"], { ctx: ctxOf(r, bashOf()), machineId: M }));
  assert.equal(same.exit, 0); assert.ok(same.out.some((l) => /^PASS  hashes:parkour +\[4\/4\] as recorded$/.test(l)), same.out.join("\n"));
  const moved = await quietly(() => packCmd(["check", "parkour"], { ctx: ctxOf(r, bashOf({ smoke: "x" })), machineId: M }));
  assert.equal(moved.exit, 1); assert.equal(moved.json.ok, false);
  assert.ok(moved.out.some((l) => /^FAIL  hashes:parkour +\[3\/4\] hashes moved: smoke /.test(l)));
});

test("tl hashes: accept needs a pack and a reason; refuses a partial run; writes the rows; diff then passes, and fails on a move", async () => {
  assert.throws(() => parseArgs(["accept", "--why", "because it moved"]), /needs --pack/);
  assert.throws(() => parseArgs(["accept", "--pack", "parkour"]), /needs --why/);
  const r = repo({ parkour: ["tests/bot_a.gd", "tests/bot_b.gd"] });
  const ctx = ctxOf(r, bashOf());
  await quietly(() => packCmd(["check", "parkour", "--test", "tests/bot_a.gd"], { ctx, machineId: M }));
  const partial = await quietly(() => hashesCmd(["accept", "--pack", "parkour", "--why", "first ledger"], { ctx, machineId: M }));
  assert.equal(partial.exit, 1); assert.match(partial.json.refused[0], /partial or failed/);
  assert.ok(!fs.existsSync(path.join(r, "devx", "hashes", "parkour.json")));
  await quietly(() => packCmd(["check", "parkour"], { ctx, machineId: M }));
  const acc = await quietly(() => hashesCmd(["accept", "--pack", "parkour", "--why", "first ledger"], { ctx, machineId: M }));
  assert.equal(acc.exit, 0); assert.equal(acc.json.written[0].rows, 5, "smoke, 2 bots, invariants, invariants.bot");
  const l = parseLedger(fs.readFileSync(path.join(r, "devx", "hashes", "parkour.json"), "utf8"));
  assert.equal(l.why, "first ledger"); assert.equal(l.machine, M); assert.equal(l.kernelApi, "1.32");
  const clean = await quietly(() => hashesCmd(["diff", "--pack", "parkour"], { ctx, machineId: M }));
  assert.equal(clean.exit, 0); assert.ok(clean.out.some((x) => /^PASS  hashes:parkour +\[5\/5\] as recorded$/.test(x)));
  await quietly(() => packCmd(["check", "parkour"], { ctx: ctxOf(r, bashOf({ bot: "y" })), machineId: M }));
  const dirty = await quietly(() => hashesCmd(["diff", "--pack", "parkour"], { ctx, machineId: M }));
  assert.equal(dirty.exit, 1); assert.equal(dirty.json.steps[0].moved.length, 2);
  const none = await quietly(() => hashesCmd(["diff", "--pack", "hockey"], { ctx, machineId: M }));
  assert.equal(none.exit, 2, "a named pack with no observed run could not be compared");
});
