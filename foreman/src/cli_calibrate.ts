// WP-09-11 (night of 2 Dec, plan 09 F3, decision 3): `foreman critique-set`: the critic's scores of a set of games side
// by side, grouped (say, the games the owner rejected and the games he accepts), so he can see whether a rubric item
// separates them. Tonight it scores EXISTING looks only (the Director's ruling: no paid look, no new capture): each
// --reports entry is a dry critique (`foreman critique ... --out DIR` writes DIR/critique.json), a critique report file
// (reports/critic-<milestone>-s<n>.json of a job), or a job directory (its newest look with scores). Nothing is
// filmed and no model is called. Twelve games are a small set: the table shows ranges, it proves nothing by itself.
import fs from "node:fs";
import path from "node:path";
import { UsageError, str, type Args } from "./cli_args.js";
import { CRITIC_GATE_FILE, readCriticGate } from "./designer.js";
import { toPosix } from "./paths.js";

export const CALIBRATE_HELP = `  critique-set --reports <entry,entry,...> --groups <json or file> --out DIR [--gate FILE]
        the critic's scores of existing looks side by side, by group (no look is taken, no model is called): an entry
        is a dry critique's DIR or critique.json, a job's reports/critic-*.json, or a job dir (its newest look);
        --groups {"rejected": ["<entry name>", ...], "accepted": [...]}; writes DIR/calibration.md and .json`;

export interface Look { name: string; source: string; ok?: boolean; scores: Record<string, number> }

/** The look an entry names: a critique report with `scores` (a file, a dry critique's directory, or a job's newest). */
export function readLook(entry: string): Look {
  const abs = path.resolve(entry);
  if (!fs.existsSync(abs)) throw new UsageError(`critique-set: ${entry} does not exist`);
  let file = abs;
  if (fs.statSync(abs).isDirectory()) {
    const dry = path.join(abs, "critique.json");
    const reports = path.join(abs, "reports");
    if (fs.existsSync(dry)) file = dry;
    else if (fs.existsSync(reports)) {
      const looks = fs.readdirSync(reports).filter((n) => /^critic-.*-s(\d+)\.json$/.test(n) && !n.endsWith(".verdict.json")).map((n) => ({ n, s: Number(/-s(\d+)\.json$/.exec(n)?.[1]) })).sort((x, y) => y.s - x.s);
      const hit = looks.find((l) => { try { return typeof (JSON.parse(fs.readFileSync(path.join(reports, l.n), "utf8")) as { scores?: unknown }).scores === "object"; } catch { return false; } });
      if (hit === undefined) throw new UsageError(`critique-set: ${entry} has no reports/critic-*.json with scores`);
      file = path.join(reports, hit.n);
    } else throw new UsageError(`critique-set: ${entry} holds neither critique.json nor reports/`);
  }
  const c = JSON.parse(fs.readFileSync(file, "utf8")) as { ok?: unknown; scores?: unknown };
  if (typeof c.scores !== "object" || c.scores === null) throw new UsageError(`critique-set: ${toPosix(file)} has no scores`);
  const scores: Record<string, number> = {};
  for (const [k, v] of Object.entries(c.scores as Record<string, unknown>)) if (typeof v === "number") scores[k] = v;
  const name = path.basename(file) === "critique.json" || fs.statSync(abs).isDirectory() ? path.basename(abs) : path.basename(file, ".json");
  return { name, source: toPosix(file), ...(typeof c.ok === "boolean" ? { ok: c.ok } : {}), scores };
}

const median = (xs: number[]): number => { const s = [...xs].sort((a, b) => a - b); const m = s.length >> 1; return s.length % 2 ? (s[m] as number) : ((s[m - 1] as number) + (s[m] as number)) / 2; };
const f2 = (x: number): string => x.toFixed(2);

