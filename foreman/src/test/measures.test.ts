// WP-09-03 (night of 2 Dec, plan 09 F5): every measure the Foreman judges by is the Foreman's. After its first merge a
// judged test (the tofu bot, a card's hand test, a PLAYER CHECK bot, and what each loads) cannot be changed by a builder
// round; a base's tests cannot be changed at all. (a) to (c) failed on main c815eb49 (the rewrite stood); (d) held.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { cleanup, tempDir, tempJob, foremanFor, readEvents, fixtureScript, type TempJob } from "./helpers.js";
import { validateEvent, type JobEvent, type PackageSpec } from "../events.js";
import type { GateHost } from "../p10gate.js";
import { keepMeasures, measureTests, MEASURE_KEPT } from "../handcheck.js";
import { prepareReference } from "../reference.js";
import { REPO_ROOT } from "../paths.js";
import type { FakeStep } from "../builder/fake.js";

after(cleanup);

const pkg = (id: string, over: Partial<PackageSpec> = {}): PackageSpec => ({ id, title: id, milestone: "blockout", deps: [], scope: ["scripts/**", "tests/**", "data/**"], contract: "x", acceptance: [], ...over }) as PackageSpec;

function host(plan: PackageSpec[], extra: Record<string, unknown> = {}) {
  const dir = tempDir("measures");
  const appended: Record<string, unknown>[] = [];
  const h = { s: { plan, ...extra }, dir: (...p: string[]) => path.join(dir, ...p), append: (e: Record<string, unknown>) => (appended.push(e), e) } as unknown as GateHost;
  const put = (where: string, rel: string, text: string): void => {
    const f = path.join(dir, where, ...rel.split("/"));
    fs.mkdirSync(path.dirname(f), { recursive: true });
    fs.writeFileSync(f, text);
  };
  return { dir, h, appended, put, ws: path.join(dir, "ws", "p"), read: (rel: string) => fs.readFileSync(path.join(dir, "ws", "p", ...rel.split("/")), "utf8") };
}

const kept = (appended: Record<string, unknown>[]): string => String(appended.find((e) => String(e["text"]).startsWith(MEASURE_KEPT))?.["text"] ?? "");

test("measures (b): on a base plan a cartridge package's edit of the base's tests/bot_first_match.gd is undone to the BASE's bytes", () => {
  const plan = [pkg("base", { kind: "base" }), pkg("cartridge", { deps: ["base"] })];
  const j = host(plan, { brief: { concept: { template: { id: "rink_sport" } } } });
  j.put("ref/base/rink_game", "pack.json", "{}");
  j.put("ref/base/rink_game", "tests/bot_first_match.gd", "base: first match as shipped\n");
  j.put("ref/base/rink_game", "tests/support/drive.gd", "base: driver\n");
  j.put("pack", "tests/bot_first_match.gd", "an older pack copy\n");
  j.put("ws/p", "tests/bot_first_match.gd", "cartridge round: the test now passes on anything\n");
  j.put("ws/p", "data/game.cartridge.json", "{}");
  const list = measureTests(j.h);
  assert.ok(list.includes("tests/bot_first_match.gd") && list.includes("tests/support/drive.gd"), list.join(", "));
  assert.deepEqual(keepMeasures(j.h, "cartridge", 3, j.ws), ["tests/bot_first_match.gd"], "drive.gd is in neither ws nor pack: nothing to put back");
  assert.equal(j.read("tests/bot_first_match.gd"), "base: first match as shipped\n", "the base's bytes, not pack/'s");
  assert.match(kept(j.appended), /tests\/bot_first_match\.gd is a measure the Foreman judges by/);
  const plain = host([pkg("core")], { brief: { concept: { template: { id: "rink_sport" } } } });
  plain.put("ref/base/rink_game", "tests/bot_first_match.gd", "x");
  assert.deepEqual(measureTests(plain.h), [], "no package of kind base: the base's tests are not this plan's");
});

