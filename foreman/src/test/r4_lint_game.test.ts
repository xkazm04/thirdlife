// R4 (lane rules, 7 Dec 2026): the fake runner's lint.game, as the real lint's (engine/kernel/runner/lint.gd; contracts/PACK.md
// amendment of 2026-12-07): a game (id game.*) calls TLHud.set_controls and ctx.offer_levels outside tests/; the grandfather
// list is read from the real lint's lint_tables.gd (no copy); FAKE_SAYS stands for both calls.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { grandfather, hudControlsCall, lintGame, LINT_TABLES } from "../testing/fake-lint-game.js";
import { fakeRunner } from "../testing/fake-runner-core.js";
import { tempDir } from "./helpers.js";

const KEYS = 'extends Node\nfunc _pack_setup(ctx):\n\tvar hud = TLHud.create()\n\thud.set_controls([[&"left", "left"]])\n';
const LEVELS = '\tctx.offer_levels([["normal", &"level_normal"]], 0)\n';

test("R4: the grandfather list is the real lint's, read from lint_tables.gd", () => {
  const ids = grandfather();
  const src = fs.readFileSync(LINT_TABLES, "utf8");
  assert.ok(ids.size >= 80, `${ids.size} ids`);
  for (const id of ["game.duel", "game.robot_soccer", "game.parkour"]) assert.ok(ids.has(id), id);
  for (const id of ["game.half_court", "game.hokej", "game.shield_wall"]) assert.ok(!ids.has(id), `${id} makes both calls and is held to the rule`);
  const block = src.slice(src.indexOf("const GAME_GRANDFATHER"), src.indexOf("]", src.indexOf("const GAME_GRANDFATHER")));
  assert.equal(block.split('"game.').length - 1, ids.size, "every id of the real list, none twice");
  const empty = path.join(tempDir("r4-tables"), "t.gd");
  fs.writeFileSync(empty, "const X = 1\n");
  assert.throws(() => grandfather(empty), /no GAME_GRANDFATHER list/);
});

test("R4: set_controls counts with one argument (or a dictionary second), never TLVehicle's steer and throttle", () => {
  assert.equal(hudControlsCall('hud.set_controls([[&"a", "a, b"]])'), true);
  assert.equal(hudControlsCall("hud.set_controls(rows, {})"), true);
  assert.equal(hudControlsCall("car.set_controls(0.0, 1.0)"), false);
  assert.equal(hudControlsCall("car.set_controls(steer, gas, 0.0, false)"), false);
  assert.equal(hudControlsCall("my_set_controls([])"), false);
});

test("R4: lintGame fails a new game per missing call, passes both or FAKE_SAYS, reports a grandfathered one, skips other ids", () => {
  const none = lintGame("game.r4_new", new Map([["scripts/main.gd", "extends Node\n"], ["tests/bot.gd", KEYS + LEVELS]]));
  assert.equal(none?.check.ok, false);
  assert.equal(none?.errors.length, 2, "calls inside tests/ do not count");
  assert.match(none?.check.detail ?? "", /^2 problem\(s\); first: scripts\/ a game \(id game\.\*\) must call TLHud\.set_controls\(rows\) by frame 1/);
  const keysOnly = lintGame("game.r4_new", new Map([["scripts/main.gd", KEYS]]));
  assert.deepEqual(keysOnly?.errors.map((e) => e.message.match(/must call (\S+)/)?.[1]), ["ctx.offer_levels(rows,"]);
  assert.equal(lintGame("game.r4_new", new Map([["scripts/main.gd", KEYS + LEVELS]]))?.check.detail, "a game: calls TLHud.set_controls and ctx.offer_levels");
  assert.equal(lintGame("game.r4_new", new Map([["scripts/main.gd", "# FAKE_SAYS\n"]]))?.check.ok, true);
  const old = lintGame("game.duel", new Map([["scripts/main.gd", "extends Node\n"]]));
  assert.equal(old?.check.ok, true);
  assert.match(old?.check.detail ?? "", /^grandfathered \(a game before 2026-12-07\), reported, not failed/);
  assert.equal(lintGame("example.pack_min", new Map()), undefined);
});

test("R4: the fake runner's lint carries lint.game after lint.size and fails a new game without the calls", () => {
  const pack = path.join(tempDir("r4-pack"), "pack");
  const put = (rel: string, text: string): void => { fs.mkdirSync(path.dirname(path.join(pack, rel)), { recursive: true }); fs.writeFileSync(path.join(pack, rel), text); };
  put("pack.json", JSON.stringify({ id: "game.r4_new", version: "0.1.0", kernelApi: "1.0", title: "T", capabilities: ["ui", "input"], entry: "scripts/main.gd", assets: [], tests: ["tests/bot.gd"], cameras: ["hero"] }));
  put("scripts/main.gd", "extends Node\n");
  put("tests/bot.gd", "extends Node\n");
  const run = (): { exit: number; report: { checks: { id: string; ok: boolean }[] } } => {
    const out = fakeRunner(["--headless", "--", "lint", `--pack=${pack}`, `--report=${path.join(pack, "..", "lint.json")}`], {});
    return { exit: out.exitCode, report: JSON.parse(out.stdout.trim().split("\n").pop() ?? "{}") };
  };
  const bad = run();
  assert.equal(bad.exit, 1);
  assert.deepEqual(bad.report.checks.map((c) => c.id).slice(-2), ["lint.size", "lint.game"]);
  assert.equal(bad.report.checks.find((c) => c.id === "lint.game")?.ok, false);
  put("scripts/main.gd", KEYS + LEVELS);
  const good = run();
  assert.equal(good.exit, 0, JSON.stringify(good.report));
});
