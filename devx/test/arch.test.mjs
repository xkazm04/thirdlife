// node --test devx/test/arch.test.mjs
// Every rule: green on a clean fixture, red on a deliberately broken one. Fixtures are temp dirs passed as rootDir.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { runRules, loadRules, computeBaseline, diffBaseline } from "../lib/arch/core.mjs";
import { generateIndex, INDEX_FILE } from "../lib/arch/apiindex.mjs";
import { generateApi, judgeApi, writeApi, extendsSignature, makeBrokenTree, API_FILE } from "../lib/arch/apicontract.mjs";
import { globsOverlap } from "../lib/arch/hygiene.mjs";
import { parseGdArrayDict } from "../lib/arch/contracts.mjs";
import { stripGd } from "../lib/arch/util.mjs";
import { run as archCmd } from "../lib/commands/arch.mjs";
import { REPO } from "../lib/ctx.mjs";
import { mkTmp } from "./tmp.mjs";

const rules = loadRules();
function fixture(files) {
  const root = mkTmp("tl-arch-");
  for (const [f, text] of Object.entries(files)) { fs.mkdirSync(path.dirname(path.join(root, f)), { recursive: true }); fs.writeFileSync(path.join(root, f), text); }
  return root;
}
const one = (root, id, baseline) => runRules({ root, rules, only: [id], ...(baseline ? { baseline } : {}) }).results[0];
const msgs = (r) => r.findings.map((f) => f.message).join("\n");

// ---- a clean world every rule accepts; each test breaks one thing
const VERBS = { schema: "tl.verbs/1", verbs: { lint: { level: "V1", options: { pack: {}, report: {} } }, smoke: { level: "V2", options: { pack: {}, report: {}, seed: {} } } } };
const HOST = 'const LEVELS: Dictionary = {"lint": "V1", "smoke": "V2"}\nconst OPTIONS: Dictionary = {\n\t"lint": ["pack", "report"],\n\t"smoke": ["pack", "report", "seed"],   # note\n}\nconst X = 1\n';
const base = () => ({
  "engine/kernel/api/tl_a.gd": "class_name TLA\nextends RefCounted\n## First line.\nconst K = 1\nstatic func go(x: int) -> int:\n\treturn x\n",
  "engine/kernel/api/tl_a.gd.uid": "uid://a\n",
  "engine/kits/tl_kit.gd": "class_name TLKit\nextends RefCounted\n# TLBodies in a comment is fine\nvar s = \"TLBodies in a string\"\nfunc f(): return TLMesh.x\n",
  "engine/kits/tl_kit.gd.uid": "uid://b\n",
  "engine/kits/tl_mesh.gd": "class_name TLMesh\nextends RefCounted\n",
  "engine/kits/tl_mesh.gd.uid": "uid://c\n",
  "engine/rigs/tl_rig_a.gd": "class_name TLRigA\nextends RefCounted\n",
  "engine/rigs/tl_rig_a.gd.uid": "uid://d\n",
  "engine/style/tl_style.gd": "class_name TLStyle\nextends RefCounted\nconst P = \"res://style/style.json\"\n",
  "engine/style/tl_style.gd.uid": "uid://e\n",
  "engine/seeds/seed_x/scripts/main.gd": "extends Node\nfunc _ready():\n\tTLA.go(1)\n\tTLKit.f()\n",
  "engine/kernel/runner/verbs.json": JSON.stringify(VERBS),
  "engine/kernel/host/host.gd": HOST,
  "engine/kernel/host/host.gd.uid": "uid://h\n",
  "engine/kernel/runner/manifest.gd": 'extends RefCounted\nconst KERNEL_API: String = "1.0"\n',
  "engine/kernel/runner/manifest.gd.uid": "uid://m\n",
  "contracts/RUNNER.md": "| `lint` | V1 |\n| `smoke` | V2 | `--seed=<int>` |\nschema tl.verbs/1 tl.job/1\n",
  "engine/tools/tl.sh": "#!/bin/bash\n#   tl.sh lint  --pack=<dir>\n#   tl.sh smoke --pack=<dir> [--seed=1]\n",
  "foreman/src/a.ts": 'const s = "tl.job/1";\n',
});
const withIndex = (files) => { const root = fixture(files); fs.mkdirSync(path.join(root, "docs/generated"), { recursive: true }); const io = runRules({ root, rules, only: [] }).io; fs.writeFileSync(path.join(root, INDEX_FILE), generateIndex(io)); fs.writeFileSync(path.join(root, API_FILE), generateApi(io)); return root; };