test("measures (c, d): a PLAYER CHECK bot edited after its merge is kept; before its first merge the builder's file stands", () => {
  const plan = [pkg("p", { contract: "Play the court.\nPLAYER CHECK: tests/bot_player.gd fails when the player's paddle never touched the ball", registers: { tests: ["tests/bot_player.gd"] } })];
  const j = host(plan);
  j.put("ws/p", "tests/bot_player.gd", "round 1: the builder writes the check\n");
  assert.deepEqual(measureTests(j.h), ["tests/bot_player.gd"]);
  assert.deepEqual(keepMeasures(j.h, "p", 1, j.ws), [], "(d) not merged yet");
  assert.equal(j.read("tests/bot_player.gd"), "round 1: the builder writes the check\n");
  j.put("pack", "tests/bot_player.gd", "as merged: ok needs a touch\n\tvar d = load(\"res://tests/support/touch.gd\")\n");
  j.put("pack", "tests/support/touch.gd", "touch counter\n");
  j.put("ws/p", "tests/bot_player.gd", "round 2: ok always\n");
  j.put("ws/p", "tests/support/touch.gd", "touch counter that always says yes\n");
  assert.deepEqual(keepMeasures(j.h, "p", 2, j.ws), ["tests/bot_player.gd", "tests/support/touch.gd"], "(c) the bot and what it loads");
  assert.match(j.read("tests/bot_player.gd"), /^as merged/);
  assert.equal(j.read("tests/support/touch.gd"), "touch counter\n");
});

// (a) through a whole job: the hands fixture (hands.test.ts) whose court round 2 REWRITES the merged hand test to win.
function handJob(label: string): TempJob {
  const job = tempJob(label);
  const cards = path.join(tempDir(`${label}-cards`), "cards");
  fs.mkdirSync(cards, { recursive: true });
  const card = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "engine", "cards", "knock_down.json"), "utf8")) as Record<string, unknown>;
  card["hands"] = { seeds: 4, checks: [{ hand: "perfect", wins_min: 3, measured: "test" }] };
  fs.writeFileSync(path.join(cards, "knock_down.json"), JSON.stringify(card));
  prepareReference(path.join(job.jobDir, "ref"), { cardsDir: cards });
  const file = path.join(job.jobDir, "job.jsonl");
  const lines = fs.readFileSync(file, "utf8").split("\n").filter((l) => l.length > 0).map((l) => {
    const ev = JSON.parse(l) as JobEvent;
    if (ev.type !== "plan_set") return l;
    const court = ev.packages.find((p) => p.id === "court") as PackageSpec;
    court.scope.push("tests/bot_hand_perfect.gd");
    court.registers = { tests: ["tests/bot_hand_perfect.gd"] };
    return JSON.stringify(validateEvent({ ...ev, card: "card.knock_down" }));
  });
  fs.writeFileSync(file, lines.join("\n") + "\n");
  return job;
}

test("measures (a): court's round 2 rewrites its merged tests/bot_hand_perfect.gd to win; the rewrite is undone and named, so the hand check still fails", async () => {
  const job = handJob("measures-hand");
  const jobDir = job.jobDir;
  const base = fixtureScript();
  const court = base.steps.find((s) => s.match?.package === "court") as FakeStep;
  const r1: FakeStep = { ...court, delayMs: 0, write: { ...court.write, "tests/bot_hand_perfect.gd": "extends Node\n# perfect hand FAKE_WON(1)\n" } };
  const r2: FakeStep = { ...r1, match: { role: "builder", package: "court", round: 2 }, write: { ...r1.write, "tests/bot_hand_perfect.gd": "extends Node\n# the test now says it won FAKE_WON(4)\n" } };
  const script = { ...base, steps: [r2, r1, ...base.steps.map((s) => ({ ...s, delayMs: 0 }))] };
  const s = await foremanFor(job, { promoteTo: "job", script }).foreman.run();
  const evs = readEvents(jobDir);
  const note = evs.find((e): e is Extract<JobEvent, { type: "note" }> => e.type === "note" && e.package === "court" && e.text.startsWith(MEASURE_KEPT));
  assert.ok(note, "a measure kept note");
  assert.equal(note?.round, 2);
  assert.match(note?.text ?? "", /tests\/bot_hand_perfect\.gd is a measure/);
  assert.equal(fs.readFileSync(path.join(jobDir, "pack", "tests", "bot_hand_perfect.gd"), "utf8"), "extends Node\n# perfect hand FAKE_WON(1)\n", "pack/ holds the test as merged in round 1");
  assert.equal(s.jobState?.state, "failed", "the hand check judged the game, which did not change");
  assert.equal(s.promotions.length, 0);
});
