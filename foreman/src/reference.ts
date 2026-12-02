// The reference copy <job>/ref/: what a builder may read of the engine (JOB.md, amendments of the second round).
// Built from TL_ENGINE_DIR once per job. An engine without a kit, rigs, a style or seeds (the 20:00 snapshot) gives
// a smaller copy; nothing here fails because a file is absent.
import fs from "node:fs";
import path from "node:path";
import { copyDir, listFiles } from "./scope.js";
import { toPosix } from "./paths.js";
import { cardsIndexText, readCards } from "./cards.js";
import { CORE_ROUTES, baseRefDir, copyCoreReference, coreReferenceLines, hasBase } from "./coreroute.js"; // E3 of 24 Nov: games on a core

export interface Reference {
  /** kernel/API.md -> ref/API.md */
  apiDoc?: string;
  /** Example pack directories -> ref/examples/<name>/ */
  examples?: string[];
  /** The kernel's law tables -> ref/data/<name> */
  data?: string[];
  /** The engine's seeds/ directory: README.md and every seed pack in it -> ref/seeds/ (captures are not copied). */
  seedsDir?: string;
  /** Single documents, with their place under ref/ (kits/KIT.md, kits/LAYOUT.md, rigs/RIGS.md, style/STYLE.md). */
  docs?: { src: string; dest: string }[];
  /** The engine's recipe cards (cards/*.json) -> ref/cards/, plus ref/cards/INDEX.md (JOB.md 2026-11-17). */
  cardsDir?: string;
  /** House games a card names as its worked example (`pack`): engine packs/<name>/ -> ref/packs/<name>/, whole. */
  housePacks?: string[];
  /**
   * E3 of 24 Nov: the engine whose game cores are described (coreroute.ts CORE_ROUTES): each core's documents ->
   * ref/cores/<core>/ (SNAPSHOT.md, GAMEMODE.md, CARTRIDGE.md, schema/, modes/) and its base engine/templates/<base>/
   * -> ref/base/<base>/ (what a "start from the base" package copies), when the engine has them.
   */
  coreEngine?: string;
}

/** Engine-relative documents copied to the same relative path under ref/, when the engine has them. */
export const REFERENCE_DOCS = ["kits/KIT.md", "kits/LAYOUT.md", "rigs/RIGS.md", "style/STYLE.md"] as const;

/** What an engine directory offers as reference. Reads the directory; never writes there. */
export function referenceOf(engineDir: string): Reference {
  const apiDoc = path.join(engineDir, "kernel", "API.md");
  const examples = ["pack_min", "ex_slide"].map((e) => path.join(engineDir, "kernel", "examples", e)).filter((e) => fs.existsSync(e));
  const data = ["materials.json", "surfaces.json"].map((f) => path.join(engineDir, "kernel", "data", f)).filter((f) => fs.existsSync(f));
  const seedsDir = path.join(engineDir, "seeds");
  const docs = REFERENCE_DOCS.map((d) => ({ src: path.join(engineDir, ...d.split("/")), dest: d })).filter((d) => fs.existsSync(d.src));
  const cardsDir = path.join(engineDir, "cards");
  const housePacks = [...new Set(readCards(cardsDir).map((c) => c.card.pack).filter((p): p is string => typeof p === "string"))]
    .sort()
    .map((p) => path.join(engineDir, "packs", p))
    .filter((d) => fs.existsSync(path.join(d, "pack.json")));
  const coreEngine = CORE_ROUTES.some((r) => fs.existsSync(path.join(engineDir, "cores", r.core))) ? engineDir : undefined;
  return {
    ...(coreEngine !== undefined ? { coreEngine } : {}),
    ...(housePacks.length > 0 ? { housePacks } : {}),
    ...(readCards(cardsDir).length > 0 ? { cardsDir } : {}),
    ...(fs.existsSync(apiDoc) ? { apiDoc } : {}),
    ...(examples.length > 0 ? { examples } : {}),
    ...(data.length > 0 ? { data } : {}),
    ...(fs.existsSync(path.join(seedsDir, "README.md")) || seedPacks(seedsDir).length > 0 ? { seedsDir } : {}),
    ...(docs.length > 0 ? { docs } : {}),
  };
}