test("clean fixture passes every rule", () => {
  const root = withIndex(base());
  const { results } = runRules({ root, rules });
  for (const r of results) assert.ok(r.ok, `${r.rule.id}: ${msgs(r)}`);
  assert.equal(results.length, 15);   // 13: tests-reachable (WP-06-03); 15: determinism-sources, case-wall (WP-06-11)
});

test("1 module-walls: kit referencing a kernel class, an outside res:// path, a ../ load", () => {
  const f = base();
  f["engine/kits/tl_kit.gd"] += "func g(): TLBodies.make()\n";
  f["engine/rigs/tl_rig_a.gd"] += 'var a = preload("res://kernel/x.gd")\n';
  f["engine/style/tl_style.gd"] += 'var b = load("../kits/y.gd")\n';
  const r = one(fixture(f), "module-walls");
  assert.equal(r.ok, false);
  assert.match(msgs(r), /TLBodies is outside kits\/rigs\/style/);
  assert.match(msgs(r), /res:\/\/kernel\/x\.gd points outside/);
  assert.match(msgs(r), /relative \.\.\/ load/);
  assert.ok(r.findings.every((x) => x.line > 0));
});
test("1 module-walls: an inner class declared inside style is its own; the same name used from kits is still inside the three", () => {
  const f = base();
  f["engine/style/tl_style.gd"] += "func h():\n\tvar n: TLSquashNode = TLSquashNode.new()\n\nclass TLSquashNode extends Node:\n\tvar rest: Vector3\n";
  assert.ok(one(fixture(f), "module-walls").ok, msgs(one(fixture(f), "module-walls")));
  const g = base();   // an inner class in the kernel does not make the name the style's own
  g["engine/kernel/api/tl_fx.gd"] = "class_name TLFx\nclass TLKernelInner extends Node:\n\tpass\n";
  g["engine/style/tl_style.gd"] += "func h():\n\tvar n = TLKernelInner.new()\n";
  assert.match(msgs(one(fixture(g), "module-walls")), /TLKernelInner is outside kits\/rigs\/style/);
});
test("5 schema-versions: a wrong schema string in a foreman test source is a fixture, not a use", () => {
  const f = base(); f["foreman/src/test/x.test.ts"] = 'const bad = { schema: "tl.verbs/2" };\n';
  assert.ok(one(fixture(f), "schema-versions").ok);
  const g = base(); g["foreman/src/x.ts"] = 'const bad = { schema: "tl.verbs/2" };\n';
  assert.equal(one(fixture(g), "schema-versions").ok, false);
});
test("1 module-walls: comments and strings never count", () => {
  assert.ok(one(fixture(base()), "module-walls").ok);
  assert.equal(stripGd('var a = "TLX" # TLY\n').includes("TL"), false);
});
test("1 module-walls: a seed that builds materials, lights, environments, uses a private class or class_name", () => {
  const f = base();
  f["engine/seeds/seed_x/scripts/main.gd"] += "\tvar m = StandardMaterial3D.new()\n\tvar l = OmniLight3D.new()\n\tvar e = Environment.new()\n\tTLRunnerInternals.x()\n";
  f["engine/seeds/seed_x/tests/bot.gd"] = "class_name Oops\nextends Node\n";
  f["engine/kernel/examples/ex_y/scripts/main.gd"] = "extends Node\nvar m = ShaderMaterial.new()\n";
  f["engine/kernel/examples/bad_z/scripts/main.gd"] = "extends Node\nvar m = StandardMaterial3D.new()\n"; // deliberate negative: exempt
  const r = one(fixture(f), "module-walls");
  const m = msgs(r);
  assert.match(m, /StandardMaterial3D\.new/); assert.match(m, /OmniLight3D\.new/); assert.match(m, /Environment\.new/);
  assert.match(m, /ShaderMaterial\.new/); assert.match(m, /TLRunnerInternals is not a public/); assert.match(m, /declares class_name Oops/);
  assert.ok(!r.findings.some((x) => x.file.includes("bad_z")));
});

