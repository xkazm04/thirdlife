export const summary = "scaffold: `tl new pack <name> [--out dir]`, `tl new bot <name> [--pack dir] [--hand <profile>]`, `tl new ladder --pack dir --levels a,b,c [--hands ..]`, `tl new kitpart <kind>` (prints the recipe)";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { ENGINE, posix } from "../ctx.mjs";

const TEMPLATES = path.join(path.dirname(fileURLToPath(import.meta.url)), "..", "..", "templates");
const NAME_RE = /^[a-z][a-z0-9_]*$/;

const fill = (text, vars) => text.replace(/\{\{(\w+)\}\}/g, (_, k) => vars[k] ?? `{{${k}}}`);
const titleCase = (n) => n.split("_").map((w) => w[0].toUpperCase() + w.slice(1)).join(" ");

/** Copies the template tree into dest, substituting {{vars}}; tests/bot.gd becomes tests/bot_<name>.gd. */
export function scaffoldPack(name, dest) {
  const vars = { name, title: titleCase(name) };
  const src = path.join(TEMPLATES, "pack");
  const written = [];
  const walk = (d, rel = "") => {
    for (const e of fs.readdirSync(path.join(d, rel), { withFileTypes: true })) {
      const r = path.join(rel, e.name);
      if (e.isDirectory()) { walk(d, r); continue; }
      const outRel = r === path.join("tests", "bot.gd") ? path.join("tests", `bot_${name}.gd`) : r;
      const out = path.join(dest, outRel);
      fs.mkdirSync(path.dirname(out), { recursive: true });
      fs.writeFileSync(out, fill(fs.readFileSync(path.join(d, r), "utf8"), vars));
      written.push(posix(outRel));
    }
  };
  walk(src);
  return written;
}