export function isEmptyReference(ref: Reference): boolean {
  return !ref.apiDoc && !ref.examples?.length && !ref.data?.length && !ref.seedsDir && !ref.docs?.length && !ref.cardsDir && !ref.housePacks?.length && ref.coreEngine === undefined;
}

/** Directories directly under seeds/ that hold a pack.json. */
function seedPacks(seedsDir: string): string[] {
  if (!fs.existsSync(seedsDir)) return [];
  return fs
    .readdirSync(seedsDir, { withFileTypes: true })
    .filter((e) => e.isDirectory() && fs.existsSync(path.join(seedsDir, e.name, "pack.json")))
    .map((e) => e.name)
    .sort();
}

/**
 * Copies the reference into `refDir`. Once cut, a copy is refreshed (WP-09-04): API.md and the documents that differ
 * from the engine's are copied again (refreshReference); the names it copied are returned ([] on a first cut).
 */
export function prepareReference(refDir: string, ref: Reference | undefined): string[] {
  if (!ref || isEmptyReference(ref)) return [];
  if (fs.existsSync(refDir)) return refreshReference(refDir, ref);
  fs.mkdirSync(refDir, { recursive: true });
  if (ref.apiDoc && fs.existsSync(ref.apiDoc)) fs.copyFileSync(ref.apiDoc, path.join(refDir, "API.md"));
  for (const ex of ref.examples ?? []) {
    if (fs.existsSync(ex)) copyDir(ex, path.join(refDir, "examples", path.basename(ex)));
  }
  // The law tables API.md points at (materials, surface pairs). The first real builder tried to read them from
  // the engine directory and was refused, so they travel with the reference copy.
  for (const file of ref.data ?? []) {
    if (!fs.existsSync(file)) continue;
    fs.mkdirSync(path.join(refDir, "data"), { recursive: true });
    fs.copyFileSync(file, path.join(refDir, "data", path.basename(file)));
  }
  if (ref.seedsDir && fs.existsSync(ref.seedsDir)) {
    const readme = path.join(ref.seedsDir, "README.md");
    if (fs.existsSync(readme)) {
      fs.mkdirSync(path.join(refDir, "seeds"), { recursive: true });
      fs.copyFileSync(readme, path.join(refDir, "seeds", "README.md"));
    }
    for (const seed of seedPacks(ref.seedsDir)) copyDir(path.join(ref.seedsDir, seed), path.join(refDir, "seeds", seed));
  }
  for (const d of ref.docs ?? []) {
    if (!fs.existsSync(d.src)) continue;
    const dest = path.join(refDir, ...d.dest.split("/"));
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.copyFileSync(d.src, dest);
  }
  // Recipe cards: every card file byte for byte, and INDEX.md, the `tl cards list` table of them.
  const cards = ref.cardsDir ? readCards(ref.cardsDir) : [];
  if (ref.cardsDir && cards.length > 0) {
    fs.mkdirSync(path.join(refDir, "cards"), { recursive: true });
    for (const c of cards) fs.copyFileSync(path.join(ref.cardsDir, c.file), path.join(refDir, "cards", c.file));
    fs.writeFileSync(path.join(refDir, "cards", "INDEX.md"), cardsIndexText(cards.map((c) => c.card)));
  }
  for (const p of ref.housePacks ?? []) if (fs.existsSync(p)) copyDir(p, path.join(refDir, "packs", path.basename(p)));
  if (ref.coreEngine !== undefined) for (const r of CORE_ROUTES) copyCoreReference(ref.coreEngine, refDir, r);
  return [];
}