test("2 class-prefixes: wrong prefix per directory, reserved prefix in the kernel, duplicates", () => {
  const f = base();
  f["engine/kits/wrong.gd"] = "class_name TLRigStolen\n";
  f["engine/rigs/other.gd"] = "class_name Plain\n";
  f["engine/kernel/api/tl_b.gd"] = "class_name TLKitInKernel\n";
  f["engine/kernel/api/tl_c.gd"] = "class_name NoPrefix\n";
  f["engine/kernel/api/tl_dup.gd"] = "class_name TLA\n";
  const r = one(fixture(f), "class-prefixes");
  const m = msgs(r);
  assert.match(m, /TLRigStolen in engine\/kits must start with TLKit or TLMesh/);
  assert.match(m, /Plain in engine\/rigs must start with TLRig/);
  assert.match(m, /TLKitInKernel uses a prefix reserved/);
  assert.match(m, /NoPrefix must start with TL/);
  assert.match(m, /duplicate class_name TLA/);
});

test("3 uid-orphans: uid without gd, gd without uid; pack scripts are exempt", () => {
  const f = base();
  f["engine/kernel/api/tl_gone.gd.uid"] = "uid://x\n";
  f["engine/kernel/api/tl_new.gd"] = "class_name TLNew\n";
  const r = one(fixture(f), "uid-orphans");
  assert.equal(r.findings.length, 2);
  assert.match(msgs(r), /uid file without its \.gd/); assert.match(msgs(r), /\.gd without its \.gd\.uid/);
  assert.ok(one(fixture(base()), "uid-orphans").ok);
});

test("4 verbs-contract: option drift, missing verb, undocumented verb, tl.sh header", () => {
  const f = base();
  f["engine/kernel/host/host.gd"] = HOST.replace('"smoke": ["pack", "report", "seed"]', '"smoke": ["pack", "report", "frames"]');
  let m = msgs(one(fixture(f), "verbs-contract"));
  assert.match(m, /option --seed is in verbs\.json but not in host\.gd/); assert.match(m, /option --frames is in host\.gd OPTIONS but not in verbs\.json/);
  const g = base(); g["engine/kernel/host/host.gd"] = HOST.replace('\t"smoke": ["pack", "report", "seed"],   # note\n', "");
  assert.match(msgs(one(fixture(g), "verbs-contract")), /verb 'smoke' is in verbs\.json but not in host\.gd OPTIONS/);
  const h = base(); h["contracts/RUNNER.md"] = "| `lint` | V1 |\n"; h["engine/tools/tl.sh"] = "#   tl.sh lint --pack=<dir>\n";
  m = msgs(one(fixture(h), "verbs-contract"));
  assert.match(m, /verb 'smoke' is not documented in contracts\/RUNNER\.md/); assert.match(m, /verb 'smoke' is missing from the usage header/);
  const k = base(); k["engine/kernel/host/host.gd"] = HOST.replace('"lint": ["pack", "report"],', '"lint": ["pack",\n\t\t"report"],');
  assert.match(msgs(one(fixture(k), "verbs-contract")), /not parseable/);
  const l = base(); l["engine/kernel/host/host.gd"] = HOST.replace('"smoke": "V2"', '"smoke": "V9"');
  assert.match(msgs(one(fixture(l), "verbs-contract")), /LEVELS says V9, verbs\.json says V2/);
});
test("4 verbs-contract: parser reads comments and one-line rows exactly", () => {
  const p = parseGdArrayDict(HOST, "OPTIONS");
  assert.deepEqual(p.map, { lint: ["pack", "report"], smoke: ["pack", "report", "seed"] }); assert.deepEqual(p.unparsed, []);
});

test("5 schema-versions: an undeclared schema string is reported with file:line", () => {
  const f = base(); f["engine/kernel/data/m.json"] = '{\n  "schema": "tl.mystery/3"\n}\n';
  const r = one(fixture(f), "schema-versions");
  assert.equal(r.ok, false);
  assert.deepEqual([r.findings[0].file, r.findings[0].line, r.findings[0].key], ["engine/kernel/data/m.json", 2, "tl.mystery/3"]);
  const g = base(); g["engine/kernel/data/m.json"] = '{"schema": "tl.job/2"}\n';   // same name, new version: must be declared too
  assert.equal(one(fixture(g), "schema-versions").ok, false);
});

