// The style key table (engine/style/schema/keys.json, challenge-2026-12-01 style-A), without Godot: every key of every
// section of the shipped style files and the hall post file is in the table or is a uniform of that section's shaders;
// every table key GDScript reads is read somewhere in engine/ (except those marked unread); each rule fails on an
// injected fault (in-memory copies, never repo files).
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { REPO } from "../lib/ctx.mjs";

const STYLE = path.join(REPO, "engine/style");
const STYLE_FILES = ["style.json", "style_crisp.json", "style_diorama.json", "style_overcast.json"];
const NOT_KEYED = new Set(["name", "palette", "mat", "day"]);   // checked by TLStyle.check itself and day/style_day.gd
const readJson = (p) => JSON.parse(fs.readFileSync(p, "utf8"));

/** The uniforms a material can set, as style_keys.gd reads them: not global, not instance, no sampler; includes followed. */
function uniforms(shader, seen = new Set()) {
  const file = shader.startsWith("res://") ? path.join(REPO, "engine", shader.slice(6))
    : path.isAbsolute(shader) ? shader : path.join(STYLE, "shaders", shader + ".gdshader");
  if (seen.has(file) || !fs.existsSync(file)) return [];
  seen.add(file);
  const text = fs.readFileSync(file, "utf8");
  const out = [];
  for (const m of text.matchAll(/^\s*uniform\s+(\w+)\s+(\w+)/gm)) if (!m[1].startsWith("sampler") && !out.includes(m[2])) out.push(m[2]);
  for (const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)) {
    const inc = m[1].startsWith("res://") ? m[1] : path.join(path.dirname(file), m[1]);
    for (const u of uniforms(inc, seen)) if (!out.includes(u)) out.push(u);
  }
  return out;
}

function engineTexts() {
  const out = [];
  (function walk(d) {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      const p = path.join(d, e.name);
      if (e.isDirectory()) { if (e.name !== ".godot" && p !== path.join(STYLE, "schema")) walk(p); }
      else if (/\.(gd|gdshader|gdshaderinc)$/.test(e.name)) out.push(fs.readFileSync(p, "utf8"));
    }
  })(path.join(REPO, "engine"));
  return out;
}

function realInputs() {
  const styles = {};
  for (const f of STYLE_FILES) styles[f] = readJson(path.join(STYLE, f));
  return { table: readJson(path.join(STYLE, "schema/keys.json")), styles, hall: readJson(path.join(STYLE, "hall_post.json")), uniforms };
}

/** Every problem line the table has against the style files, the hall file and the shaders. */
function problems({ table, styles, hall, uniforms: uni }, texts = null) {
  const out = [];
  const secs = table.sections;
  const allowed = (sec) => new Set([...Object.keys(secs[sec].keys), ...(secs[sec].shaders || []).flatMap((s) => uni(s))]);
  for (const [f, d] of Object.entries(styles)) {
    for (const [sec, body] of Object.entries(d)) {
      if (NOT_KEYED.has(sec) || sec.startsWith("_")) continue;
      if (!secs[sec]) { out.push(`${f}: section ${sec} is not in the key table`); continue; }
      const ok = allowed(sec);
      for (const k of Object.keys(body)) if (!k.startsWith("_") && !ok.has(k)) out.push(`${f}: ${sec}.${k} is not in the key table nor a uniform of ${(secs[sec].shaders || []).join(", ") || "(no shader)"}`);
    }
    for (const [ph, p] of Object.entries(d.day || {})) for (const [sec, body] of Object.entries(p)) {
      if (sec === "lamps") continue;
      for (const k of Object.keys(body)) if (!secs[sec]?.keys[k]?.day) out.push(`${f}: day.${ph}.${sec}.${k} is not a day key of the table`);
    }
  }
  for (const sec of ["grade", "ink"]) for (const k of Object.keys(hall[sec] || {})) if (!secs[sec].keys[k]?.hall) out.push(`hall_post.json: ${sec}.${k} is not a hall key of the table`);
  for (const k of Object.keys(hall)) if (!["note", "grade", "ink"].includes(k)) out.push(`hall_post.json: unknown key ${k}`);
  for (const [sec, s] of Object.entries(secs)) {
    const us = new Set((s.shaders || []).flatMap((x) => uni(x)));
    if (s.shaders && us.size === 0) out.push(`${sec}: its shaders ${s.shaders.join(", ")} declare no uniform`);
    for (const [k, e] of Object.entries(s.keys)) {
      if (s.shaders && e.uniform !== false && !us.has(k)) out.push(`${sec}.${k}: listed under a shader section but no uniform of ${s.shaders.join(", ")} (mark it "uniform": false if GDScript reads it)`);
      if (!s.shaders && !e.type) out.push(`${sec}.${k}: a key GDScript reads has no type`);
      if (e.range && !(e.range.length === 2 && e.range[0] <= e.range[1])) out.push(`${sec}.${k}: range ${JSON.stringify(e.range)}`);
      if (e.day_range && !e.day) out.push(`${sec}.${k}: a day_range on a key no day phase may name`);
    }
  }
  if (texts) {
    for (const [sec, s] of Object.entries(secs)) for (const [k, e] of Object.entries(s.keys)) {
      if (s.shaders && e.uniform !== false) continue;          // a uniform: the shader reads it
      const re = new RegExp(`["']${k}["']`);
      const read = texts.some((t) => re.test(t));
      if (!read && !e.unread) out.push(`${sec}.${k}: read by no .gd or .gdshader in engine/ (a dead key; mark it "unread" only when a pinned file keeps it)`);
      if (read && e.unread) out.push(`${sec}.${k}: marked unread but engine/ reads it`);
    }
  }
  return out;
}