/**
 * WP-09-04 (plan 09 F9): a job's reference copy follows the engine for what a builder reads about the API. When ref/
 * exists, API.md, the documents of REFERENCE_DOCS and each core route's documents (only for a core the copy holds) are
 * compared with the engine's; the ones that differ are copied, their names returned and one line (time, names) appended
 * to ref/REFRESHED.txt. Cards, house packs, seeds and the base stay as cut (`foreman rebase` is the door for the base).
 */
export function refreshReference(refDir: string, ref: Reference, now: Date = new Date()): string[] {
  const done: string[] = [];
  const same = (a: string, b: string): boolean => fs.existsSync(b) && fs.readFileSync(a).equals(fs.readFileSync(b));
  const take = (src: string, dest: string, name: string): void => {
    if (!fs.existsSync(src) || !fs.statSync(src).isFile() || same(src, dest)) return;
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.copyFileSync(src, dest);
    done.push(name);
  };
  const takeTree = (src: string, dest: string, name: string): void => {
    if (!fs.existsSync(src)) return;
    if (fs.statSync(src).isFile()) return take(src, dest, name);
    for (const f of listFiles(src)) take(path.join(src, f), path.join(dest, f), `${name}/${toPosix(f)}`); // the files copyDir copies
  };
  if (ref.apiDoc) take(ref.apiDoc, path.join(refDir, "API.md"), "API.md");
  for (const d of ref.docs ?? []) take(d.src, path.join(refDir, ...d.dest.split("/")), d.dest);
  if (ref.coreEngine !== undefined) {
    for (const r of CORE_ROUTES) {
      if (!fs.existsSync(path.join(refDir, "cores", r.core))) continue;
      for (const d of r.docs) takeTree(path.join(ref.coreEngine, ...d.src.split("/")), path.join(refDir, ...d.dest.split("/")), d.dest);
    }
  }
  if (done.length > 0) fs.appendFileSync(path.join(refDir, "REFRESHED.txt"), `${now.toISOString()} ${done.join(", ")}\n`);
  return done;
}

/** What a reference copy holds, by name. */
export interface RefContents {
  api: boolean;
  examples: string[];
  data: string[];
  seedsReadme: boolean;
  seeds: string[];
  /** Present documents among REFERENCE_DOCS. */
  docs: string[];
  /** Card ids under ref/cards/. */
  cards: string[];
  /** House games under ref/packs/ (the worked examples of cards). */
  packs: string[];
  /** E3 of 24 Nov: game cores described under ref/cores/, and bases under ref/base/ (with a pack.json). */
  cores?: string[];
  bases?: string[];
}

export function refContents(refDir: string): RefContents {
  const ls = (d: string): string[] => (fs.existsSync(d) ? fs.readdirSync(d).sort() : []);
  return {
    api: fs.existsSync(path.join(refDir, "API.md")),
    examples: ls(path.join(refDir, "examples")),
    data: ls(path.join(refDir, "data")),
    seedsReadme: fs.existsSync(path.join(refDir, "seeds", "README.md")),
    seeds: seedPacks(path.join(refDir, "seeds")),
    docs: REFERENCE_DOCS.filter((d) => fs.existsSync(path.join(refDir, ...d.split("/")))),
    cards: readCards(path.join(refDir, "cards")).map((c) => c.card.id),
    packs: seedPacks(path.join(refDir, "packs")),
    ...(fs.existsSync(path.join(refDir, "cores")) ? { cores: ls(path.join(refDir, "cores")) } : {}),
    ...(fs.existsSync(path.join(refDir, "base")) ? { bases: ls(path.join(refDir, "base")).filter((b) => hasBase(path.join(refDir, "base", b))) } : {}),
  };
}

const DOC_LINE: Record<string, string> = {
  "kits/KIT.md": "The kit (`TLKit`): every venue part that already exists, with its params. API.md and the seeds call it res://kits/KIT.md",
  "kits/LAYOUT.md": "The layout contract `tl.layout/1`: a whole venue as one JSON file that one kit call builds (res://kits/LAYOUT.md)",
  "rigs/RIGS.md": "The rigs (`TLRigs`): the animated biped, the vehicle and the bot bodies (res://rigs/RIGS.md)",
  "style/STYLE.md": "The style layer (`TLStyle`): materials, light and the look every pack shares (res://style/STYLE.md)",
};