test("6 size-ratchet: over budget fails, held file may shrink but not grow, baseline admits it", () => {
  const lines = (n) => Array.from({ length: n }, (_, i) => `var v${i} = ${i}`).join("\n") + "\n";
  const f = base(); f["engine/kernel/api/big.gd"] = lines(601);
  const root = fixture(f);
  const r = one(root, "size-ratchet");
  assert.equal(r.ok, false); assert.match(msgs(r), /601 lines, budget 600/);
  const { next } = computeBaseline({ root, rules, old: { sizes: {}, grandfathered: {} } });
  assert.equal(next.sizes["engine/kernel/api/big.gd"], 601);
  assert.ok(one(root, "size-ratchet", next).ok);
  fs.writeFileSync(path.join(root, "engine/kernel/api/big.gd"), lines(602));
  assert.match(msgs(one(root, "size-ratchet", next)), /grew past its grandfathered 601/);
  fs.writeFileSync(path.join(root, "engine/kernel/api/big.gd"), lines(590));
  assert.ok(one(root, "size-ratchet", next).ok);
  const small = computeBaseline({ root, rules, old: next }).next;
  assert.deepEqual(small.sizes, {});
  assert.deepEqual(diffBaseline(next, small), ["size engine/kernel/api/big.gd: 601 -> -"]);
});

test("7 scope-claims: absent file passes, disjoint passes, overlap fails", () => {
  assert.ok(one(fixture(base()), "scope-claims").ok);
  const mk = (sessions) => { const f = base(); f[".claude/sessions.json"] = JSON.stringify({ sessions }); return one(fixture(f), "scope-claims"); };
  assert.ok(mk([{ id: "a", scope: ["engine/kits/**"] }, { id: "b", scope: ["engine/rigs/**", "devx/**"] }]).ok);
  const bad = mk([{ id: "a", scope: ["engine/**"] }, { id: "b", scope: ["engine/rigs/x.gd"] }]);
  assert.equal(bad.ok, false); assert.match(msgs(bad), /scopes overlap: a 'engine\/\*\*' and b 'engine\/rigs\/x\.gd'/);
  assert.equal(mk([{ id: "a", scope: ["devx/**"] }, { id: "b", scope: ["devx/lib/**"] }]).ok, false);
  assert.equal(mk([{ id: "a" }]).ok, false);
  assert.ok(globsOverlap("a/*.md", "a/x.md")); assert.ok(!globsOverlap("a/*.md", "a/x.txt")); assert.ok(!globsOverlap("a/**", "b/**"));
});

test("8 api-index-fresh: missing and stale fail, regenerated passes, output is deterministic", () => {
  const f = base();
  const none = one(fixture(f), "api-index-fresh");
  assert.equal(none.ok, false); assert.match(msgs(none), /missing/);
  const root = withIndex(f);
  assert.ok(one(root, "api-index-fresh").ok);
  fs.appendFileSync(path.join(root, "engine/kernel/api/tl_a.gd"), "static func added() -> void:\n\tpass\n");
  const stale = one(root, "api-index-fresh");
  assert.equal(stale.ok, false); assert.match(msgs(stale), /stale at line/);
  const io = runRules({ root, rules, only: [] }).io;
  const a = generateIndex(io);
  assert.equal(a, generateIndex(io)); assert.ok(!a.includes("\r")); assert.ok(a.includes("static func added() -> void"));
  assert.ok(a.includes("> First line.") && a.includes("Consts: `K`"));
});
test("8 index: multi-line signatures and private members", () => {
  const f = base();
  f["engine/kernel/api/tl_m.gd"] = "class_name TLM\nextends Node\n## Doc.\nstatic func many(a: int,\n\t\tb: Dictionary = {x: 1},\n\t\tc: Array[String] = []) -> Array[String]:\n\treturn []\nfunc _hidden(): pass\nconst _P = 1\nconst Q = 2\nfunc one(): return 1\n";
  const io = runRules({ root: fixture(f), rules, only: [] }).io;
  const t = generateIndex(io);
  assert.ok(t.includes("`static func many(a: int, b: Dictionary = {x: 1}, c: Array[String] = []) -> Array[String]`"), t);
  assert.ok(t.includes("`func one()`")); assert.ok(!t.includes("_hidden")); assert.ok(!t.includes("_P"));
});

