// Engine sound where it lies (contracts/ASSETS.md, amendment of 2026-12-07): the engine/**/audio/ path rule, hygiene in
// those folders, and the bulk register. Temp-dir fixtures. Run: node --test devx/test/assets-audio.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import * as ctx from "../lib/ctx.mjs";
import { isEngineAudioPath, checkOrigin, findEngineAudioDirs, checkSoundTree } from "../lib/assets/hygiene.mjs";
import { checkAssets } from "../lib/assets/check.mjs";
import { addAsset, addAssets } from "../lib/assets/add.mjs";
import { serializeManifest, readJson } from "../lib/assets/model.mjs";
import { mkTmp } from "./tmp.mjs";

const OGG = Buffer.concat([Buffer.from("OggS\0\x02"), Buffer.alloc(64, 7)]);
const BANK = "engine/kernel/audio";
const RINK = "engine/cores/rink/audio";

/** A repo-like root: real budgets, an empty manifest, sound folders holding one ogg each, with code and sidecars beside them. */
function fixture() {
  const root = mkTmp("tl-assets-audio-");
  fs.mkdirSync(path.join(root, "assets"), { recursive: true });
  fs.copyFileSync(path.join(ctx.REPO, "assets", "budgets.json"), path.join(root, "assets", "budgets.json"));
  fs.writeFileSync(path.join(root, "assets", "manifest.json"), serializeManifest({ schema: "tl.assets/1", assets: [] }));
  const put = (rel, bytes) => { fs.mkdirSync(path.dirname(path.join(root, rel)), { recursive: true }); fs.writeFileSync(path.join(root, rel), bytes); };
  put(`${BANK}/win_v0.ogg`, OGG);
  put(`${BANK}/win_v0.ogg.import`, "[remap]\n");
  put(`${RINK}/sfx/Goal_A.ogg`, OGG);
  put(`${RINK}/rink_audio.gd`, "extends Node\n");
  put(`${RINK}/audio.json`, "{}");
  put("engine/.godot/imported/audio/x.ogg", OGG); // dot folders are Godot's cache, not shipped files
  return { root, put };
}
const opts = (id, extra = {}) => ({ id, kind: "audio", owner: "engine", license: "owner", tool: "test", author: "thirdjam", ...extra });
const registerBoth = (root) => addAssets({ root, items: [
  { file: `${BANK}/win_v0.ogg`, opts: opts("engine.audio.win_v0") },
  { file: `${RINK}/sfx/Goal_A.ogg`, opts: opts("engine.rink.sfx.goal_a") },
] });
const problems = (root) => Object.entries(checkAssets({ root }).problems).flatMap(([s, l]) => l.map((p) => `${s}: ${p}`));

test("isEngineAudioPath: any folder named audio below engine/, a file inside it", () => {
  for (const ok of [`${BANK}/x.ogg`, `${RINK}/sfx/x.ogg`, `${RINK}/vo/deep/x.wav`, "engine/audio/x.ogg"]) assert.equal(isEngineAudioPath(ok), true, ok);
  for (const no of ["assets/engine/x.ogg", "engine/kernel/x.ogg", BANK, "engine/kernel/audio_x/y.ogg", "engine/../audio/y.ogg",
    "engine\\kernel\\audio\\x.ogg", "/engine/kernel/audio/x.ogg", "C:/r/engine/kernel/audio/x.ogg", "audio/x.ogg", "x/engine/audio/y.ogg", "", null]) {
    assert.equal(isEngineAudioPath(no), false, String(no));
  }
});