/** The profiles of TLHand, read from engine/kernel/api/tl_hand.gd (its PROFILES table) so this list cannot drift. */
export function handProfiles() {
  const f = path.join(ENGINE, "kernel", "api", "tl_hand.gd");
  const text = fs.existsSync(f) ? fs.readFileSync(f, "utf8").replace(/\r/g, "") : "";
  const block = text.match(/const PROFILES: Dictionary = \{\n([\s\S]*?)\n\}/);
  return block ? [...block[1].matchAll(/^\t"(\w+)": \{/gm)].map((m) => m[1]) : [];
}

/** Adds tests/bot_<name>.gd to an existing pack and registers it in the manifest `tests`. With `hand` (a TLHand
 *  profile) the bot presses through a person's hand (devx/templates/bot/bot_hand.gd). */
export function scaffoldBot(name, packDir, hand = null) {
  const manifestPath = path.join(packDir, "pack.json");
  const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
  if (hand !== null) {
    const known = handProfiles();
    if (!known.includes(hand)) throw new Error(`--hand '${hand}' is not a TLHand profile (known: ${known.join(", ") || "none: engine/kernel/api/tl_hand.gd not found"})`);
    if (!(manifest.capabilities ?? []).includes("input")) throw new Error(`a bot on TLHand needs the capability 'input' in ${posix(manifestPath)}`);
  }
  const relTest = `tests/bot_${name}.gd`;
  const out = path.join(packDir, relTest);
  if (fs.existsSync(out)) throw new Error(`${posix(out)} already exists`);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  const template = hand === null ? "bot.gd" : "bot_hand.gd";
  fs.writeFileSync(out, fill(fs.readFileSync(path.join(TEMPLATES, "bot", template), "utf8"), { name, profile: hand ?? "" }));
  manifest.tests = [...(manifest.tests ?? []), relTest];
  fs.writeFileSync(manifestPath, JSON.stringify(manifest, null, 2) + "\n");
  return relTest;
}

/** WP-05-14. A ladder from the house pilot's rules: tests/support/pilot.gd when absent (devx/templates/bot/pilot.gd) and one
 *  cell tests/bot_ladder_<level>_<hand>.gd per level and hand (devx/templates/bot/ladder_cell.gd). Lists nothing in the
 *  manifest (tl ladder finds cells on disk) and overwrites nothing: an existing cell refuses the whole call.
 *  -> {pilot: "written"|"kept", cells: [rel]} */
export const LADDER_HANDS = ["idle", "newcomer", "regular", "sharp", "perfect"];
export function scaffoldLadder(packDir, levels, hands = LADDER_HANDS) {
  if (!levels.length) throw new Error("--levels needs at least one level (easiest first)");
  for (const l of levels) if (!NAME_RE.test(l)) throw new Error(`level '${l}' must match ${NAME_RE}`);
  if (new Set(levels).size !== levels.length) throw new Error("a level is named twice");
  const known = ["idle", ...handProfiles()];
  for (const h of hands) if (!known.includes(h)) throw new Error(`hand '${h}' is not idle or a TLHand profile (known: ${known.join(", ")})`);
  const manifest = JSON.parse(fs.readFileSync(path.join(packDir, "pack.json"), "utf8"));
  if (hands.some((h) => h !== "idle") && !(manifest.capabilities ?? []).includes("input")) throw new Error(`a ladder through TLHand needs the capability 'input' in ${posix(path.join(packDir, "pack.json"))}`);
  const cells = levels.flatMap((level, index) => hands.map((hand) => ({ level, index, hand, rel: `tests/bot_ladder_${level}_${hand}.gd` })));
  const there = cells.filter((c) => fs.existsSync(path.join(packDir, c.rel)));
  if (there.length) throw new Error(`${there.map((c) => c.rel).join(", ")} already exist${there.length > 1 ? "" : "s"}; nothing written`);
  const name = path.basename(packDir), pilot = path.join(packDir, "tests", "support", "pilot.gd");
  fs.mkdirSync(path.dirname(pilot), { recursive: true });
  const kept = fs.existsSync(pilot);
  if (!kept) fs.writeFileSync(pilot, fill(fs.readFileSync(path.join(TEMPLATES, "bot", "pilot.gd"), "utf8"), { name }));
  const cellText = fs.readFileSync(path.join(TEMPLATES, "bot", "ladder_cell.gd"), "utf8");
  for (const c of cells) fs.writeFileSync(path.join(packDir, c.rel), fill(cellText, { name, level: c.level, hand: c.hand, index: String(c.index) }));
  return { pilot: kept ? "kept" : "written", cells: cells.map((c) => c.rel) };
}

/** The recipe of engine/kits/KIT.md "Adding a part", as a checklist. Reads the numbered steps from the file so it cannot drift. */
export function kitpartRecipe(kind) {
  const kit = path.join(ENGINE, "kits", "KIT.md");
  const text = fs.existsSync(kit) ? fs.readFileSync(kit, "utf8") : "";
  const m = text.replace(/\r/g, "").match(/## Adding a part\n([\s\S]*?)(?=\n## )/);
  const body = m ? m[1].trim().split(/\nThe part /)[0] : "";
  const steps = body ? body.split(/\n(?=\d+\. )/).map((s) => s.replace(/^\d+\.\s*/, "").replace(/\s*\n\s+/g, " ")) : [];
  const lines = [`Recipe for a new kit part '${kind}' (source: engine/kits/KIT.md, "Adding a part"). This command edits nothing.`, ""];
  if (!steps.length) lines.push("[ ] (could not read the recipe from engine/kits/KIT.md; open it)");
  for (const s of steps) lines.push(`[ ] ${s}`);
  lines.push(`[ ] kind name: '${kind}' (lower snake case, unique in TLKit.PARTS)`, "[ ] tools/k.sh docs regenerates the generated tables in KIT.md; commit that too");
  return lines.join("\n");
}

export async function run(args) {
  const rest = [];
  let out = null, packOpt = null, hand = null, levels = null, hands = null;
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a === "--out") out = args[++i]; else if (a.startsWith("--out=")) out = a.slice(6);
    else if (a === "--pack") packOpt = args[++i]; else if (a.startsWith("--pack=")) packOpt = a.slice(7);
    else if (a === "--levels") levels = args[++i] ?? ""; else if (a.startsWith("--levels=")) levels = a.slice(9);
    else if (a === "--hands") hands = args[++i] ?? ""; else if (a.startsWith("--hands=")) hands = a.slice(8);
    else if (a === "--hand") hand = args[++i] ?? ""; else if (a.startsWith("--hand=")) hand = a.slice(7);
    else rest.push(a);
  }
  const [kind, name] = rest;
  const usage = "usage: tl new pack <name> [--out <dir>] | tl new bot <name> [--pack <dir>] [--hand <profile>] | tl new ladder --pack <dir> --levels a,b,c [--hands idle,newcomer,regular,sharp,perfect] | tl new kitpart <kind>";
  if (kind === "ladder") {
    if (rest.length > 1 || levels === null) { console.error(`tl new ladder: --pack and --levels are required, no name. ${usage}`); return 2; }
    const packDir = path.resolve(packOpt ?? ".");
    if (!fs.existsSync(path.join(packDir, "pack.json"))) { console.error(`tl new ladder: no pack.json in ${posix(packDir)}; pass --pack <dir>`); return 2; }
    try {
      const r = scaffoldLadder(packDir, levels.split(",").filter(Boolean), hands === null ? LADDER_HANDS : hands.split(",").filter(Boolean));
      console.log(`${r.pilot === "written" ? "created" : "kept the existing"} tests/support/pilot.gd; created ${r.cells.length} cells (not listed in pack.json: tl ladder finds them on disk):
  ${r.cells.join("\n  ")}
next: fill the TODOs of tests/support/pilot.gd, then
  node devx/bin/tl.mjs ladder --pack ${posix(path.relative(process.cwd(), packDir)) || "."} --list
  bash <governor> 1 <who> -- node devx/bin/tl.mjs ladder --pack ${posix(path.relative(process.cwd(), packDir)) || "."} --seeds 20 --par 1`);
      return 0;
    } catch (e) { console.error(`tl new ladder: ${e.message}`); return 2; }
  }
  if (!kind || !name) { console.error(usage); return 2; }
  if (hand !== null && kind !== "bot") { console.error(`tl new: --hand is for 'tl new bot' only. ${usage}`); return 2; }
  if (!NAME_RE.test(name)) { console.error(`tl new: '${name}' must match ${NAME_RE} (lower snake case)`); return 2; }
  try {
    if (kind === "pack") {
      const dest = path.resolve(out ?? path.join(ENGINE, "packs", name));
      if (fs.existsSync(dest) && fs.readdirSync(dest).length) { console.error(`tl new: ${posix(dest)} exists and is not empty`); return 2; }
      const files = scaffoldPack(name, dest);
      console.log(`created pack game.${name} at ${posix(dest)}\n  ${files.join("\n  ")}\nnext: node devx/bin/tl.mjs watch --pack ${posix(dest)}`);
      return 0;
    }
    if (kind === "bot") {
      const packDir = path.resolve(packOpt ?? ".");
      if (!fs.existsSync(path.join(packDir, "pack.json"))) { console.error(`tl new bot: no pack.json in ${posix(packDir)}; pass --pack <dir>`); return 2; }
      const t = scaffoldBot(name, packDir, hand);
      const through = hand === null ? "" : ` (presses through TLHand, profile '${hand}')`;
      console.log(`created ${t}${through} and registered it in ${posix(path.join(packDir, "pack.json"))} (tests)\nrun it: bash engine/tools/tl.sh bot --pack=${posix(packDir)} --test=${t}`);
      return 0;
    }
    if (kind === "kitpart") { console.log(kitpartRecipe(name)); return 0; }
  } catch (e) { console.error(`tl new: ${e.message}`); return 2; }
  console.error(`tl new: unknown kind '${kind}'. ${usage}`);
  return 2;
}