// ---- P7: the kernel API contract (docs/generated/API-V1.json, rule api-v1)
const setApi = (root, v) => fs.writeFileSync(path.join(root, "engine/kernel/runner/manifest.gd"), `extends RefCounted\nconst KERNEL_API: String = "${v}"\n`);
const tlA = (root, text) => fs.writeFileSync(path.join(root, "engine/kernel/api/tl_a.gd"), text);
const A0 = "class_name TLA\nextends RefCounted\n## First line.\nsignal done(n: int)\nconst K = 1\nvar speed: float = 1.0\nstatic func go(x: int) -> int:\n\treturn x\n";
const apiRoot = () => { const f = base(); f["engine/kernel/api/tl_a.gd"] = A0; return withIndex(f); };

test("9 api-v1: a method that lost a parameter fails and is named; so do a removed signal, a retyped property, a removed constant", () => {
  const root = apiRoot();
  assert.ok(one(root, "api-v1").ok);
  tlA(root, A0.replace("static func go(x: int) -> int:", "static func go() -> int:"));
  const lost = one(root, "api-v1");
  assert.equal(lost.ok, false);
  assert.match(msgs(lost), /method TLA\.go changed: it was `static func go\(x: int\) -> int`, it is `static func go\(\) -> int`/);
  assert.match(msgs(lost), /raise the major version/);
  assert.deepEqual(lost.findings.map((f) => f.key), ["break:TLA.go"]);
  assert.equal(writeApi(runRules({ root, rules, only: [] }).io, root).ok, false, "regenerating does not launder a break");
  tlA(root, A0.replace("signal done(n: int)\n", "").replace("var speed: float", "var speed: int").replace("const K = 1\n", ""));
  const three = msgs(one(root, "api-v1"));
  assert.match(three, /signal TLA\.done was removed/); assert.match(three, /property TLA\.speed changed/); assert.match(three, /constant TLA\.K was removed/);
  fs.rmSync(path.join(root, "engine/kernel/api/tl_a.gd")); fs.rmSync(path.join(root, "engine/kernel/api/tl_a.gd.uid"));
  assert.match(msgs(one(root, "api-v1")), /class TLA was removed/);
});

test("9 api-v1: an addition needs a new minor; a new major takes a changed signature; a version never goes back", () => {
  const root = apiRoot();
  const io = () => runRules({ root, rules, only: [] }).io;
  tlA(root, A0 + "func more() -> void:\n\tpass\n");
  const add = one(root, "api-v1");
  assert.equal(add.ok, false); assert.match(msgs(add), /new method TLA\.more.*An addition needs a new minor version: set KERNEL_API to "1\.1"/s);
  assert.equal(writeApi(io(), root).ok, false);
  setApi(root, "1.1");
  assert.equal(judgeApi(io()).state, "stale");
  assert.equal(writeApi(io(), root).ok, true);
  assert.ok(one(root, "api-v1").ok); assert.equal(JSON.parse(fs.readFileSync(path.join(root, API_FILE), "utf8")).version, "1.1");
  // a parameter with a default at the end is an addition, not a break
  tlA(root, (A0 + "func more() -> void:\n\tpass\n").replace("go(x: int)", "go(x: int, y: int = 0)"));
  assert.match(msgs(one(root, "api-v1")), /TLA\.go gained parameters with defaults/);
  assert.ok(extendsSignature("func f(a: int) -> void", "func f(a: int, b: Dictionary = {x: 1}) -> void"));
  assert.ok(!extendsSignature("func f(a: int) -> void", "func f(a: int, b: int) -> void"));
  assert.ok(!extendsSignature("func f(a: int) -> void", "func f(a: float, b: int = 0) -> void"));
  // a break under a new major is written down as the new contract
  tlA(root, A0.replace("go(x: int)", "go()"));
  setApi(root, "2.0");
  assert.equal(judgeApi(io()).state, "stale"); assert.equal(writeApi(io(), root).ok, true); assert.ok(one(root, "api-v1").ok);
  setApi(root, "1.9");
  assert.match(msgs(one(root, "api-v1")), /a version never goes back/);
  // --freeze writes whatever is there (the first freeze of a surface that was never released)
  setApi(root, "2.0"); tlA(root, A0);
  assert.equal(writeApi(io(), root).ok, false); assert.equal(writeApi(io(), root, { freeze: true }).ok, true); assert.ok(one(root, "api-v1").ok);
  // the baseline can never hold an API break
  tlA(root, A0.replace("go(x: int)", "go()"));
  assert.equal(computeBaseline({ root, rules }).next.grandfathered["api-v1"], undefined);
});

