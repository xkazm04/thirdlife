# Night of 6 Dec 2026: the held packages of 5 Dec, and the owner's two rulings

**Handshake (owner, 7 Dec ~01:00):**
- Asked for: "lets run nightly scope with all held packages".
- Scope: "Held + both rulings": the four held packages (look WP-02-03, easy WP-01-10, rivals WP-05-07, sound WP-04-02)
  and the rulings of 6 Dec (every engine sound file registered under the amended ASSETS.md; a new game declares its keys
  and levels: PACK.md + lint).
- Builders: "All Opus" (the owner chose it over the recommended 3 Opus + 1 Sonnet, knowing the weekly limit cut 5 Dec).
- Landing: "Land and push by 08:00".

Standing rulings: `docs/plans/week-2026-12-01/README.md` "Owner rulings of 1 Dec 2026"; the answers of 6 Dec in
STATE.md Decisions (hockey's headless fix accepted, the sound bank accepted as built, white ice stays findings, the hash
ledger is tl's own format, no feel key in the report yet). At most 5 agents at once. CPU and RAM under 75 %.

**Base:** `main` at `9960f141` (the two contract amendments, written by the Director before launch; fast tier green at
`8bfcc876`, full tier green on 6 Dec after `ac77248c`). Machine quiet at 00:51: CPU 8 %, 32.8 GB RAM free, 477 GB disk.

## Lanes (Opus; the carried lanes are the same agents as on 5 Dec, resumed with their context)

| Lane | Tree / branch | Packages tonight, in order | Selftest blocks | Agent |
|---|---|---|---|---|
| look | `n1205-look` (main merged, API 1.38) | WP-02-03 finish, then WP-02-04, 02-05, 02-07, 02-06 | 880-889 | afb05b20907f3e9e6 (resumed) |
| easy | `n1205-easy` (main merged) | WP-01-10 finish, then WP-01-11, then WP-10-11 | 893-899 | a9137923a3b6d0d4d (resumed) |
| rivals | `n1205-rivals` | WP-05-07 finish, WP-05-08; **starts when WP-01-10 has landed** (both edit half_court) | 951-959 | a89754b9e0aaf5090 (resumed later) |
| sound | `n1205-sound` (main merged) | WP-04-02, then WP-04-05 (shield wall); WP-04-06 (half-court) only after rivals lands | 721-729 | aa5f1b03a2a05d573 (resumed) |
| rules | `n1206-rules` (from 9960f141) | R1 register every engine sound file; R2 the keys-and-levels lint for new games | 960-969 | new |

Four agents at once (look, easy, sound, rules); rivals takes easy's place when WP-01-10 lands.

**Not tonight:** tuning from the ladder baselines beyond WP-05-07/08; robot soccer rules (the knockdown-bar ask); plan 03.

## Landing
`tools/land.sh <lane> "<subject>"` in the primary checkout (branch checked), after the Director reads the diff, looks at
every still, and re-runs the acceptance lines through the governor in the lane's tree. Fast tier on main after every
merge; every suite that reads a touched file. The first merged tree of the night gets the full tier in a verify tree
(`n1206-verify`), load or not (lesson of 5 Dec). Red on main = revert.

## Times
Standups hourly at :23. Last landing 05:45. Verdict list 06:00: full tier on main (about 90 min), `tl arch --index`,
export + `export.sh check` after the last commit, push by 08:00, VERDICT.md and its page.

## Launched (00:58-01:02)

| Lane | Tree | Agent | Started |
|---|---|---|---|
| look | `.claude/worktrees/n1205-look` | afb05b20907f3e9e6 (resumed) | 00:58 |
| easy | `.claude/worktrees/n1205-easy` | a9137923a3b6d0d4d (resumed) | 00:58 |
| sound | `.claude/worktrees/n1205-sound` | aa5f1b03a2a05d573 (resumed) | 00:58 |
| rules | `.claude/worktrees/n1206-rules` | a6578cdb1c6c5fbdf (new) | 01:00 |
| rivals | `.claude/worktrees/n1205-rivals` | a89754b9e0aaf5090 (to resume after easy's WP-01-10) | - |

Preflight: sleep off; disk 477 GB free; RAM 32.8 GB free; CPU 8 %; no other Godot; carried trees told to re-import
first. Timers: standups at 02:23-05:23 hourly (job 5fac316a), verdict list 06:02 (job 695d0cfe). Director re-runs and
the first full tier go in `.claude/worktrees/n1205-verify` (fast-forwarded to main before each run).
