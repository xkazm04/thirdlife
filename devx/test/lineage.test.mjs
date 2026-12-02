// lineage (challenge-2026-12-01 packs-A): every copied house pack is held to its source by engine/packs/lineage.json.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { checkLineage, readLedger, run, lineDelta, sha256, contentOf, LEDGER } from "../lib/gate/steps/lineage.mjs";
import { mkTmp } from "./tmp.mjs";

const SRC = "engine/templates/src", PACK = "engine/packs/pack";
const BASE = { "scripts/a.gd": "extends Node\nvar a = 1\nfunc f():\n\tpass\n", "scripts/b.gd": "extends Node\nvar b = 2\n", "gen/c.gd": "extends Node\nvar c = 3\n", "scripts/d.gd": "extends Node\nvar d = 4\n" };

/** A tmp repo: {dir: {file: text}}; every dir gets a pack.json unless one is given. */
function repo(dirs) {
  const r = mkTmp("tl_lineage_test_");
  for (const [d, files] of Object.entries(dirs)) {
    for (const [f, text] of Object.entries({ "pack.json": "{}", ...files })) {
      fs.mkdirSync(path.dirname(path.join(r, d, f)), { recursive: true });
      fs.writeFileSync(path.join(r, d, f), text);
    }
  }
  return r;
}
const ledger = (packs, source = SRC) => ({ schema: "tl.lineage/1", families: [{ source, packs }] });
const whys = (res) => res.failures.map((f) => f.why);
const pin = (r, file) => sha256(contentOf(path.join(r, SRC, file)));

test("a shared file that differs and is not a declared fork fails, naming the pack's file and the source", () => {
  const r = repo({ [SRC]: BASE, [PACK]: { ...BASE, "scripts/a.gd": BASE["scripts/a.gd"].replace("var a = 1", "var a = 2") } });
  const res = checkLineage(r, ledger([{ pack: PACK }]));
  assert.equal(res.ok, false);
  assert.ok(whys(res).includes(`${PACK}/scripts/a.gd differs from ${SRC}, not a declared fork`), whys(res).join(" | "));
  assert.equal(res.found, 1);
});

test("a declared fork whose file equals the source is a stale fork", () => {
  const r = repo({ [SRC]: BASE, [PACK]: BASE });
  const res = checkLineage(r, ledger([{ pack: PACK, forks: [{ file: "scripts/a.gd", why: "x", source_sha256: pin(r, "scripts/a.gd") }] }]));
  assert.equal(res.ok, false);
  assert.ok(whys(res).some((w) => w.startsWith("stale fork: scripts/a.gd equals the source")), whys(res).join(" | "));
});

test("a pack dir not in the ledger holding >= half of a source's .gd files equal is an undeclared copy", () => {
  const r = repo({ [SRC]: BASE, [PACK]: BASE, "engine/packs/copycat": { ...BASE, "scripts/d.gd": "extends Node\nvar d = 9\n" }, "engine/packs/other": { "scripts/a.gd": BASE["scripts/a.gd"] } });
  const res = checkLineage(r, ledger([{ pack: PACK }]));
  assert.equal(res.ok, false);
  assert.ok(whys(res).some((w) => w.includes(`engine/packs/copycat: undeclared copy of ${SRC} (3 of 4 files equal)`)), whys(res).join(" | "));
  assert.ok(!whys(res).some((w) => w.includes("engine/packs/other")), "1 of 4 equal is not a copy");
});

test("CRLF line ends against LF count as equal", () => {
  const crlf = Object.fromEntries(Object.entries(BASE).map(([f, t]) => [f, t.replace(/\n/g, "\r\n")]));
  const r = repo({ [SRC]: BASE, [PACK]: crlf });
  const res = checkLineage(r, ledger([{ pack: PACK }]));
  assert.equal(res.ok, true, whys(res).join(" | "));
  assert.equal(res.packs[0].equal, 4);
});

test("binary files are compared as bytes (a CR LF inside one is not read as LF)", () => {
  const r = repo({ [SRC]: { ...BASE, "assets/x.png": "\0a\r\nb" }, [PACK]: { ...BASE, "assets/x.png": "\0a\nb" } });
  const res = checkLineage(r, ledger([{ pack: PACK }]));
  assert.ok(whys(res).includes(`${PACK}/assets/x.png differs from ${SRC}, not a declared fork`), whys(res).join(" | "));
});

test("a pack declaring base X but not in engine/templates/X's family fails", () => {
  const r = repo({ "engine/templates/rink_game": BASE, [SRC]: BASE, [PACK]: { ...BASE, "pack.json": JSON.stringify({ base: "rink_game" }) } });
  const res = checkLineage(r, ledger([{ pack: PACK }]));
  assert.equal(res.ok, false);
  assert.ok(whys(res).some((w) => w.includes(`${PACK} declares base rink_game but is not in its family`)), whys(res).join(" | "));
});