test("9 api-v1: the description is deterministic and lists signals, properties, constants; the demo tree fails on TLBall.shoot", async () => {
  const root = apiRoot();
  const io = runRules({ root, rules, only: [] }).io;
  const a = generateApi(io);
  assert.equal(a, generateApi(io)); assert.ok(!a.includes("\r"));
  const c = JSON.parse(a);
  assert.deepEqual([c.schema, c.version], ["tl.api/1", "1.0"]);
  assert.deepEqual(c.classes.TLA, { file: "engine/kernel/api/tl_a.gd", extends: "RefCounted", consts: ["K"], signals: ["done(n: int)"], props: ["var speed: float"], funcs: ["static func go(x: int) -> int"] });
  const real = runRules({ root: REPO, only: [] }).io;
  assert.equal(fs.readFileSync(path.join(REPO, API_FILE), "utf8").replace(/\r\n/g, "\n"), generateApi(real), "the checked-in API description is what the sources say");
  const dir = mkTmp("tl-api-broken-");
  makeBrokenTree(real, REPO, dir);
  const r = one(dir, "api-v1");
  assert.equal(r.ok, false); assert.match(msgs(r), /method TLBall\.shoot changed: it was `func shoot\(impulse: Vector3\) -> void`, it is `func shoot\(\) -> void`/);
});

test("rules are data: an unknown checker name fails loudly, a new rule needs no code", () => {
  const root = withIndex(base());
  const r = runRules({ root, rules: [{ id: "x", severity: "error", checker: "nope" }] }).results[0];
  assert.equal(r.ok, false); assert.match(msgs(r), /unknown checker 'nope'/);
  const r2 = runRules({ root, rules: [{ id: "tight-size", severity: "ratchet", checker: "sizeRatchet", params: { budget: 3 } }] }).results[0];
  assert.equal(r2.ok, false);
});

test("command: --update-baseline then a clean run; a grown file fails afterwards", async () => {
  const lines = (n) => Array.from({ length: n }, (_, i) => `var v${i}`).join("\n") + "\n";
  const f = base(); f["engine/kernel/api/big.gd"] = lines(700);
  const root = withIndex(f);
  const quiet = async (fn) => { const o = console.log; const out = []; console.log = (s) => out.push(String(s)); try { return { code: await fn(), out }; } finally { console.log = o; } };
  assert.equal((await quiet(() => archCmd([], {}, root))).code, 1);
  const upd = await quiet(() => archCmd(["--update-baseline"], {}, root));
  assert.match(upd.out.join("\n"), /size engine\/kernel\/api\/big\.gd: - -> 700/);
  const green = await quiet(() => archCmd([], {}, root));
  assert.equal(green.code, 0); assert.equal(JSON.parse(green.out.at(-1)).schema, "tl.devx/1");
  fs.appendFileSync(path.join(root, "engine/kernel/api/big.gd"), "var more\n");
  const red = await quiet(() => archCmd([], {}, root));
  assert.equal(red.code, 1); assert.equal(JSON.parse(red.out.at(-1)).ok, false);
});

test("real tree: green, under 5 s, grandfathered items are exactly the documented ones, index is stable", async () => {
  const t0 = Date.now();
  const { results } = runRules({ root: REPO });
  assert.ok(Date.now() - t0 < 5000);
  for (const r of results) assert.ok(r.ok, `${r.rule.id}: ${r.findings.map((f) => `${f.file}:${f.line ?? ""} ${f.message}`).join("; ")}`);
  const io = runRules({ root: REPO, only: [] }).io;
  assert.equal(generateIndex(io), generateIndex(io));
  assert.equal(fs.readFileSync(path.join(REPO, INDEX_FILE), "utf8"), generateIndex(io));
});

