// WP-06-06: tl pack check gates one game through the packs step's own core. Hermetic: a fake ctx, no Godot.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { execute, parseArgs, resolvePack, unitsFor } from "../lib/commands/pack.mjs";
import { mkTmp } from "./tmp.mjs";

const line = (ok, extra = {}) => JSON.stringify({ schema: "tl.verify/1", ok, outcome: ok ? "passed" : "failed", frames: 100, metrics: { state_hash: "cd".repeat(32) }, checks: [], ...extra });
const pass = () => ({ code: 0, stdout: line(true), stderr: "" });
const clockFail = () => ({ code: 1, stdout: line(false, { checks: [{ id: "invariants.many_budget", ok: false, detail: "frame p50 1.33 ms" }], errors: [{ kind: "budget" }] }), stderr: "" });

function repo(packs = { parkour: { tests: ["tests/bot_a.gd", "tests/bot_b.gd"] } }, where = "packs") {
  const r = mkTmp("tl_packcmd_");
  for (const [name, m] of Object.entries(packs)) {
    fs.mkdirSync(path.join(r, "engine", where, name), { recursive: true });
    fs.writeFileSync(path.join(r, "engine", where, name, "pack.json"), JSON.stringify(m));
  }
  return r;
}
function capture(fn) {
  const out = [];
  const orig = console.log, origErr = console.error;
  console.log = (s) => out.push(String(s)); console.error = (s) => out.push(String(s));
  return fn().finally(() => { console.log = orig; console.error = origErr; }).then((exit) => ({ exit, out, json: JSON.parse(out.at(-1)) }));
}
const ctxOf = (r, bash, extra = {}) => ({ REPO: r, ENGINE: path.join(r, "engine"), resolveGodot: () => "godot", bash, ...extra });

test("parseArgs: check <name>, --verbs, --test; unknown verb or option is a usage error", () => {
  assert.deepEqual(parseArgs(["check", "parkour", "--verbs", "bot,lint", "--test=tests/bot_a.gd"]), { sub: "check", target: "parkour", verbs: ["bot", "lint"], test: "tests/bot_a.gd" });
  assert.throws(() => parseArgs(["run", "parkour"]), /unknown verb 'run'/);
  assert.throws(() => parseArgs(["check", "parkour", "--x"]), /unknown option/);
  assert.throws(() => parseArgs(["check", "parkour", "--verbs", "fly"]), /unknown verb/);
  assert.throws(() => parseArgs(["check"]), /name a pack/);
});

test("a bare name resolves to engine/packs/<name>, then engine/seeds/<name>; a path is taken as it is", () => {
  const r = repo({ hockey: { tests: [] } });
  fs.mkdirSync(path.join(r, "engine", "seeds", "paddle"), { recursive: true });
  fs.writeFileSync(path.join(r, "engine", "seeds", "paddle", "pack.json"), "{}");
  const ctx = ctxOf(r);
  assert.equal(resolvePack("hockey", ctx), path.join(r, "engine", "packs", "hockey"));
  assert.equal(resolvePack("paddle", ctx), path.join(r, "engine", "seeds", "paddle"));
  assert.equal(resolvePack("engine/packs/hockey", ctx), path.join(r, "engine", "packs", "hockey"));
  assert.equal(resolvePack("nope", ctx), null);
});

test("every unit passes: one PASS line per unit (lint, smoke, each bot, invariants), the JSON line last with ok true", async () => {
  const r = repo();
  const { exit, out, json } = await capture(() => execute(["check", "parkour"], { ctx: ctxOf(r, pass) }));
  assert.equal(exit, 0);
  assert.equal(out.filter((l) => l.startsWith("PASS")).length, 5);
  assert.equal(json.schema, "tl.devx/1"); assert.equal(json.ok, true); assert.equal(json.found, 5); assert.equal(json.completed, 5);
  assert.ok(fs.existsSync(path.join(r, ".tl", "pack-check", "parkour", "parkour.bot_bot_a.log")));
  assert.ok(!fs.existsSync(path.join(r, ".tl", "gate-history.jsonl")), "no gate history row");
});

test("--verbs and --test narrow the units", async () => {
  const r = repo();
  const p = path.join(r, "engine", "packs", "parkour");
  assert.deepEqual(unitsFor(p, { verbs: ["bot"], test: "tests/bot_b.gd" }).map((u) => u.verb), ["bot:bot_b"]);
  const seen = [];
  const { exit } = await capture(() => execute(["check", "parkour", "--verbs", "lint,smoke"], { ctx: ctxOf(r, (s, a) => { seen.push(a[0]); return pass(); }) }));
  assert.equal(exit, 0); assert.deepEqual(seen, ["lint", "smoke"]);
});

test("a failing unit is FAIL (exit 1); a clock check over twice on a busy machine is NOT RUN (exit 2)", async () => {
  const r = repo();
  const f = await capture(() => execute(["check", "parkour"], { ctx: ctxOf(r, (s, a) => (a[0] === "smoke" ? { code: 1, stdout: line(false, { checks: [{ id: "smoke.no_script_errors", ok: false, detail: "1 error" }] }), stderr: "" } : pass())) }));
  assert.equal(f.exit, 1); assert.ok(f.out.some((l) => /^FAIL  parkour smoke .*smoke.no_script_errors/.test(l)));
  const n = await capture(() => execute(["check", "parkour"], { ctx: ctxOf(r, (s, a) => (a[0] === "invariants" ? clockFail() : pass())), machine: async () => ({ quiet: false, util: 0.9, probe: 0.6 }) }));
  assert.equal(n.exit, 2); assert.ok(n.out.some((l) => /^NOT RUN  parkour invariants .*machine is busy/.test(l)));
});

test("no such pack, or no Godot, is could-not-run (exit 2), never a pass", async () => {
  const r = repo();
  assert.equal((await capture(() => execute(["check", "nope"], { ctx: ctxOf(r, pass) }))).exit, 2);
  assert.equal((await capture(() => execute(["check", "parkour"], { ctx: { ...ctxOf(r, pass), resolveGodot: () => null } }))).exit, 2);
  assert.equal((await capture(() => execute(["check", "parkour", "--verbs", "bot", "--test", "tests/none.gd"], { ctx: ctxOf(r, pass) }))).exit, 2);
});