test("each fork reports +added/-removed lines against the source, in the result and the step's detail", async () => {
  const mine = BASE["scripts/a.gd"] + "func g():\n\tpass\n" + "func h():\n\tpass\n";
  const r = repo({ [SRC]: BASE, [PACK]: { ...BASE, "scripts/a.gd": mine, "scripts/b.gd": "extends Node\nvar b = 5\n" } });
  const l = ledger([{ pack: PACK, forks: [{ file: "scripts/a.gd", why: "two more funcs", source_sha256: pin(r, "scripts/a.gd") }, { file: "scripts/b.gd", why: "b is 5", source_sha256: pin(r, "scripts/b.gd") }] }]);
  const res = checkLineage(r, l);
  assert.equal(res.ok, true, whys(res).join(" | "));
  assert.deepEqual(res.forks, [{ pack: PACK, file: "scripts/a.gd", added: 4, removed: 0 }, { pack: PACK, file: "scripts/b.gd", added: 1, removed: 1 }]);
  fs.writeFileSync(path.join(r, LEDGER), JSON.stringify(l));
  const step = await run({ REPO: r });
  assert.equal(step.ok, true);
  assert.equal(step.found, 1); assert.equal(step.completed, 1);
  assert.match(step.detail, /pack scripts\/a\.gd \+4\/-0, pack scripts\/b\.gd \+1\/-1/);
  const report = JSON.parse(fs.readFileSync(path.join(r, ".tl", "last", "lineage.json"), "utf8"));
  assert.deepEqual(report.forks, res.forks);
});

test("REVISION: a fork pins its source file's sha256; the source edited under it fails 'source moved under fork'", () => {
  const r = repo({ [SRC]: BASE, [PACK]: { ...BASE, "scripts/a.gd": BASE["scripts/a.gd"] + "var mine = 1\n" } });
  const l = ledger([{ pack: PACK, forks: [{ file: "scripts/a.gd", why: "mine", source_sha256: pin(r, "scripts/a.gd") }] }]);
  assert.equal(checkLineage(r, l).ok, true);
  fs.writeFileSync(path.join(r, SRC, "scripts/a.gd"), BASE["scripts/a.gd"] + "var fix = 1\n");
  const res = checkLineage(r, l);
  assert.equal(res.ok, false);
  assert.ok(whys(res).some((w) => w.startsWith("source moved under fork scripts/a.gd") && w.endsWith("review and re-pin")), whys(res).join(" | "));
});

test("a source file the pack lacks fails unless declared absent; an absent entry for a file the pack has is stale", () => {
  const { ["gen/c.gd"]: _c, ...noC } = BASE;
  const r = repo({ [SRC]: BASE, [PACK]: noC });
  assert.ok(whys(checkLineage(r, ledger([{ pack: PACK }]))).some((w) => w.startsWith(`${PACK}/gen/c.gd: missing`)));
  assert.equal(checkLineage(r, ledger([{ pack: PACK, absent: [{ file: "gen/c.gd", why: "not drawn" }] }])).ok, true);
  assert.ok(whys(checkLineage(r, ledger([{ pack: PACK, absent: [{ file: "scripts/a.gd", why: "?" }] }]))).some((w) => w.startsWith("stale absent: scripts/a.gd")));
});

test("unknown keys, a fork without a why or a pin, and null are ledger errors", () => {
  const r = repo({ [SRC]: BASE, [PACK]: BASE });
  for (const bad of [{ ...ledger([{ pack: PACK }]), extra: 1 }, ledger([{ pack: PACK, forks: [{ file: "scripts/a.gd", source_sha256: "0".repeat(64) }] }]),
    ledger([{ pack: PACK, forks: [{ file: "scripts/a.gd", why: "x" }] }]), ledger([{ pack: PACK, forks: null }])]) {
    const res = checkLineage(r, bad);
    assert.equal(res.ok, false); assert.equal(res.found, 0);
  }
});

test("GUARD: no ledger, or a ledger with 0 families, is found 0 and never a pass", async () => {
  const r = repo({ [SRC]: BASE });
  for (const res of [checkLineage(r, null), checkLineage(r, { schema: "tl.lineage/1", families: [] })]) {
    assert.equal(res.ok, false); assert.equal(res.found, 0);
  }
  const step = await run({ REPO: r });
  assert.equal(step.ok, false); assert.equal(step.found, 0);
  assert.match(step.detail, /no ledger/);
});

test("lineDelta: Myers edit counts", () => {
  assert.deepEqual(lineDelta("a\nb\nc", "a\nb\nc"), { added: 0, removed: 0 });
  assert.deepEqual(lineDelta("a\nb\nc", "a\nx\nb\nc\ny"), { added: 2, removed: 0 });
  assert.deepEqual(lineDelta("a\nb\nc\nd", "a\nc\nX"), { added: 1, removed: 2 });
});

test("the real tree: four packs in two families, all held, arsenal_hockey and robot_soccer declare base rink_game", () => {
  const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
  const res = checkLineage(root, readLedger(root));
  assert.equal(res.ok, true, whys(res).join(" | "));
  assert.equal(res.found, 4); assert.equal(res.completed, 4);
  assert.deepEqual(res.packs.map((p) => `${p.source} -> ${p.pack}`).sort(), ["engine/packs/duel -> engine/packs/shield_wall",
    "engine/templates/rink_game -> engine/packs/arsenal_hockey", "engine/templates/rink_game -> engine/packs/hokej", "engine/templates/rink_game -> engine/packs/robot_soccer"]);
  assert.equal(res.packs.find((p) => p.pack.endsWith("/hokej")).forks.length, 0, "hokej is the template plus its proofs: no fork");
  for (const p of ["arsenal_hockey", "robot_soccer"])
    assert.equal(JSON.parse(fs.readFileSync(path.join(root, "engine/packs", p, "pack.json"), "utf8")).base, "rink_game", `${p} declares base rink_game (lint counts its own lines)`);
});