test("gate step: shape and a green real-tree run", async () => {
  const s = await import("../lib/gate/steps/arch.mjs");
  assert.equal(s.id, "arch"); assert.deepEqual(s.tiers, ["fast", "full"]);
  assert.deepEqual(s.paths, ["engine/**", "contracts/**", "devx/**", "docs/generated/**", "context-map.json", "docs/OWNERSHIP.md", "docs/reports/**", "briefs/**"]);
  const r = await s.run({});
  assert.equal(r.ok, true, r.detail);
});

// WP-06-03 (lane ladder, night of 2 Dec): rule tests-reachable.
test("tests-reachable: every way a bot file is reached passes; an unreached one, a bad hand and a missing extends fail", () => {
  const P = "engine/packs/g", T = "engine/templates/t";
  const files = { ...base(),
    [`${P}/pack.json`]: JSON.stringify({ tests: ["tests/bot_a.gd", "tests/bot_ladder_pro_regular.gd"] }),
    [`${P}/tests/bot_a.gd`]: 'extends "rink_bot.gd"\nvar m = preload("metrics.gd")\n',
    [`${P}/tests/rink_bot.gd`]: "extends Node\n",
    [`${P}/tests/metrics.gd`]: "extends RefCounted\n",
    [`${P}/tests/bot_ladder_pro_regular.gd`]: 'extends "support/pilot.gd"\n',
    [`${P}/tests/bot_ladder_rookie_idle.gd`]: 'extends "support/pilot.gd"\n',
    [`${P}/tests/support/pilot.gd`]: "extends Node\n",
    [`${P}/tests/bot_hint.gd`]: "extends Node\n# same bytes as the template's\n",
    [`${P}/tests/bot_sheet.gd`]: "extends Node\n",
    [`${P}/scripts/main.gd`]: 'extends Node\nfunc f(ctx):\n\tctx.load_script("tests/bot_loaded.gd")\n',
    [`${P}/tests/bot_loaded.gd`]: "extends Node\n",
    [`${T}/pack.json`]: JSON.stringify({ tests: [] }),
    [`${T}/tests/bot_hint.gd`]: "extends Node\n# same bytes as the template's\n",
    "engine/tools/selftest.d/999-x.sh": 'check x 0 bot --pack=$P --test=tests/bot_sheet.gd\ncheck y 0 bot --pack=$T --test=tests/bot_hint.gd\n' };
  const root = withIndex(files);
  let r = one(root, "tests-reachable");
  assert.ok(r.ok, msgs(r));
  assert.match(r.notes[0], /^2 ladder cells in 2 pack folders; 1 not listed/);
  const red = withIndex({ ...files,
    [`${P}/tests/bot_orphan.gd`]: "extends Node\n",
    [`${P}/tests/bot_ladder_pro_expert.gd`]: 'extends "support/pilot.gd"\n',
    [`${P}/tests/bot_ladder_ace_sharp.gd`]: 'extends "support/gone.gd"\n',
    [`${P}/tests/bot_drift.gd`]: "extends Node\n# not the template's bytes\n",
    [`${T}/tests/bot_drift.gd`]: "extends Node\n" });
  r = one(red, "tests-reachable");
  assert.equal(r.ok, false);
  assert.deepEqual(r.findings.map((f) => f.file).sort(), [`${P}/tests/bot_drift.gd`, `${P}/tests/bot_ladder_ace_sharp.gd`, `${P}/tests/bot_ladder_pro_expert.gd`, `${P}/tests/bot_orphan.gd`, `${T}/tests/bot_drift.gd`]);
  assert.match(msgs(r), /hand must be one of idle, newcomer, regular, sharp, perfect .*'expert'/);
  assert.match(msgs(r), /extends "support\/gone\.gd", which does not exist/);
  assert.match(msgs(r), /nothing runs this bot/);
});