/** The "Reference material" section of the builder prompt: names what is in ref/ and in which order to read it. */
export function referenceText(refDir: string): string {
  if (!fs.existsSync(refDir)) return "(no reference material was provided for this job)";
  const c = refContents(refDir);
  const at = (...parts: string[]): string => toPosix(path.join(refDir, ...parts));
  const lines: string[] = [];
  const hasKit = c.docs.includes("kits/KIT.md");
  if (c.seedsReadme || c.seeds.length > 0) {
    lines.push("Work in this order:");
    if (c.seedsReadme) lines.push(`1. READ ${at("seeds", "README.md")} FIRST: how a pack is written, and which seed game shows what.`);
    if (c.seeds.length > 0) {
      lines.push(
        `${c.seedsReadme ? "2" : "1"}. COPY THE NEAREST SEED: find the seed game closest to yours (${c.seeds.join(", ")}), read its README.md, data/ and scripts/, and build yours by analogy. Do not start from an empty file.`,
      );
    }
    if (hasKit) {
      lines.push(
        `${c.seedsReadme && c.seeds.length > 0 ? "3" : "2"}. BUILD THE VENUE FROM THE KIT BEFORE MAKING BOXES: write the venue as a layout file (data/*.json, ${at("kits", "LAYOUT.md")}) out of the parts in ${at("kits", "KIT.md")}. Hand-made box meshes are the last resort, for what no kit part covers.`,
      );
    }
    lines.push("");
  }
  lines.push("What is in the reference copy:");
  if (c.seedsReadme) lines.push(`- How to write a pack (start here): ${at("seeds", "README.md")}`);
  for (const s of c.seeds) lines.push(`- Seed game (a complete pack that passes every verifier level): ${at("seeds", s)}/`);
  for (const p of c.packs) lines.push(`- House game (the worked example of a recipe card; complete, tracked and gated): ${at("packs", p)}/`);
  for (const d of c.docs) lines.push(`- ${DOC_LINE[d] ?? d}: ${at(...d.split("/"))}`);
  if (c.api) lines.push(`- Kernel API (everything a pack script may call, with examples${c.seedsReadme ? "" : "; READ IT FIRST"}): ${at("API.md")}`);
  for (const e of c.examples) lines.push(`- Example pack that passes every verifier level: ${at("examples", e)}/ (pack.json, scripts/, tests/, data/)`);
  if (c.data.length > 0) lines.push(`- The kernel's law tables that API.md calls res://kernel/data/ (${c.data.join(", ")}): ${at("data")}/`);
  for (const r of CORE_ROUTES) if (c.cores?.includes(r.core) || c.bases?.includes(r.base)) lines.push(...coreReferenceLines(refDir, r));
  if (!hasKit && c.seeds.length === 0) lines.push("This engine has no kit, no rigs, no style layer and no seed games: build from kernel primitives as the example packs do.");
  lines.push("These are read-only reference copies outside your working directory. Read them with your file tools; do not write there.");
  lines.push("The engine directory itself is not readable from here: everything you may use is in these copies. A `res://kits/...`, `res://rigs/...`, `res://style/...` or `res://kernel/...` path in a document is a path your SCRIPTS may load at run time, not a file you can open.");
  return lines.join("\n");
}

/** Names in backticks from the headings of a document (`### \`rink\`` -> rink), in order, without repeats. */
function headingNames(file: string, level: string): string[] {
  if (!fs.existsSync(file)) return [];
  const re = new RegExp(`^${level} \`([^\`]+)\`\\s*$`);
  const out: string[] = [];
  for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    const m = re.exec(line);
    if (m && m[1] !== undefined && !out.includes(m[1])) out.push(m[1]);
  }
  return out;
}

/**
 * The Planner's "what already exists" section, read from the reference copy: the kit parts, the layout sections,
 * the rigs, the style and the seed games BY NAME, plus the seeds' own guide. Without a kit and seeds it says so.
 */