test("the shipped style files, the hall file and the shaders agree with the key table", () => {
  assert.deepEqual(problems(realInputs(), engineTexts()), []);
});

test("fog.height_falloff is the one unread key, and it is in every shipped file", () => {
  const { table, styles } = realInputs();
  const unread = Object.entries(table.sections).flatMap(([sec, s]) => Object.entries(s.keys).filter(([, e]) => e.unread).map(([k]) => `${sec}.${k}`));
  assert.deepEqual(unread, ["fog.height_falloff"]);
  for (const d of Object.values(styles)) assert.ok("height_falloff" in d.fog);
});

test("a typo in a uniform section and in a GDScript section is found", () => {
  const inp = realInputs();
  inp.styles["style_crisp.json"].ink.near_pxx = 5.0;
  inp.styles["style_crisp.json"].toon.shade_kk = 0.5;
  const p = problems(inp);
  assert.equal(p.length, 2, p.join("\n"));
  assert.ok(p.some((l) => /ink\.near_pxx/.test(l)), p.join("\n"));
  assert.ok(p.some((l) => /toon\.shade_kk/.test(l)), p.join("\n"));
});

test("a typo in a day phase and in the hall file is found", () => {
  const inp = realInputs();
  inp.styles["style_crisp.json"].day.night.toon.shade_kk = 0.5;
  inp.hall.ink.fade_nearr = 1;
  const p = problems(inp);
  assert.equal(p.length, 2, p.join("\n"));
});

test("a uniform section derives its keys: a new uniform is accepted with no line, a removed one leaves a stale entry", () => {
  const inp = realInputs();
  inp.styles["style_crisp.json"].ink.new_knob = 1.0;
  const withKnob = (s) => (s === "ink_post" ? [...uniforms(s), "new_knob"] : uniforms(s));
  assert.deepEqual(problems({ ...inp, uniforms: withKnob }), []);
  const withoutOuter = (s) => uniforms(s).filter((u) => u !== "outer_px");
  assert.ok(problems({ ...realInputs(), uniforms: withoutOuter }).some((l) => l.startsWith("ink.outer_px:")));
});

test("a table key nothing reads is a dead key; an unread mark on a read key is wrong", () => {
  const inp = realInputs();
  inp.table.sections.detail.keys.zz_never_read = { type: "number" };
  inp.table.sections.fog.keys.density.unread = true;
  const p = problems(inp, engineTexts());
  assert.ok(p.some((l) => l.startsWith("detail.zz_never_read:")), p.join("\n"));
  assert.ok(p.some((l) => l.startsWith("fog.density: marked unread")), p.join("\n"));
});