/** The calibration of a set of looks: per item, the range of each group and whether the groups' ranges overlap. */
export function calibrate(looks: Look[], groups: Record<string, string[]>, gate: { threshold: number; notes_only: string[] }): { md: string; json: object } {
  const groupOf = (n: string): string => Object.entries(groups).find(([, ns]) => ns.includes(n))?.[0] ?? "-";
  const items = [...new Set(looks.flatMap((l) => Object.keys(l.scores)))];
  const gating = items.filter((i) => !gate.notes_only.includes(i));
  const okByGate = (l: Look): boolean => gating.every((i) => l.scores[i] === undefined || (l.scores[i] as number) >= gate.threshold); // an item not in that look's rubric is not judged
  const lines = [
    "# Critic calibration",
    "",
    `Looks: ${looks.length}. Gate: threshold ${gate.threshold}${gate.notes_only.length ? `, notes only: ${gate.notes_only.join(", ")}` : ", every item gates"}. Scores are read from existing looks; nothing was filmed and no model was called.`,
    `A set this small shows ranges; it proves nothing by itself.`,
    "",
    `| look | group | ${items.join(" | ")} | ok (as recorded) | ok (this gate) |`,
    `|---|---|${items.map(() => "---:").join("|")}|---|---|`,
    ...looks.map((l) => `| ${l.name} | ${groupOf(l.name)} | ${items.map((i) => (l.scores[i] !== undefined ? f2(l.scores[i] as number) : "-")).join(" | ")} | ${l.ok === undefined ? "-" : l.ok ? "ok" : "NOT ok"} | ${okByGate(l) ? "ok" : "NOT ok"} |`),
    "",
  ];
  const names = Object.keys(groups);
  const perItem: Record<string, { groups: Record<string, { n: number; min: number; median: number; max: number } | null>; overlap: string }> = {};
  lines.push(`| item | ${names.map((g) => `${g} min / median / max`).join(" | ")} | ranges overlap |`, `|---|${names.map(() => "---").join("|")}|---|`);
  for (const i of items) {
    const row: Record<string, { n: number; min: number; median: number; max: number } | null> = {};
    for (const g of names) {
      const xs = looks.filter((l) => groupOf(l.name) === g && l.scores[i] !== undefined).map((l) => l.scores[i] as number);
      row[g] = xs.length ? { n: xs.length, min: Math.min(...xs), median: median(xs), max: Math.max(...xs) } : null;
    }
    const known = names.map((g) => row[g]).filter((r): r is NonNullable<typeof r> => r !== null);
    const overlap = known.length < 2 ? "-" : known.some((a, x) => known.some((b, y) => x < y && a.min <= b.max && b.min <= a.max)) ? "yes" : "NO (the item separates the groups here)";
    perItem[i] = { groups: row, overlap };
    lines.push(`| ${i}${gate.notes_only.includes(i) ? " (notes only)" : ""} | ${names.map((g) => (row[g] ? `${f2(row[g].min)} / ${f2(row[g].median)} / ${f2(row[g].max)} (${row[g].n})` : "-")).join(" | ")} | ${overlap} |`);
  }
  return { md: lines.join("\n") + "\n", json: { schema: "tl.foreman.calibration/1", gate, groups, looks: looks.map((l) => ({ ...l, group: groupOf(l.name), okByGate: okByGate(l) })), items: perItem } };
}

export async function calibrateCommand(a: Args, out: (s: string) => void): Promise<number> {
  const entries = (str(a, "reports") ?? "").split(",").map((s) => s.trim()).filter(Boolean);
  const outDir = str(a, "out");
  if (entries.length === 0 || outDir === undefined) throw new UsageError(`usage:\n${CALIBRATE_HELP}`);
  if (str(a, "packs") !== undefined) throw new UsageError("critique-set takes --reports (existing looks) tonight; filming new looks (--packs) is not built: it needs Godot and a model call per pack (plan 09, WP-09-11, decision 1)");
  const g = str(a, "groups") ?? "{}";
  let groups: Record<string, string[]>;
  try {
    groups = JSON.parse(fs.existsSync(g) ? fs.readFileSync(g, "utf8") : g) as Record<string, string[]>;
  } catch (e) {
    throw new UsageError(`--groups is neither JSON nor a JSON file: ${(e as Error).message}`);
  }
  if (typeof groups !== "object" || groups === null || Object.values(groups).some((v) => !Array.isArray(v) || v.some((x) => typeof x !== "string"))) throw new UsageError('--groups must be {"<group>": ["<entry name>", ...], ...}');
  const looks = entries.map(readLook);
  const gate = readCriticGate(str(a, "gate") ?? CRITIC_GATE_FILE);
  const c = calibrate(looks, groups, gate);
  const dest = path.resolve(outDir);
  fs.mkdirSync(dest, { recursive: true });
  fs.writeFileSync(path.join(dest, "calibration.md"), c.md);
  fs.writeFileSync(path.join(dest, "calibration.json"), JSON.stringify(c.json, null, 1) + "\n");
  out(c.md.trimEnd());
  out(`written: ${toPosix(path.join(dest, "calibration.md"))}`);
  return 0;
}
