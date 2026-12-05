# Night of 5 Dec 2026: the week plans, the chapters a person sees and hears

**Handshake (owner, 5 Dec ~22:00), his picks:**
- Scope: all four offered lanes: "Easy start in every game", "Sound and feel (plan 04)", "Graphics (plan 02)",
  "Gate ledger, baselines, rivals (06/05)".
- Builders: "One Opus lane per chosen scope".
- Landing: "Land and push by 08:00".
- Hockey's `many_budget` red: "Fix it, time-boxed".

Standing rulings that bind tonight: `docs/plans/week-2026-12-01/README.md` "Owner rulings of 1 Dec 2026" (the hall is
a second house look; robot soccer is the game of the week; ladder baselines and quiet-window perf only on a machine the
owner confirms quiet; CPU and RAM under 75 %). At most 5 agents at once (memory, 24 Nov).

**Base:** `main` at `f59ec0c4` (level with origin; fast tier 6/6, 363 units at 21:58). Land on `main`, push by 08:00.
The verdict list starts at 06:45.

## Machine rule
CPU and RAM under 75 %. The gtai project runs Godot on this machine tonight (4 processes, CPU 57 % at 21:55, not
ours). Every Godot run goes through `docs/shifts/2026-12-05-night/tools/slot.sh` (4 slots, starts only under 62 % CPU;
at most 2 per lane; k = the workers a command really starts). The Director checks load before every dispatch and
landing, and its own runs take slots too.

## Lanes (Opus builders, each in `.claude/worktrees/n1205-<lane>`, branch `n1205-<lane>`)

| Lane | Plan | Packages tonight, in order | Selftest blocks | Godot |
|---|---|---|---|---|
| easy | 10 (+01) | WP-10-04, WP-10-05, then WP-01-10, WP-01-11 | plan's own, else 893-899 | light |
| sound | 04 | WP-04-01, WP-04-03 + 04, WP-04-02, then WP-04-05, WP-04-06 | 721-723, 714, 724-729 | light |
| look | 02 | WP-02-01 + 02, WP-02-03, 04, 05, then WP-02-07, WP-02-06 | 880-889 | heavy (windowed sheets) |
| gate | 06 | WP-06-07, then WP-06-14, WP-06-02, WP-06-13 | plan's own, else 815-819 | heavy (two recordings) |
| hockey | (07/06 decision 3) | the old hockey's `many_budget` under 1.0 ms, 2 hours, or the cause | 820-824 if any | medium |
| rivals | 05 | WP-05-07, WP-05-08 (half-court); starts when hockey ends | 951-959 | medium |

Five agents at once: easy, sound, look, gate, hockey; `rivals` takes hockey's place.

**Not tonight:** WP-05-05 ladder baselines and 07's quiet baselines (ruling 4: gtai is running, the owner has not
confirmed a quiet machine); the paid proof jobs; animation (plan 03); robot soccer rule changes (they wait on the
knockdown-bar ask); anything in `contracts/`.

**Eye and ear.** The look lane's before / after pairs are judged by the Director (Fable) by eye before each landing.
The sound board and the sheets go to the owner in the verdict: no figure stands in for his ear, hand and eye.

**Kernel API.** easy (WP-10-04), sound and look each add API: one `KERNEL_API` step per landing, in landing order;
the Director renumbers the later lander.

## Landing
A lane ends a round with `LANDABLE:` in its final message. The Director reads the diff, looks at the stills, re-runs
the acceptance lines through the governor, commits and merges with `tools/land.sh` in the primary checkout (branch
checked first), runs the fast tier on `main` (and every suite that pins a touched file), and reverts on red. The first
merged tree of the night also gets the full tier. Landed lanes get their next package by message, on a tree
fast-forwarded to `main`. A lane silent for 60 minutes gets a status ask, at the second standup a deadline.

## Times
Standups hourly at :17 (first 23:17). Verdict list 06:45: final landings, full tier on a quiet machine (clock
cases reread alone), `tl arch --index`, export + `export.sh check` after the last commit, push, VERDICT.md and its page.

## Launched (22:14)

| Lane | Worktree | Agent | Started |
|---|---|---|---|
| easy | `.claude/worktrees/n1205-easy` | a9137923a3b6d0d4d | 22:14 |
| sound | `.claude/worktrees/n1205-sound` | aa5f1b03a2a05d573 | 22:14 |
| look | `.claude/worktrees/n1205-look` | afb05b20907f3e9e6 | 22:14 |
| gate | `.claude/worktrees/n1205-gate` | a1b5ef7fe3fc49bf5 | 22:14 |
| hockey | `.claude/worktrees/n1205-hockey` | ae6a247b65777f1e5 | 22:14 |
| rivals | `.claude/worktrees/n1205-rivals` | a89754b9e0aaf5090 | 23:49 |

All trees cut from `039df917` and prepared by `tools/prep-tree.sh` (two class-cache imports crashed at exit 139 and
reran clean). Preflight: fast tier on main 6/6 PASS; sleep off; disk 239 GB free; RAM 28.8 GB free; CPU 59 % (gtai).
Timers: standup hourly at :17 (job 829db830), verdict list 06:45 (job 1fa60dab).
