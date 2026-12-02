// WP-05-02: the ladder file (tl.ladder/1) and `tl ladder --save | --merge | --compare | --print`.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import * as lf from "../lib/ladderfile.mjs";
import { execute } from "../lib/commands/ladder.mjs";
import { mkTmp } from "./tmp.mjs";

const verify = (b, hash = "ab") => JSON.stringify({ schema: "tl.verify/1", ok: true, metrics: { state_hash: hash.repeat(32) }, checks: [{ id: "bot.completed", ok: true }], bot: { result: b } });
function pack() {
  const repo = mkTmp("tl_ladderfile_"), dir = path.join(repo, "engine", "packs", "gym");
  fs.mkdirSync(path.join(dir, "tests"), { recursive: true });
  fs.writeFileSync(path.join(dir, "pack.json"), JSON.stringify({ id: "game.gym", version: "1.2.0", tests: ["tests/bot_ladder_pro_regular.gd", "tests/bot_ladder_pro_sharp.gd"] }));
  return { repo, dir };
}
const ctx = (repo) => ({ REPO: repo, ENGINE: repo, resolveGodot: () => "godot",
  printVerdict: (name, steps, extra) => { const ok = steps.every((s) => s.ok); ctx.last = { steps, extra, ok }; return ok ? 0 : 1; } });
const GIT = { head: "abc1234", pack_tree: "f".repeat(40), dirty: false };
async function said(fn) { const lines = [], o = console.log, e = console.error; const add = (s) => lines.push(...String(s).split(/\r?\n/)); console.log = add; console.error = add; try { return { code: await fn(), lines }; } finally { console.log = o; console.error = e; } }
const play = (map, hash = () => "ab") => async (c, seed) => verify({ won: seed <= (map[c.cell] ?? 0), goals: 1, against: 0, frames: 600 + seed }, hash(c, seed));

test("round trip: --save writes tl.ladder/1, readFile reads it back, --print prints its table", async () => {
  const { repo, dir } = pack(), file = path.join(repo, "docs", "ladders", "gym.json");
  let r = await said(() => execute(["--pack", dir, "--seeds", "3", "--save", file], { ctx: ctx(repo), runBot: play({ pro_regular: 2, pro_sharp: 1 }), git: () => GIT }));
  assert.equal(r.code, 0, r.lines.join("\n"));
  const o = lf.readFile(file);
  assert.equal(o.schema, "tl.ladder/1"); assert.equal(o.pack, "game.gym"); assert.equal(o.version, "1.2.0"); assert.equal(o.folder, "engine/packs/gym");
  assert.equal(o.pack_tree, GIT.pack_tree); assert.equal(o.dirty, false); assert.equal(o.par, 2);
  const c = o.cells.find((x) => x.cell === "pro_regular");
  assert.deepEqual([c.found, c.completed, c.wins, c.lo, c.hi], [3, 3, 2, 21, 94]);
  assert.deepEqual(c.runs.map((x) => [x.seed, x.won, x.hash]), [[1, true, "ab".repeat(8)], [2, true, "ab".repeat(8)], [3, false, "ab".repeat(8)]]);
  r = await said(() => execute(["--print", file], { ctx: ctx(repo) }));
  assert.equal(r.code, 0);
  assert.match(r.lines[0], /^game\.gym 1\.2\.0 at abc1234, pack tree f{10}; 3 seeds a cell/);
  assert.ok(r.lines.some((l) => l === "| level | regular | sharp |"), r.lines.join("\n"));
  assert.ok(r.lines.some((l) => l === "| pro | 2 of 3 (21..94) | 1 of 3 (6..79) |"), r.lines.join("\n"));
});

test("--save refuses an incomplete ladder: nothing written, exit 1", async () => {
  const { repo, dir } = pack(), file = path.join(repo, "l.json");
  const code = (await said(() => execute(["--pack", dir, "--seeds", "2", "--save", file], { ctx: ctx(repo), runBot: async (c, s) => (s === 2 ? "killed" : verify({ won: true })), git: () => GIT }))).code;
  assert.equal(code, 1);
  assert.ok(!fs.existsSync(file));
  assert.match(ctx.last.steps.find((s) => s.id === "ladder:file").detail, /refused: 2 of 2 cells incomplete/);
});

test("unknown keys are refused, at every level; won must be a boolean", () => {
  const good = { schema: "tl.ladder/1", pack: "p", folder: "f", cells: [{ cell: "pro_regular", level: "pro", hand: "regular", found: 1, completed: 1, wins: 1, pct: 100, lo: 21, hi: 100, draws: 0, gf: 0, ga: 0, frames: 1, seconds: 0, runs: [{ seed: 1, won: true, gf: 0, ga: 0, frames: 1 }] }] };
  assert.doesNotThrow(() => lf.validate(structuredClone(good)));
  assert.throws(() => lf.validate({ ...structuredClone(good), extra: 1 }), /unknown key extra/);
  const c = structuredClone(good); c.cells[0].note = "x"; assert.throws(() => lf.validate(c), /unknown key note/);
  const r = structuredClone(good); r.cells[0].runs[0].draw = true; assert.throws(() => lf.validate(r), /unknown key draw/);
  const w = structuredClone(good); w.cells[0].runs[0].won = null; assert.throws(() => lf.validate(w), /won must be a boolean/);
  assert.throws(() => lf.validate({ ...structuredClone(good), schema: "x" }), /schema/);
});