export function existingText(refDir: string): string {
  if (!fs.existsSync(refDir)) return "Nothing but the kernel API below: this engine has no kit, no rigs, no style layer and no seed games.";
  const c = refContents(refDir);
  const lines: string[] = [];
  if (c.docs.includes("kits/KIT.md")) {
    const parts = headingNames(path.join(refDir, "kits", "KIT.md"), "###");
    lines.push(`- **The kit** (\`TLKit\`, document \`ref/kits/KIT.md\`): ${parts.length} ready-made venue parts${parts.length > 0 ? `: ${parts.join(", ")}` : ""}.`);
  }
  if (c.docs.includes("kits/LAYOUT.md")) {
    const sections = headingNames(path.join(refDir, "kits", "LAYOUT.md"), "##");
    lines.push(
      `- **The layout contract** (\`tl.layout/1\`, document \`ref/kits/LAYOUT.md\`): a whole venue is ONE JSON file under \`data/\`${sections.length > 0 ? ` (sections: ${sections.join(", ")})` : ""} that one call, \`TLKit.build_layout\`, builds. A venue is data, not script.`,
    );
  }
  if (c.docs.includes("rigs/RIGS.md")) {
    const rigs = headingNames(path.join(refDir, "rigs", "RIGS.md"), "##");
    lines.push(`- **The rigs** (\`TLRigs\`, document \`ref/rigs/RIGS.md\`)${rigs.length > 0 ? `: ${rigs.join(", ")}` : ""}. Animated bodies: nobody models a character or a car from boxes.`);
  }
  if (c.docs.includes("style/STYLE.md")) lines.push("- **The style layer** (`TLStyle`, document `ref/style/STYLE.md`): materials, light and sky that every pack shares; kit parts and rigs already wear it.");
  if (c.seeds.length > 0) {
    lines.push(`- **Seed games** (complete packs that pass every verifier level, under \`ref/seeds/\`): ${c.seeds.join(", ")}. Every builder is told to copy the nearest one.`);
  }
  for (const e of c.examples) lines.push(`- Small example pack: \`ref/examples/${e}/\`.`);
  for (const r of CORE_ROUTES) {
    if (!c.cores?.includes(r.core)) continue;
    const base = hasBase(baseRefDir(refDir, r));
    lines.push(`- **The ${r.core} core** (\`ctx.cores.open("${r.core}", <cartridge>)\`, kernel API section 24; documents under \`ref/cores/${r.core}/\`: SNAPSHOT.md, GAMEMODE.md, CARTRIDGE.md, schema/, modes/): a reference game's whole simulation and bots, compiled. A game on it is a cartridge${base ? ` over the base \`ref/base/${r.base}/\` (a \`"kind": "base"\` package copies it; no builder)` : ` (its base engine/templates/${r.base} is not in this engine yet)`}; the house game \`ref/packs/${r.house}/\` shows it whole.`);
  }
  if (c.cards.length > 0) lines.push(`- **Recipe cards** (\`ref/cards/INDEX.md\`; each card in full in \`ref/cards/<name>.json\`): ${c.cards.join(", ")}. The section "Recipe cards" below says how to name the one that fits.`);
  if (lines.length === 0 || (c.docs.length === 0 && c.seeds.length === 0)) {
    lines.push("This engine has no kit, no rigs, no style layer and no seed games: builders work from the kernel API and the example packs alone.");
  } else {
    lines.push("Write contracts that NAME these: which seed a package starts from, which kit parts and layout sections make the venue, which rig the player is. A contract that asks for hand-built geometry where a kit part exists is a defect of the plan.");
  }
  const readme = path.join(refDir, "seeds", "README.md");
  if (fs.existsSync(readme)) lines.push("", "## The seeds' guide (`ref/seeds/README.md`, the first thing every builder reads)", fs.readFileSync(readme, "utf8").trimEnd());
  return lines.join("\n");
}
