// cores-B of 1 Dec 2026 (scan-sweep challenge-2026-12-01): the measured check compares. A person's cartridge change was
// told as two figure dumps ("measured before: (k v, ...); after: (k v, ...)"), and `check_cartridge.mjs --against` was
// silently ignored like any unknown option. Now `check_cartridge.mjs <after> --against <before>` pairs the two
// cartridges' matches seed by seed (lab/paired.mjs), says what moved and whether it could be noise (the toys' sign test),
// and the Foreman passes it on every cartridge diff and words the note from it (rinkjudge.ts pairedWords).
// Each case below failed on c634e2f7 and passes now.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { cleanup, tempDir } from "./helpers.js";
import { REPO_ROOT } from "../paths.js";
import { runRinkCheck, type CoreCheckRun } from "../coreroute.js";
import { pairedWords, toyClear, type PairedFacts } from "../rinkjudge.js";
import { cartridgeChange } from "../coregate.js";
import { FakeBuilder } from "../builder/fake.js";
import type { GateHost } from "../p10gate.js";

after(cleanup);

const CHECK = path.join(REPO_ROOT, "engine", "cores", "rink", "lab", "check_cartridge.mjs");
const H1_FIX = path.join(REPO_ROOT, "foreman", "fixtures", "h1");
const FAKE_LAB = path.join(H1_FIX, "fake-rinklab.mjs");
const G1_CART = path.join(H1_FIX, "harbour.g1.cartridge.json");
const LEVELS = ["rookie", "pro", "all_star"] as const;
const posix = (p: string): string => p.replace(/\\/g, "/");

interface Checked { code: number; out: string; line: Record<string, unknown>; starts: number }

/** check_cartridge.mjs on the stand-in lab, with its own cache dir; `starts`: how many lab processes it started. */
function check(args: string[], cache: string): Checked {
  const log = path.join(tempDir("c1-log"), "lab.jsonl");
  const r = spawnSync(process.execPath, [CHECK, ...args], { encoding: "utf8", env: { ...process.env, TL_RINKLAB_EXE: FAKE_LAB, TL_FAKE_LAB_LOG: log, TL_RINK_CHECK_CACHE: cache } });
  const out = r.stdout ?? "";
  const last = out.trim().split(/\r?\n/).at(-1) ?? "";
  let line: Record<string, unknown> = {};
  try {
    line = JSON.parse(last) as Record<string, unknown>;
  } catch {
    line = { unparsed: last };
  }
  const starts = fs.existsSync(log) ? fs.readFileSync(log, "utf8").split("\n").filter((l) => l.includes('"what":"start"')).length : 0;
  return { code: r.status ?? -1, out, line, starts };
}

/** Two cartridges: X (G1's harbour) and Y (X with wider goals), each in its own file. */
function pairOfCartridges(): { dir: string; x: string; y: string; yText: string; xText: string } {
  const dir = tempDir("c1-carts");
  const xText = fs.readFileSync(G1_CART, "utf8");
  const cart = JSON.parse(xText) as { game: { rink: Record<string, number> } };
  cart.game.rink["goal_width_m"] = (cart.game.rink["goal_width_m"] ?? 4) + 0.6;
  const yText = JSON.stringify(cart, null, 1) + "\n";
  const x = path.join(dir, "harbour.cartridge.json");
  const y = path.join(dir, "harbour_wide.cartridge.json");
  fs.writeFileSync(x, xText);
  fs.writeFileSync(y, yText);
  return { dir, x, y, xText, yText };
}

interface Play { seed: number; result: string; goals: [number, number]; frames: number }

/** The stand-in lab's thirdjam.playtest/1 lines for one cartridge at one level, as the check asks for the playtester's cell. */
function playtester(text: string, lv: string): Play[] {
  const content = tempDir("c1-content");
  fs.mkdirSync(path.join(content, "Cartridges"), { recursive: true });
  fs.writeFileSync(path.join(content, "Cartridges", "tlcheck.cartridge.json"), text);
  const r = spawnSync(process.execPath, [FAKE_LAB, "match", posix(content), "-cartridge=tlcheck", "-seeds=1-10", `-difficulty=${lv}`, "-player=regular", "-playersprint"], { encoding: "utf8", env: { ...process.env, TL_FAKE_LAB_LOG: "" } });
  return (r.stdout ?? "").split(/\r?\n/).filter((l) => l.startsWith("{")).map((l) => JSON.parse(l) as Play & { tool: string }).filter((l) => l.tool === "thirdjam.playtest/1");
}

