// Third Life rink core, LAB (cores-B of 1 Dec 2026): two cells of matches paired by seed, and the one rule for whether a
// paired difference could be noise. check_cartridge.mjs uses both: a toy with and without it (--toys), and a cartridge
// against the one before a change (--against). foreman/src/rinkjudge.ts toyClear is the same rule, in the Foreman's words.
// Every match is played from its own seed, so the same seed in two cells is the same match up to what the cartridges change.

/**
 * What the paired matches say: "nothing" when no match plays differently; "helps" / "costs" when a two-sided sign test
 * over the matches won only with it and only without it gives p < 0.1; "little" when the win difference is within 10
 * points even at the far end of a 95 % margin; else "not_clear".
 */
export function toyClear(n, changed, onlyWith, onlyWithout, points) {
  if (changed === 0) return "nothing";
  const d = onlyWith + onlyWithout;
  const k = Math.min(onlyWith, onlyWithout);
  let tail = 0;
  for (let i = 0; i <= k; i++) { let c = 1; for (let j = 0; j < i; j++) c = (c * (d - j)) / (j + 1); tail += c; }
  const p = d === 0 ? 1 : Math.min(1, (2 * tail) / 2 ** d);
  if (p < 0.1) return onlyWith > onlyWithout ? "helps" : "costs";
  const margin = (100 * 1.96 * Math.sqrt(d)) / n;
  return Math.abs(points) + margin <= 10 ? "little" : "not_clear";
}

/** Whether the same seed played differently in two cells: its result, its score or its length. */
export const playedDifferently = (a, b) => a.result !== b.result || a.goals[0] !== b.goals[0] || a.goals[1] !== b.goals[1] || a.frames !== b.frames;

const r1 = (x) => Math.round(x * 10) / 10;
const mean = (a) => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0);

/**
 * One cell before and after (their thirdjam.playtest/1 lines: the same hand, level and seeds), paired by seed:
 * {matches, wins: [before, after], only_before, only_after, changed, points, clear, goals_a_match: [..], minutes: [..]}.
 * `clear` is toyClear with the change as the toy (helps = the after side wins more). Undefined when the seeds differ.
 */
export function pair(before, after) {
  const b = new Map(before.map((l) => [l.seed, l]));
  const a = new Map(after.map((l) => [l.seed, l]));
  if (a.size === 0 || a.size !== b.size || [...a.keys()].some((k) => !b.has(k))) return undefined;
  let changed = 0, onlyBefore = 0, onlyAfter = 0, wb = 0, wa = 0;
  for (const [seed, x] of a) {
    const y = b.get(seed);
    if (playedDifferently(y, x)) changed += 1;
    if (y.result === "win") wb += 1;
    if (x.result === "win") wa += 1;
    if (y.result === "win" && x.result !== "win") onlyBefore += 1;
    if (y.result !== "win" && x.result === "win") onlyAfter += 1;
  }
  const n = a.size;
  const points = Math.round((100 * (wa - wb)) / n);
  const goals = (m) => r1(mean([...m.values()].map((l) => l.goals[0] + l.goals[1])));
  const minutes = (m) => r1(mean([...m.values()].map((l) => l.frames / 3600)));
  return { matches: n, wins: [wb, wa], only_before: onlyBefore, only_after: onlyAfter, changed, points, clear: toyClear(n, changed, onlyAfter, onlyBefore, points),
    goals_a_match: [goals(b), goals(a)], minutes: [minutes(b), minutes(a)] };
}

const CLEAR_WORDS = { nothing: "plays no match differently", little: "changes little", helps: "helps", costs: "costs", not_clear: "not clear yet" };

/** One level's pairing in words: "wins 6 -> 8 of 10 (won 2 it lost, lost 0 it won: not clear yet); 4.1 -> 5 goals a match, 3.2 -> 3.3 min". */
export function pairWords(p) {
  if (p.changed === 0) return `wins ${p.wins[0]} -> ${p.wins[1]} of ${p.matches} (no match plays differently)`;
  const won = `won ${p.only_after} it lost`, lost = `lost ${p.only_before} it won`;
  return `wins ${p.wins[0]} -> ${p.wins[1]} of ${p.matches} (${p.only_after >= p.only_before ? `${won}, ${lost}` : `${lost}, ${won}`}: ${CLEAR_WORDS[p.clear]}); ` +
    `${p.goals_a_match[0]} -> ${p.goals_a_match[1]} goals a match, ${p.minutes[0]} -> ${p.minutes[1]} min`;
}
