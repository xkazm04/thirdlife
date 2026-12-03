// WP-09-11 (night of 2 Dec, plan 09 F3, decision 3): the critic's gate is data, and existing looks can be set side by
// side by group. Red on main 699615f6: with slop listed as notes only the look was still NOT ok (there was no gate file).
import { test, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { cleanup, tempDir } from "./helpers.js";
import { FakeBuilder } from "../builder/fake.js";
import { critic, readCriticGate } from "../designer.js";
import { calibrate, readLook } from "../cli_calibrate.js";
import { main } from "../cli.js";

after(cleanup);

const rubric = [
  { id: "silhouette", text: "s" },
  { id: "readability", text: "r" },
  { id: "slop", text: "1.0 when no slop item is seen" },
];
const answer = { ok: false, scores: { silhouette: 0.8, readability: 0.8, slop: 0 }, notes: ["slop: recoloured_rivals, the three rivals are one fighter in three colours"] };
const gateFile = (notesOnly: string[]): string => {
  const f = path.join(tempDir("gate"), "critic-gate.json");
  fs.writeFileSync(f, JSON.stringify({ schema: "tl.foreman.critic-gate/1", threshold: 0.6, notes_only: notesOnly }));
  return f;
};

test("gate 1: with notes_only [slop] a look that fails only slop is ok, and its notes still name the slop finding; with the default file it is NOT ok", async () => {
  const fake = (): FakeBuilder => new FakeBuilder({ steps: [{ match: { role: "critic" }, json: answer }] });
  const lifted = await critic(fake(), ["/captures/a.png"], rubric, { gateFile: gateFile(["slop"]) });
  assert.ok(lifted.ok);
  assert.equal(lifted.value.ok, true);
  assert.equal(lifted.value.scores["slop"], 0, "still scored");
  assert.match(lifted.value.notes.join("\n"), /recoloured_rivals/);
  assert.match(lifted.value.notes.join("\n"), /slop 0 is under 0\.6: notes only \(data\/critic-gate\.json\), it does not decide the look/);
  const plain = await critic(fake(), ["/captures/a.png"], rubric);
  assert.ok(plain.ok);
  assert.equal(plain.value.ok, false, "the default gate changes nothing");
  assert.deepEqual(readCriticGate(), { threshold: 0.6, notes_only: [] });
});

test("gate 2: the gate file is checked (unknown keys, threshold range)", () => {
  const f = path.join(tempDir("gate-bad"), "g.json");
  fs.writeFileSync(f, JSON.stringify({ schema: "tl.foreman.critic-gate/1", threshold: 0.6, notes_only: [], slop: true }));
  assert.throws(() => readCriticGate(f), /unknown key "slop"/);
  fs.writeFileSync(f, JSON.stringify({ schema: "tl.foreman.critic-gate/1", threshold: 6, notes_only: [] }));
  assert.throws(() => readCriticGate(f), /threshold must be a number from 0 to 1/);
});

test("gate 3: critique-set sets existing looks side by side by group, says where ranges overlap, and writes calibration.md with a row per look", async () => {
  const root = tempDir("calib");
  const look = (dir: string, ok: boolean, scores: Record<string, number>): string => {
    const d = path.join(root, dir);
    fs.mkdirSync(d, { recursive: true });
    fs.writeFileSync(path.join(d, "critique.json"), JSON.stringify({ schema: "tl.foreman.critique/1", dry: true, ok, scores, notes: [] }));
    return d;
  };
  const job = path.join(root, "job-x", "reports");
  fs.mkdirSync(job, { recursive: true });
  fs.writeFileSync(path.join(job, "critic-a1-s9.json"), JSON.stringify({ schema: "tl.foreman.transcript/1" }));
  fs.writeFileSync(path.join(job, "critic-blockout-s5.json"), JSON.stringify({ schema: "tl.foreman.critique/1", ok: false, scores: { feel: 0.1, slop: 0 } }));
  fs.writeFileSync(path.join(job, "critic-greybox-s8.json"), JSON.stringify({ schema: "tl.foreman.critique/1", ok: false, scores: { feel: 0.3, slop: 0 } }));
  assert.deepEqual(readLook(path.join(root, "job-x")).scores, { feel: 0.3, slop: 0 }, "a job dir: its newest look with scores");
  const a = look("hockey", false, { feel: 0.3, slop: 0 });
  const b = look("hokej", true, { feel: 0.8, slop: 0 });
  const groups = JSON.stringify({ rejected: ["hockey", "job-x"], accepted: ["hokej"] });
  const out = path.join(root, "out");
  const said: string[] = [];
  assert.equal(await main(["critique-set", "--reports", [a, b, path.join(root, "job-x")].join(","), "--groups", groups, "--out", out], (s) => said.push(s)), 0);
  const md = fs.readFileSync(path.join(out, "calibration.md"), "utf8");
  assert.equal(md.split("\n").filter((l) => /^\| (hockey|hokej|job-x) \|/.test(l)).length, 3, "a row per look");
  assert.match(md, /^\| feel \| 0\.30 \/ 0\.30 \/ 0\.30 \(2\) \| 0\.80 \/ 0\.80 \/ 0\.80 \(1\) \| NO \(the item separates the groups here\) \|$/m);
  assert.match(md, /^\| slop \| 0\.00 \/ 0\.00 \/ 0\.00 \(2\) \| 0\.00 \/ 0\.00 \/ 0\.00 \(1\) \| yes \|$/m);
  assert.match(md, /proves nothing by itself/);
  const c = calibrate([{ name: "x", source: "s", scores: { slop: 0, feel: 0.9 } }], {}, { threshold: 0.6, notes_only: ["slop"] });
  assert.match(c.md, /^\| x \| - \| 0\.00 \| 0\.90 \| - \| ok \|$/m, "under a gate with slop as notes only, x would be ok");
  await assert.rejects(main(["critique-set", "--packs", "a", "--reports", a, "--out", out], () => {}), /filming new looks \(--packs\) is not built/);
});