test("--merge adds seeds after a stored seed re-hashes; refuses another tree, a dirty pack, overlapping seeds, a changed hash, another version", async () => {
  const { repo, dir } = pack(), file = path.join(repo, "l.json");
  await said(() => execute(["--pack", dir, "--seeds", "2", "--save", file], { ctx: ctx(repo), runBot: play({ pro_regular: 1 }), git: () => GIT }));
  const ran = [];
  const runBot = async (c, seed) => { ran.push(`${c.cell}:${seed}`); return play({ pro_regular: 4 })(c, seed); };
  let r = await said(() => execute(["--pack", dir, "--seeds", "2", "--from", "3", "--merge", file], { ctx: ctx(repo), runBot, git: () => GIT }));
  assert.equal(r.code, 0, r.lines.join("\n"));
  assert.deepEqual(ran.sort(), ["pro_regular:1", "pro_regular:3", "pro_regular:4", "pro_sharp:1", "pro_sharp:3", "pro_sharp:4"]);
  const c = lf.readFile(file).cells.find((x) => x.cell === "pro_regular");
  assert.deepEqual([c.completed, c.wins, c.runs.map((x) => x.seed)], [4, 3, [1, 2, 3, 4]]);
  const refused = async (args, git, bot = play({})) => {
    const before = fs.readFileSync(file, "utf8");
    const x = await said(() => execute(["--pack", dir, ...args, "--merge", file], { ctx: ctx(repo), runBot: bot, git: () => git }));
    assert.equal(fs.readFileSync(file, "utf8"), before, "file unchanged");
    return x;
  };
  r = await refused(["--seeds", "1", "--from", "9"], { ...GIT, pack_tree: "e".repeat(40) });
  assert.equal(r.code, 1); assert.ok(r.lines.some((l) => /refused: the pack's tree/.test(l)));
  r = await refused(["--seeds", "1", "--from", "9"], { ...GIT, dirty: true });
  assert.equal(r.code, 1); assert.ok(r.lines.some((l) => /uncommitted/.test(l)));
  r = await refused(["--seeds", "1", "--from", "4"], GIT);
  assert.equal(r.code, 1); assert.ok(r.lines.some((l) => /seeds already in the file \(pro_regular:4/.test(l)));
  let n = 0;
  r = await refused(["--seeds", "1", "--from", "9"], GIT, async () => { n++; return verify({ won: true, frames: 601 }, "cd"); });
  assert.equal(r.code, 1); assert.ok(r.lines.some((l) => /no longer hashes as stored.*pro_regular seed 1/.test(l)), r.lines.join("\n"));
  assert.equal(n, 2, "only the re-hash runs ran, no new seeds");
  fs.writeFileSync(path.join(dir, "pack.json"), JSON.stringify({ id: "game.gym", version: "1.3.0", tests: [] }));
  r = await refused(["--seeds", "1", "--from", "9"], GIT);
  assert.equal(r.code, 1); assert.ok(r.lines.some((l) => /version 1\.3\.0/.test(l)));
});

test("--compare: equal hashes read unchanged frame for frame; equal results with other hashes read same results, state differs; moved on apart intervals", async () => {
  const { repo, dir } = pack(), file = path.join(repo, "l.json");
  await said(() => execute(["--pack", dir, "--seeds", "8", "--save", file], { ctx: ctx(repo), runBot: play({ pro_regular: 0, pro_sharp: 4 }), git: () => GIT }));
  let r = await said(() => execute(["--pack", dir, "--seeds", "8", "--compare", file], { ctx: ctx(repo), runBot: play({ pro_regular: 0, pro_sharp: 4 }), git: () => GIT }));
  assert.equal(r.code, 0);
  assert.equal(ctx.last.extra.compare_file.word, "unchanged frame for frame");
  assert.ok(r.lines.some((l) => /^compare .*2 cells in both; unchanged frame for frame/.test(l)), r.lines.join("\n"));
  await said(() => execute(["--pack", dir, "--seeds", "8", "--compare", file], { ctx: ctx(repo), runBot: play({ pro_regular: 0, pro_sharp: 4 }, () => "cd"), git: () => GIT }));
  assert.equal(ctx.last.extra.compare_file.word, "same results, state differs");
  await said(() => execute(["--pack", dir, "--seeds", "8", "--compare", file], { ctx: ctx(repo), runBot: play({ pro_regular: 8, pro_sharp: 4 }, (c) => (c.cell === "pro_regular" ? "cd" : "ab")), git: () => GIT }));
  const cells = ctx.last.extra.compare_file.cells, reg = cells.find((c) => c.cell === "pro_regular"), sharp = cells.find((c) => c.cell === "pro_sharp");
  assert.deepEqual([reg.delta, reg.seeds_both, reg.same_hash, reg.same_result, reg.moved, reg.word], [8, 8, 0, 0, true, undefined]);
  assert.equal(sharp.word, "unchanged frame for frame");
  assert.equal(ctx.last.extra.compare_file.word, undefined);
});

test("--print of a missing or bad file could not run (exit 2); two file options at once is a usage error", async () => {
  const repo = mkTmp("tl_ladderfile_");
  assert.equal((await said(() => execute(["--print", path.join(repo, "none.json")], { ctx: ctx(repo) }))).code, 2);
  fs.writeFileSync(path.join(repo, "bad.json"), JSON.stringify({ schema: "tl.ladder/1", pack: "p", folder: "f", cells: [], color: 1 }));
  const r = await said(() => execute(["--print", path.join(repo, "bad.json")], { ctx: ctx(repo) }));
  assert.equal(r.code, 2); assert.ok(r.lines.some((l) => /unknown key color/.test(l)));
  assert.equal((await said(() => execute(["--pack", "x", "--save", "a", "--compare", "b"], { ctx: ctx(repo) }))).code, 2);
});