// WP-06-11: determinism-sources and case-wall; one positive and one negative fixture per sub-rule.
test("determinism-sources (a): the global generator in kernel-side code fails; ctx.rng, a receiver and examples/ pass", () => {
  const ok = withIndex({ ...base(),
    "engine/kernel/world/w.gd": "extends Node\nfunc f(ctx):\n\tvar r = ctx.rng.randf()\n\tvar s = rng.randi_range(1, 2)\n\t# randf() in a comment\n\tvar t = \"randi() in a string\"\n",
    "engine/kernel/examples/ex_a/scripts/main.gd": "extends Node\nfunc f():\n\treturn randf()\n" });
  assert.ok(one(ok, "determinism-sources").ok, msgs(one(ok, "determinism-sources")));
  const red = withIndex({ ...base(), "engine/cores/c/a.gd": "extends Node\nfunc f(a):\n\tvar x = randf()\n\trandomize()\n\ta.shuffle()\n\treturn a.pick_random()\n" });
  const r = one(red, "determinism-sources");
  assert.equal(r.ok, false);
  assert.deepEqual(r.findings.map((f) => f.line), [3, 4, 5, 6]);
  assert.match(msgs(r), /randf\( draws from the global random generator/);
  assert.match(msgs(r), /\.shuffle\(/);
});

test("determinism-sources (b): the viewport's space in kernel api/world code fails; tl_context.gd and a case are exempt", () => {
  const Q = "extends Node\nfunc f():\n\treturn get_world_3d().direct_space_state\n";
  const ok = withIndex({ ...base(), "engine/kernel/api/tl_context.gd": Q, "engine/kernel/world/probe_case.gd": Q, "engine/ui/u.gd": Q });
  assert.ok(one(ok, "determinism-sources").ok, msgs(one(ok, "determinism-sources")));
  const red = withIndex({ ...base(), "engine/kernel/feel/f.gd": Q, "engine/kernel/api/tl_x.gd": "extends Node\nfunc g():\n\tvar s = get_world_3d().space\n" });
  const r = one(red, "determinism-sources");
  assert.equal(r.ok, false);
  assert.deepEqual(r.findings.map((f) => `${f.file}:${f.line}`).sort(), ["engine/kernel/api/tl_x.gd:3", "engine/kernel/feel/f.gd:3"]);
  assert.match(msgs(r), /asks the viewport's physics space/);
});

test("determinism-sources (c): a RandomNumberGenerator never seeded in its file fails; one seeded (seed or state) passes", () => {
  const ok = withIndex({ ...base(),
    "engine/templates/t/scripts/a.gd": "extends Node\nvar rng := RandomNumberGenerator.new()\nfunc _ready():\n\trng.seed = 7\n",
    "engine/ui/b.gd": "extends Node\nvar r = RandomNumberGenerator.new()\nfunc f(s):\n\tr.state = s\n" });
  assert.ok(one(ok, "determinism-sources").ok, msgs(one(ok, "determinism-sources")));
  const red = withIndex({ ...base(), "engine/kits/k.gd": "extends RefCounted\nvar rng = RandomNumberGenerator.new()\nfunc f():\n\treturn rng.seed == 3\n" });
  const r = one(red, "determinism-sources");
  assert.equal(r.ok, false);
  assert.deepEqual(r.findings.map((f) => `${f.file}:${f.line}`), ["engine/kits/k.gd:2"]);
  assert.match(msgs(r), /never seeded in this file draws from the clock/);
});

test("case-wall: production code that loads a test case fails; a case loading a case, or production loading production, passes", () => {
  const ok = withIndex({ ...base(),
    "engine/kernel/world/build/build_case.gd": "extends Node\nconst O = preload(\"res://kernel/world/build/build_oracle.gd\")\n",
    "engine/kernel/world/walks/walk_case_b.gd": "extends Node\nconst W = preload(\"res://kernel/world/walks/walk_case.gd\")\n",   // a case in parts
    "engine/kernel/world/pack.gd": "extends Node\nconst L = preload(\"res://kernel/runner/lint.gd\")\n" });
  assert.ok(one(ok, "case-wall").ok, msgs(one(ok, "case-wall")));
  const red = withIndex({ ...base(),
    "engine/boot/main.gd": "extends Node\nconst C = preload(\"res://kernel/world/build/build_case.gd\")\nvar f = load(\"res://kernel/fixtures/x.gd\")\n",
    "engine/ui/panel.gd": "extends Node\nvar b = load(\"res://kernel/bugfix_37.gd\")\n" });
  const r = one(red, "case-wall");
  assert.equal(r.ok, false);
  assert.deepEqual(r.findings.map((f) => `${f.file}:${f.line}`).sort(), ["engine/boot/main.gd:2", "engine/boot/main.gd:3", "engine/ui/panel.gd:2"]);
  assert.match(msgs(r), /production code loads a test case/);
});
