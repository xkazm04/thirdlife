// WP-09-04 (night of 2 Dec, plan 09 F9): a prompt cannot silently lose a section, cannot quote a verdict that moved, and
// a builder reads the API the Verifier will run. (a), (b) and (c) failed on main (section 6 vanished; the duel's excerpt
// said "slop" whatever the owner said; ref/API.md stayed as cut).
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { cleanup, tempDir } from "./helpers.js";
import { missingSections, qualityText } from "../roomtext.js";
import { HOUSE_ENGINE, houseExcerpt, researchSections, templateOf } from "../templates.js";
import { houseStanding, readHouses } from "../house.js";
import { prepareReference, referenceOf } from "../reference.js";
import { PROMPT_SECTIONS, printSources, promptSources } from "../promptsrc.js";
import { REPO_ROOT } from "../paths.js";

after(cleanup);

test("sources (a): a handbook without section 6 says so in the prompt, and missingSections names it", () => {
  const dir = tempDir("srcs");
  const file = path.join(dir, "GAME-QUALITY.md");
  fs.writeFileSync(file, "# Handbook\n\n## 2. Feel numbers at 60 Hz\nhit-stop 3 to 6 frames\n\n## 7. Roles\nPlanner:\nname the bar\nBuilder:\nbuild it\n");
  const text = qualityText(["2", "6"], file);
  assert.match(text, /## 2\. Feel numbers at 60 Hz\nhit-stop 3 to 6 frames/);
  assert.match(text, /\(section 6 of .*GAME-QUALITY\.md was not found\)/);
  assert.deepEqual(missingSections(["2", "6", "7:Planner", "7:Critic", "## 7.", "### 9.1"], file), ["6", "7:Critic", "### 9.1"]);
  assert.match(qualityText(["7:Critic"], file), /\(section 7:Critic of .* was not found\)/, "a missing role block is said too");
  assert.deepEqual(missingSections(["2"], path.join(dir, "nope.md")), ["2"], "a missing file misses everything");
  assert.match(researchSections("GAME-QUALITY.md", ["## 2.", "## 9."], dir), /\(section "## 9\." of GAME-QUALITY\.md was not found\)/);
});

test("sources (b): the house game's standing is data: a duel marked accepted is never called slop; rejected says who and when", () => {
  const duel = templateOf("duel");
  assert.ok(duel?.house !== undefined);
  const dir = tempDir("houses");
  const accepted = path.join(dir, "houses.json");
  fs.writeFileSync(accepted, JSON.stringify({ schema: "tl.foreman.houses/1", houses: [{ pack: "duel", standing: "accepted", date: "2026-12-02", words: "test" }] }));
  const text = houseExcerpt(duel, "design", HOUSE_ENGINE, accepted);
  assert.ok(text.length > 0);
  // the README body names a slop-list id ("slop id `recoloured_rivals`"): a list item, not a verdict on the game
  assert.doesNotMatch(text, /slop(?! id)/i);
  assert.doesNotMatch(houseExcerpt(duel, "builder", HOUSE_ENGINE, accepted), /slop/i);
  assert.match(text, /Where it stands: the owner accepted how it plays \(2026-12-02\)/);
  assert.match(houseExcerpt(duel, "design"), /Where it stands: a working base on this engine, not the quality bar: the owner played it and rejected it \(2026-11-22\)/);
  assert.equal(houseStanding("robot_soccer"), "no person has played it yet: its figures are scripted hands'");
  assert.equal(houseStanding("hokej"), "the owner accepted how it plays (2026-11-24)");
  fs.writeFileSync(accepted, JSON.stringify({ schema: "tl.foreman.houses/1", houses: [{ pack: "duel", standing: "accepted", date: "2026-12-02", words: "x", verdict: "y" }] }));
  assert.throws(() => readHouses(accepted), /unknown key "verdict"/);
  const packs = readHouses().map((h) => h.pack);
  for (const p of ["duel", "hockey", "hokej", "robot_soccer", "half_court", "bumper_kart_football", "shield_wall", "arsenal_hockey", "biplane_duel"]) assert.ok(packs.includes(p), p);
});

test("sources (c): a job whose ref/API.md is one line gets the engine's after prepareReference, and REFRESHED.txt names it", () => {
  const engine = path.join(REPO_ROOT, "engine");
  const ref = path.join(tempDir("refresh"), "ref");
  fs.mkdirSync(ref, { recursive: true });
  fs.writeFileSync(path.join(ref, "API.md"), "# old API\n");
  const cards = path.join(ref, "cards");
  fs.mkdirSync(cards);
  fs.writeFileSync(path.join(cards, "old.json"), "{}");
  const names = prepareReference(ref, referenceOf(engine));
  assert.ok(names.includes("API.md"), names.join(", "));
  assert.ok(fs.readFileSync(path.join(ref, "API.md")).equals(fs.readFileSync(path.join(engine, "kernel", "API.md"))));
  assert.match(fs.readFileSync(path.join(ref, "REFRESHED.txt"), "utf8"), /^\d{4}-\d{2}-\d{2}T\S+ API\.md/);
  assert.deepEqual(fs.readdirSync(cards), ["old.json"], "cards stay as cut");
  assert.deepEqual(prepareReference(ref, referenceOf(engine)), [], "nothing differs the second time");
  assert.equal(fs.readFileSync(path.join(ref, "REFRESHED.txt"), "utf8").trim().split("\n").length, 1, "no line when nothing was copied");
});

test("sources (d): every section every prompt pastes resolves in today's documents; the table names role, file, heading and size", () => {
  const rows = promptSources();
  assert.ok(rows.length > 20);
  for (const [role, s] of Object.entries(PROMPT_SECTIONS)) for (const h of [...s.quality, ...s.method]) assert.ok(rows.some((r) => r.role === role && r.heading === h), `${role} ${h}`);
  const missing = rows.filter((r) => !r.found);
  assert.deepEqual(missing.map((r) => `${r.role}: ${r.file} ${r.heading}`), [], "a section a prompt pastes is missing from its document");
  assert.ok(rows.every((r) => r.chars > 0));
  const out: string[] = [];
  assert.equal(printSources((s) => out.push(s)), 0);
  assert.match(out.at(-1) ?? "", /^\d+ section\(s\), every one found$/);
  const lost = tempDir("lost-docs");
  const err: string[] = [];
  assert.equal(printSources((s) => err.push(s), lost), 1, "documents that are gone: exit 1");
  assert.match(err.join("\n"), /MISSING/);
});