const r1 = (x: number): number => Math.round(x * 10) / 10;
const mean = (a: number[]): number => a.reduce((s, x) => s + x, 0) / a.length;

// ---------------------------------------------------------------- 1. a change that plays no match differently

test("C1 1: `check X --against X` carries an `against` block (30 matches, 0 changed) and says the change plays no match differently", () => {
  const { x } = pairOfCartridges();
  const cache = path.join(tempDir("c1-cache1"), "cache");
  const r = check([x, "--against", x, "--json-only"], cache);
  assert.equal(r.code, 0, r.out);
  const a = r.line["against"] as Record<string, unknown> | undefined;
  assert.ok(a !== undefined, `no against block: ${r.out.slice(-400)}`);
  assert.equal(a["file"], path.basename(x));
  assert.equal(a["matches"], 30);
  assert.equal(a["changed"], 0);
  for (const lv of LEVELS) {
    const l: Record<string, unknown> | undefined = (a["levels"] as Record<string, Record<string, unknown>>)[lv];
    assert.equal(l?.["changed"], 0, lv);
    assert.equal(l?.["clear"], "nothing", lv);
  }
  const words = check([x, "--against", x], cache);
  assert.equal(words.code, 0);
  assert.match(words.out, /the change plays no match differently \(0 of 30, thirdjam's regular playtester, seeds 1-10 a level\)/);
});

// ---------------------------------------------------------------- 2. a change, paired by seed

test("C1 2: `check Y --against X` (wider goals) gives per level wins [before, after], only_before, only_after, changed and the sign test's word, as the two cells' matches paired by seed give them", () => {
  const { x, y, xText, yText } = pairOfCartridges();
  const r = check([y, "--against", x, "--json-only"], path.join(tempDir("c1-cache2"), "cache"));
  assert.equal(r.code, 0, r.out);
  const a = r.line["against"] as { file: string; matches: number; changed: number; levels: Record<string, Record<string, unknown>> } | undefined;
  assert.ok(a !== undefined, `no against block: ${r.out.slice(-400)}`);
  let changedAll = 0;
  for (const lv of LEVELS) {
    const before = new Map(playtester(xText, lv).map((p) => [p.seed, p]));
    const afterLines = playtester(yText, lv);
    assert.equal(afterLines.length, 10);
    let changed = 0, onlyBefore = 0, onlyAfter = 0, wb = 0, wa = 0;
    for (const p of afterLines) {
      const b = before.get(p.seed) as Play;
      if (b.result !== p.result || b.goals[0] !== p.goals[0] || b.goals[1] !== p.goals[1] || b.frames !== p.frames) changed += 1;
      if (b.result === "win") wb += 1;
      if (p.result === "win") wa += 1;
      if (b.result === "win" && p.result !== "win") onlyBefore += 1;
      if (b.result !== "win" && p.result === "win") onlyAfter += 1;
    }
    changedAll += changed;
    const points = Math.round((100 * (wa - wb)) / 10);
    const l = a.levels[lv] as Record<string, unknown>;
    assert.deepEqual(l["wins"], [wb, wa], lv);
    assert.equal(l["only_before"], onlyBefore, lv);
    assert.equal(l["only_after"], onlyAfter, lv);
    assert.equal(l["changed"], changed, lv);
    assert.equal(l["clear"], toyClear(10, changed, onlyAfter, onlyBefore, points), lv);
    assert.deepEqual(l["goals_a_match"], [r1(mean([...before.values()].map((p) => p.goals[0] + p.goals[1]))), r1(mean(afterLines.map((p) => p.goals[0] + p.goals[1])))], lv);
    assert.deepEqual(l["minutes"], [r1(mean([...before.values()].map((p) => p.frames / 3600))), r1(mean(afterLines.map((p) => p.frames / 3600)))], lv);
  }
  assert.ok(changedAll > 0, "the wider goals play some match differently on the stand-in lab");
  assert.equal(a.changed, changedAll);
  assert.equal(a.matches, 30);
});

// ---------------------------------------------------------------- 3. both sides cached

test("C1 3: after `check X` and `check Y`, `check Y --against X` starts no lab process and says cached", () => {
  const { x, y } = pairOfCartridges();
  const cache = path.join(tempDir("c1-cache3"), "cache");
  assert.equal(check([x, "--json-only"], cache).code, 0);
  assert.equal(check([y, "--json-only"], cache).code, 0);
  const r = check([y, "--against", x, "--json-only"], cache);
  assert.equal(r.code, 0, r.out);
  assert.equal(r.starts, 0, "no lab process started");
  assert.equal(r.line["cached"], true);
  assert.ok(r.line["against"] !== undefined);
});

// ---------------------------------------------------------------- 4. a misspelt option, a missing file

test("C1 4: an unknown option is NOT RUN (exit 2), never a silently different check; --against a missing file names it", () => {
  const { x } = pairOfCartridges();
  const cache = path.join(tempDir("c1-cache4"), "cache");
  const typo = check([x, "--againts", x], cache);
  assert.equal(typo.code, 2, typo.out);
  assert.match(typo.out, /^NOT RUN {2}rink check-cartridge: unknown option --againts$/m);
  assert.equal(typo.line["ran"], false);
  const missing = check([x, "--against", "missing.json", "--json-only"], cache);
  assert.equal(missing.code, 2, missing.out);
  assert.equal(missing.line["ran"], false);
  assert.match(String(missing.line["why"]), /missing\.json/);
});

// ---------------------------------------------------------------- 5. a refused cartridge to compare against

test("C1 5: --against a cartridge thirdjam's validator refuses is NOT RUN (exit 2), named as the refused one; the cartridge under check is not reported PASS", () => {
  const { dir, x } = pairOfCartridges();
  const bad = path.join(dir, "refused.cartridge.json");
  const cart = JSON.parse(fs.readFileSync(G1_CART, "utf8")) as { game: { rink: Record<string, number> } };
  cart.game.rink["goal_width_m"] = 99;
  fs.writeFileSync(bad, JSON.stringify(cart, null, 1));
  const r = check([x, "--against", bad], path.join(tempDir("c1-cache5"), "cache"));
  assert.equal(r.code, 2, r.out);
  assert.equal(r.line["ran"], false);
  assert.match(String(r.line["why"]), /refused\.cartridge\.json.*refused by thirdjam's validator/);
  assert.equal(r.line["refused"], undefined, "the cartridge under check is not the refused one");
  assert.doesNotMatch(r.out, /PASS {2}rink check-cartridge/);
});

// ---------------------------------------------------------------- 6. the Foreman asks for it and words it

const CANNED: PairedFacts = {
  file: "harbour.cartridge.json",
  hand: "thirdjam regular playtester with sprint, seeds 1-10 a level, paired by seed",
  matches: 10,
  changed: 6,
  levels: { pro: { matches: 10, wins: [8, 3], only_before: 5, only_after: 0, changed: 6, points: -50, clear: "costs", goals_a_match: [4.1, 2.9], minutes: [3.1, 3.4] } },
};

test("C1 6: runRinkCheck(..., {against}) passes --against and carries `paired`; pairedWords says it; the CARTRIDGE_DIFF note uses those words", async () => {
  // the sign test calls 8 -> 3 with 5 lost and 0 won "costs" (d = 5, k = 0, p = 2/32 = 0.0625 < 0.1)
  const word = toyClear(10, 6, 0, 5, -50);
  assert.equal(word, "costs");
  const engine = path.join(tempDir("c1-engine"), "engine");
  fs.mkdirSync(path.join(engine, "tools"), { recursive: true });
  const argvFile = path.join(engine, "argv.txt");
  const line = { tool: "tl.rink.check/1", ok: true, ran: true, file: "after.cartridge.json", levels: { pro: { playtester: { matches: 10, wins: 3, goals_for: 1.5, goals_against: 1.4 } } }, warnings: [], problems: [], seconds: 1, against: CANNED };
  fs.writeFileSync(path.join(engine, "tools", "rink.sh"), `printf '%s\\n' "$@" > '${posix(argvFile)}'\necho 'measuring'\necho '${JSON.stringify(line)}'\n`);
  const dir = tempDir("c1-pair");
  const afterFile = path.join(dir, "after.cartridge.json");
  const beforeFile = path.join(dir, "before.cartridge.json");
  fs.copyFileSync(G1_CART, afterFile);
  fs.copyFileSync(G1_CART, beforeFile);
  const run = await runRinkCheck(engine, afterFile, undefined, { against: beforeFile });
  assert.equal(run.code, 0, run.summary);
  const argv = fs.readFileSync(argvFile, "utf8").split(/\r?\n/).filter(Boolean);
  const at = argv.indexOf("--against");
  assert.ok(at > 0, argv.join(" "));
  assert.equal(argv[at + 1], posix(beforeFile));
  assert.deepEqual(run.paired, CANNED);
  assert.equal(pairedWords(run.paired), `pro wins 8 -> 3 of 10 (lost 5 it won, won 0 it lost: ${word}), 4.1 -> 2.9 goals a match (thirdjam's regular playtester)`);
  // without --against the argv is as before
  await runRinkCheck(engine, afterFile);
  assert.ok(!fs.readFileSync(argvFile, "utf8").includes("--against"));

  // the diff path: the after-check is asked against the cartridge as pack/ holds it, and the note says what moved
  const pack = tempDir("c1-job");
  fs.mkdirSync(path.join(pack, "pack", "data"), { recursive: true });
  fs.copyFileSync(G1_CART, path.join(pack, "pack", "data", "harbour.cartridge.json"));
  fs.writeFileSync(path.join(pack, "pack", "data", "match.json"), JSON.stringify({ difficulty: "rookie", cartridge: "harbour.cartridge.json" }));
  const appended: Record<string, unknown>[] = [];
  const asked: (string | undefined)[] = [];
  const builder = new FakeBuilder({ steps: [{ match: { role: "cartridge" }, json: { changes: { "game.rink.goal_width_m": 2.8 }, why: "smaller nets" } }] });
  const figures = { pro_goals_a_match: 4.1 };
  const seam = async (_file: string, _asked?: string, against?: string): Promise<CoreCheckRun> => {
    asked.push(against);
    return against === undefined ? { code: 0, figures, summary: "measured, no warning" } : { code: 0, figures: { pro_goals_a_match: 2.9 }, summary: "measured, no warning", paired: CANNED };
  };
  const plan = [{ id: "base", kind: "base", scope: ["scripts/**"] }, { id: "cartridge", scope: ["data/harbour.cartridge.json", "data/match.json"] }];
  const h = {
    o: { builder, coreCheck: seam, verifier: { location: { engineDir: path.join(REPO_ROOT, "engine"), preArgs: [] } } },
    s: { plan, lastSeq: 10, notes: [], packages: {}, order: ["base", "cartridge"], brief: { concept: { template: { id: "rink_sport" } } }, title: "Harbour", sentence: "hockey" },
    events: [],
    dir: (...p: string[]) => path.join(pack, ...p),
    rel: (abs: string) => path.relative(pack, abs).split(path.sep).join("/"),
    pkg: () => ({ round: 2, changes: ["make the goals smaller"] }),
    append: (e: Record<string, unknown>) => (appended.push(e), e),
    logGenerateCalls: () => {},
  } as unknown as GateHost;
  assert.equal(await cartridgeChange(h, "cartridge", 2, "make the goals smaller"), true);
  assert.deepEqual(asked, [undefined, path.join(pack, "pack", "data", "harbour.cartridge.json")], "before alone; after against the cartridge before the change");
  const note = String(appended.find((e) => e["type"] === "note" && String(e["text"]).startsWith("[foreman] cartridge diff: "))?.["text"]);
  assert.ok(note.includes(`measured against the cartridge before, paired by seed: ${pairedWords(CANNED)}`), note);
  assert.ok(!note.includes("measured before: "), "not the two figure dumps");
});
