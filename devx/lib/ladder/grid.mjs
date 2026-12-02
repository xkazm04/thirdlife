// What the operator reads off a ladder (challenge-2026-12-01 packs-B): the level x hand grid, the inversions in it, and
// a before/after against an earlier run. Pure functions over the rows of devx/lib/commands/ladder.mjs (wins of
// `completed` runs). Inversions, order breaks and moves are judged by the Wilson score interval (95 %), which stays
// honest at the ends (the table uses it too since WP-05-01); the lines that name one print its bounds.
import fs from "node:fs";
import { HANDS } from "./cells.mjs";

// Levels the house packs name, easiest first. Any other level (duel's wall..champion, shield's l0..l3) keeps the order
// the cells were found in (the manifest's, then the files' natural order): the sort is stable.
const LEVELS = ["rookie", "pro", "allstar", "all_star", "ace"];
export function levelOrder(a, b) {
  const ia = LEVELS.indexOf(a), ib = LEVELS.indexOf(b);
  return (ia < 0 ? LEVELS.length : ia) - (ib < 0 ? LEVELS.length : ib);
}

const figures = (r) => ({ wins: r.wins, n: r.completed, pct: r.pct, lo: r.lo, hi: r.hi });

/** -> {grid: {columns, rows: [{level, hands: [{hand, wins, n, pct, lo, hi}]}]}, other: [{cell, ...figures}]}.
 *  A row holds the hands it has, in TLHand order (columns). */
export function gridOf(rows) {
  const levels = [...new Set(rows.filter((r) => r.rung).map((r) => r.level))].sort(levelOrder);
  return {
    grid: { columns: HANDS, rows: levels.map((level) => ({ level, hands: HANDS.flatMap((hand) => rows.filter((r) => r.rung && r.level === level && r.hand === hand).map((r) => ({ hand, ...figures(r) }))) })) },
    other: rows.filter((r) => !r.rung).map((r) => ({ cell: r.cell, ...figures(r) })),
  };
}

/** Wilson score 95 % interval of w wins in n, in whole percent: {lo, hi}. */
export function wilson(w, n) {
  if (!n) return { lo: 0, hi: 0 };
  const z = 1.96, p = w / n, d = 1 + z * z / n, c = (p + z * z / (2 * n)) / d, h = z * Math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d;
  return { lo: Math.round(Math.max(0, c - h) * 100), hi: Math.round(Math.min(1, c + h) * 100) };
}

/** Two results {wins, n} whose Wilson 95 % intervals do not overlap (both sides need a completed run). */
export function disjoint(a, b) {
  if (!(a.n > 0 && b.n > 0)) return false;
  const x = wilson(a.wins, a.n), y = wilson(b.wins, b.n);
  return x.lo > y.hi || y.lo > x.hi;
}
const span = (c) => { const i = wilson(c.wins, c.n); return `${c.wins} of ${c.n} (${i.lo}..${i.hi})`; };

/** Within one level, a weaker hand (earlier in TLHand order) that wins more than a stronger one, with disjoint intervals.
 *  -> [{level, weaker, stronger}]. A figure to read, never a failure: the exit code does not change. */
export function inversionsOf(grid) {
  const out = [];
  for (const row of grid.rows) {
    for (let i = 0; i < row.hands.length; i++) for (let j = i + 1; j < row.hands.length; j++) {
      const w = row.hands[i], s = row.hands[j];
      if (w.wins / Math.max(1, w.n) > s.wins / Math.max(1, s.n) && disjoint(w, s)) out.push({ level: row.level, weaker: w.hand, stronger: s.hand });
    }
  }
  return out;
}

/** Within one level, each adjacent pair of the hands it has, in TLHand order (idle, newcomer, regular, sharp, perfect), whose
 *  win share falls from the weaker to the stronger: {level, weaker, stronger, weaker_wins, weaker_n, stronger_wins,
 *  stronger_n, intervals: "overlap"|"apart"}. A note to read (WP-05-01), never a failure. */
export function orderBreaksOf(grid) {
  const out = [];
  for (const row of grid.rows) for (let i = 0; i + 1 < row.hands.length; i++) {
    const w = row.hands[i], s = row.hands[i + 1];
    if (!(w.n > 0 && s.n > 0) || s.wins / s.n >= w.wins / w.n) continue;
    out.push({ level: row.level, weaker: w.hand, stronger: s.hand, weaker_wins: w.wins, weaker_n: w.n, stronger_wins: s.wins, stronger_n: s.n, intervals: disjoint(w, s) ? "apart" : "overlap" });
  }
  return out;
}

/** An earlier run: last.json ({cells: [{cell, wins, n}]}) or a saved `tl ladder` output (its tl.devx/1 line, cells with
 *  completed). -> Map cell -> {wins, n}, or throws with a reason. */
export function readBefore(file) {
  const text = fs.readFileSync(file, "utf8");
  let o = null;
  try { o = JSON.parse(text); } catch {
    const line = text.split(/\r?\n/).filter((l) => l.startsWith("{")).reverse().find((l) => { try { return JSON.parse(l).schema === "tl.devx/1"; } catch { return false; } });
    if (line) o = JSON.parse(line);
  }
  if (!o || !Array.isArray(o.cells)) throw new Error(`${file} holds no ladder cells (last.json or a tl ladder verdict line)`);
  return new Map(o.cells.map((c) => [c.cell, { wins: Number(c.wins) || 0, n: Number(c.n ?? c.completed) || 0 }]));
}

/** Per cell of this run: {cell, before:{wins,n}, after:{wins,n}, moved} (moved: the two 95 % intervals are disjoint), or
 *  {cell, after, moved: false, new: true} for a cell the earlier run did not have. */
export function compareTo(before, rows) {
  return rows.map((r) => {
    const after = { wins: r.wins, n: r.completed }, b = before.get(r.cell);
    if (!b) return { cell: r.cell, after, moved: false, new: true };
    return { cell: r.cell, before: { wins: b.wins, n: b.n }, after, moved: disjoint(b, after) };
  });
}

/** The lines a person reads: the grid (wins of n per hand), the inversions, the before/after. */
export function printLadder(log, { grid, other, inversions, compare, orderBreaks = [] }) {
  if (grid.rows.length) {
    log(`\n${"level".padEnd(12)}${grid.columns.map((h) => h.padEnd(12)).join("")}`);
    for (const row of grid.rows) log(`${row.level.padEnd(12)}${grid.columns.map((h) => { const c = row.hands.find((x) => x.hand === h); return (c ? `${c.wins} of ${c.n}` : "-").padEnd(12); }).join("")}`);
  }
  if (other.length) log(`other (ablation cells): ${other.map((o) => `${o.cell} ${o.wins} of ${o.n}`).join(", ")}`);
  for (const v of inversions) {
    const row = grid.rows.find((r) => r.level === v.level), w = row.hands.find((h) => h.hand === v.weaker), s = row.hands.find((h) => h.hand === v.stronger);
    log(`INVERSION ${v.level}: ${v.weaker} ${span(w)} beats ${v.stronger} ${span(s)} (Wilson 95 %)`);
  }
  for (const b of orderBreaks) log(`ORDER ${b.level}: ${b.weaker} ${span({ wins: b.weaker_wins, n: b.weaker_n })} -> ${b.stronger} ${span({ wins: b.stronger_wins, n: b.stronger_n })}, intervals ${b.intervals}`);
  for (const c of compare ?? []) {
    log(`${c.cell.padEnd(26)} ${c.before ? span(c.before) : "-"} -> ${span(c.after)}  ${c.new ? "new" : c.moved ? "moved" : "same within 95 %"}`);
  }
}