test("checkOrigin: engine audio may lie in engine/**/audio/, nothing else may", () => {
  assert.deepEqual(checkOrigin({ origin: `${BANK}/x.ogg`, owner: "engine", kind: "audio" }), []);
  assert.deepEqual(checkOrigin({ origin: "assets/engine/x.ogg", owner: "engine", kind: "audio" }), []);
  assert.match(checkOrigin({ origin: `${BANK}/x.ogg`, owner: "game.test_pack", kind: "audio" }).join(), /only kind 'audio' owned by 'engine'/);
  assert.match(checkOrigin({ origin: `${BANK}/x.glb`, owner: "engine", kind: "mesh" }).join(), /only kind 'audio' owned by 'engine'/);
  assert.match(checkOrigin({ origin: "engine/kernel/x.ogg", owner: "engine", kind: "audio" }).join(), /outside the owner's directory/);
  assert.match(checkOrigin({ origin: `${BANK}/../x.ogg`, owner: "engine", kind: "audio" }).join(), /'\.\.'/);
});

test("findEngineAudioDirs and checkSoundTree: sound files only, sidecars and code left alone, dot folders skipped", () => {
  const { root } = fixture();
  assert.deepEqual(findEngineAudioDirs(root), [RINK, BANK]);
  const t = checkSoundTree(path.join(root, RINK));
  assert.deepEqual(t.files, ["sfx/Goal_A.ogg"]);
  assert.deepEqual(t.problems, []);
});

test("red: an unregistered sound file in an engine audio folder fails hygiene; registered, the folder passes", () => {
  const { root } = fixture();
  const before = problems(root);
  assert.ok(before.some((p) => /^hygiene: engine\/kernel\/audio\/win_v0\.ogg: sound file is not registered/.test(p)), before.join("\n"));
  assert.ok(before.some((p) => /^hygiene: engine\/cores\/rink\/audio\/sfx\/Goal_A\.ogg: sound file is not registered/.test(p)), before.join("\n"));
  assert.equal(before.length, 2, before.join("\n")); // the .gd, the .json, the .import and the .godot cache are not assets
  const r = registerBoth(root);
  assert.ok(r.ok, r.errors.join("\n"));
  assert.deepEqual(problems(root), []);
});

test("a changed byte in a registered engine sound fails files", () => {
  const { root } = fixture();
  assert.ok(registerBoth(root).ok);
  const f = path.join(root, BANK, "win_v0.ogg");
  const b = fs.readFileSync(f); b[10] ^= 0xff; fs.writeFileSync(f, b);
  assert.ok(problems(root).some((p) => /^files: engine\.audio\.win_v0: hash mismatch/.test(p)), problems(root).join("\n"));
});

test("hygiene in engine audio folders: a foreign sound extension, executable bytes, a link", (t) => {
  const { root, put } = fixture();
  assert.ok(registerBoth(root).ok);
  put(`${BANK}/odd.flac`, OGG);
  put(`${RINK}/sfx/evil.ogg`, Buffer.concat([Buffer.from("MZ"), Buffer.alloc(32)]));
  const p = problems(root);
  assert.ok(p.some((x) => /odd\.flac: extension '\.flac' is not allowed for kind 'audio'/.test(x)), p.join("\n"));
  assert.ok(p.some((x) => /sfx\/evil\.ogg: content is a Windows executable/.test(x)), p.join("\n"));
  try { fs.symlinkSync(path.join(root, BANK, "win_v0.ogg"), path.join(root, BANK, "link.ogg")); } catch { t.diagnostic("symlinks need privileges here: link case skipped"); return; }
  assert.ok(problems(root).some((x) => /link\.ogg: is a symbolic link/.test(x)));
});

test("a registered engine sound over its budget is reported once, by its id", () => {
  const { root } = fixture();
  assert.ok(registerBoth(root).ok);
  const m = readJson(path.join(root, "assets", "manifest.json"));
  const b = readJson(path.join(root, "assets", "budgets.json"));
  b.tiers.engine.kinds.audio.maxBytes = 10;
  fs.writeFileSync(path.join(root, "assets", "budgets.json"), JSON.stringify(b));
  const p = problems(root);
  assert.equal(p.filter((x) => /^hygiene: .*win_v0.*exceeds/.test(x)).length, 1, p.join("\n"));
  assert.equal(m.assets.length, 2);
});

test("addAssets is all or nothing; addAsset refuses a pack-owned or non-audio file in an engine audio folder", () => {
  const { root } = fixture();
  const mpath = path.join(root, "assets", "manifest.json");
  const before = fs.readFileSync(mpath, "utf8");
  const r = addAssets({ root, items: [
    { file: `${BANK}/win_v0.ogg`, opts: opts("engine.audio.win_v0") },
    { file: `${RINK}/sfx/Goal_A.ogg`, opts: opts("engine.rink.sfx.goal_a", { owner: "game.test_pack" }) },
  ] });
  assert.equal(r.ok, false);
  assert.match(r.errors.join(), /engine\.rink\.sfx\.goal_a: .*only kind 'audio' owned by 'engine'/);
  assert.equal(fs.readFileSync(mpath, "utf8"), before);
  const m = addAsset({ root, file: `${BANK}/win_v0.ogg`, opts: opts("engine.audio.win_v0", { kind: "data" }) });
  assert.equal(m.ok, false);
  assert.match(m.errors.join(), /only kind 'audio' owned by 'engine'/);
  const ok = addAsset({ root, file: `${BANK}/win_v0.ogg`, opts: opts("engine.audio.win_v0") });
  assert.ok(ok.ok, ok.errors.join());
  assert.equal(ok.entry.origin, `${BANK}/win_v0.ogg`);
  assert.equal(ok.entry.source, "imported");
  const dup = addAsset({ root, file: `${RINK}/sfx/Goal_A.ogg`, opts: opts("engine.rink.sfx.goal_a") });
  assert.ok(dup.ok);
  assert.match(dup.warnings.join(), /^same bytes as 'engine\.audio\.win_v0'/);
});

test("the committed manifest registers every engine sound file, each with license owner and a tool", () => {
  const m = readJson(path.join(ctx.REPO, "assets", "manifest.json"));
  const audio = m.assets.filter((e) => e.kind === "audio" && e.owner === "engine" && isEngineAudioPath(e.origin));
  const onDisk = findEngineAudioDirs(ctx.REPO).flatMap((d) => checkSoundTree(path.join(ctx.REPO, d)).files.map((f) => `${d}/${f}`));
  assert.deepEqual(audio.map((e) => e.origin).sort(), onDisk.sort());
  for (const e of audio) {
    assert.equal(e.license, "owner", e.id);
    assert.equal(e.source, "imported", e.id);
    assert.match(e.id, e.origin.startsWith(BANK + "/") ? /^engine\.audio\.[a-z0-9_]+$/ : /^engine\.rink\.[a-z0-9_.]+$/);
  }
});
