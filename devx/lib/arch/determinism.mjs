// WP-06-11: two static rules that hold laws the code already keeps (docs/plans/week-2026-12-01/06-code-quality.md, G3, G4, G6).
//   determinism-sources  kernel-side code (engine/kernel but its examples/, cores, templates, kits, rigs, style, ui, boot):
//     (a) no call to the global generator: randf( randi( randf_range( randi_range( randfn( randomize( without a receiver,
//         .shuffle( .pick_random(;
//     (b) in production files of kernel/api, world, feel, standin, dungeon: no get_world_3d().direct_space_state and no
//         get_world_3d().space (a kernel query asks the pack's own space: TLContext.space_state_of), except
//         engine/kernel/api/tl_context.gd, which holds the sanctioned fallback;
//     (c) a file that makes a RandomNumberGenerator.new( and never assigns .seed or .state (it would draw from the clock).
//   case-wall  a production .gd under engine/kernel, boot, ui, cores, kits, rigs, style may not load or preload a test case
//     (*_case.gd, *_probe.gd, *_oracle.gd, *_test.gd, bugfix_*.gd, selftest*.gd, or a file under fixtures/). A file so
//     named is itself a case and is exempt.
// Both read GDScript through stripGd (comments and strings blanked). No baseline: a real finding is fixed, not grandfathered.
import { lineAt, stripGd } from "./util.mjs";

const SOURCES = ["engine/kernel/", "engine/cores/", "engine/templates/", "engine/kits/", "engine/rigs/", "engine/style/", "engine/ui/", "engine/boot/"];
const SPACE_DIRS = ["engine/kernel/api/", "engine/kernel/world/", "engine/kernel/feel/", "engine/kernel/standin/", "engine/kernel/dungeon/"];
const SPACE_OK = ["engine/kernel/api/tl_context.gd"];
const WALL_DIRS = ["engine/kernel/", "engine/boot/", "engine/ui/", "engine/cores/", "engine/kits/", "engine/rigs/", "engine/style/"];

const GLOBAL_RNG = [
  [/(?<![\w.])(randf|randi|randf_range|randi_range|randfn|randomize)\s*\(/g, (m) => `${m[1]}(`],
  [/\.\s*(shuffle|pick_random)\s*\(/g, (m) => `.${m[1]}(`],
];
const SPACE = /get_world_3d\s*\(\s*\)\s*\.\s*(direct_space_state|space)\b/g;
const RNG_NEW = /\bRandomNumberGenerator\s*\.\s*new\s*\(/g;
const RNG_SEEDED = /\.\s*(seed|state)\s*=(?!=)/;

/** A file named or placed as a test case (G6): such a file may load other cases. */
export function isCase(file) {
  const name = file.slice(file.lastIndexOf("/") + 1);   // walk_case_b.gd: a case split in parts is a case
  return /_(case|probe|oracle|test)(_[a-z0-9]+)?\.gd$/.test(name) || /^bugfix_.*\.gd$/.test(name) || /^selftest.*\.gd$/.test(name) || /(^|\/)fixtures\//.test(file);
}
const gdUnder = (io, dirs, skip = () => false) => io.files.filter((f) => f.endsWith(".gd") && dirs.some((d) => f.startsWith(d)) && !skip(f));

export function determinismSources(io) {
  const findings = [];
  const files = gdUnder(io, SOURCES, (f) => f.startsWith("engine/kernel/examples/"));
  for (const f of files) {
    let code;
    try { code = stripGd(io.read(f)); } catch { continue; }
    for (const [re, label] of GLOBAL_RNG) {
      for (const m of code.matchAll(re)) {
        const line = lineAt(code, m.index);
        findings.push({ file: f, line, key: `${f}:${label(m)}`, message: `${label(m)} draws from the global random generator: use the pack's seeded generator (ctx.rng) or a RandomNumberGenerator seeded from ctx.seed` });
      }
    }
    if (SPACE_DIRS.some((d) => f.startsWith(d)) && !SPACE_OK.includes(f) && !isCase(f)) {
      for (const m of code.matchAll(SPACE)) {
        findings.push({ file: f, line: lineAt(code, m.index), key: `${f}:space`, message: `get_world_3d().${m[1]} asks the viewport's physics space: a kernel query asks the pack's own space (TLContext.space_state_of)` });
      }
    }
    if (!RNG_SEEDED.test(code)) {
      for (const m of code.matchAll(RNG_NEW)) {
        findings.push({ file: f, line: lineAt(code, m.index), key: `${f}:unseeded`, message: "a RandomNumberGenerator that is never seeded in this file draws from the clock: set its .seed (from ctx.seed or a constant), or use ctx.rng" });
      }
    }
  }
  return { findings, notes: [`${files.length} kernel-side GDScript files read`] };
}

const LOADS = /\b(preload|load)\s*\(\s*"([^"]+)"/g;

export function caseWall(io) {
  const findings = [];
  const files = gdUnder(io, WALL_DIRS, isCase);
  for (const f of files) {
    let code;
    try { code = stripGd(io.read(f), true); } catch { continue; }
    for (const m of code.matchAll(LOADS)) {
      const target = m[2];
      if (!target.endsWith(".gd") || !isCase(target)) continue;
      findings.push({ file: f, line: lineAt(code, m.index), key: `${f}:${target}`, message: `${m[1]}("${target}"): production code loads a test case; a case may load production code, never the other way` });
    }
  }
  return { findings, notes: [`${files.length} production GDScript files read`] };
}
