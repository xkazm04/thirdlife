# Night of 2 Dec 2026: the week plans, first chapters

**Owner's words (2 Dec, ~23:00):** "Other dev processes are paused, the PC is yours to proceed with next chapters of the
plan again until 9:00 tomorrow." Earlier (1 Dec): "Proceed with awareness of PC resources, periodically check before
dispatching any builder so we keep usage below 75% CPU and RAM." Rulings of 1 Dec: `docs/plans/week-2026-12-01/README.md`
section "Owner rulings of 1 Dec 2026" (robot soccer is the one game of the week; the hall is a second house look;
parallel gate shards allowed; ladder machine time approved, and tonight the owner gave the machine).

**Base:** `main` at `3485d9f3` (plans committed). Land on `main` without pushing. Land-by 09:00; the verdict list starts
about 07:15 on a quiet machine.

## Machine rule
CPU and RAM under 75 %. Every Godot run goes through `docs/shifts/2026-12-02-night/tools/slot.sh` (4 slots, starts only
under 60 % CPU; at most 3 per lane). At most 5 agents at once (the owner's cap). The Director checks load before every
dispatch and every landing.

## Lanes (Opus builders, each in `.claude/worktrees/n1202-<lane>`, branch `n1202-<lane>`)

| Lane | Plan | Packages tonight, in order | Selftest blocks | Godot |
|---|---|---|---|---|
| gate | 06 | WP-06-01, WP-06-04, then WP-06-05 (shards allowed by the owner) | 805-809 (and what 06 names) | heavy |
| ladder | 05 (+06) | WP-05-01, WP-05-02, then WP-05-03; the tests-reachable half of WP-06-03 if time remains | 950-959 | medium |
| foreman | 09 | WP-09-01, WP-09-06, WP-09-03, WP-09-05, then WP-09-07, WP-09-09 | none (TS tests) | none |
| robot | 01 | WP-01-03 (paper), WP-01-02 (lab at 100 seeds), WP-01-04 (R1), then WP-01-05 (R2) | 820-829 | medium (lab: CPU) |
| home | 08 | WP-08-01, WP-08-02, WP-08-08, then WP-08-04 | 769, 771, 772, 777, 778, 779, 783 (08's own) | light |

De-duplication across plans: WP-05-01 owns `devx/lib/commands/ladder.mjs` (it supersedes the ladder half of WP-06-03
and WP-01-01's `ladder_main.sh`). The robot lane reads ladders through `tl ladder` once the ladder lane lands, and
through the lab until then.

Not tonight: the paid proof jobs (09 day 6), exports before the verdict, every package past a plan's day 3.

## Landing
A lane ends a round with "landable" in its final message. The Director reads the diff, re-runs its acceptance lines,
computes the overlap, merges on `main` in the primary checkout (`git branch --show-current` before each commit), runs
the fast tier there, and the full gate on the first merged tree. Red on main means revert the merge. Landed lanes get
their next package by message from a tree re-cut from `main`.

## Launched (23:11)

| Lane | Worktree | Agent | Started |
|---|---|---|---|
| gate | `.claude/worktrees/n1202-gate` | a8c750da1f9be02b3 | 23:11 |
| ladder | `.claude/worktrees/n1202-ladder` | ae73a917977905b2c | 23:11 |
| foreman | `.claude/worktrees/n1202-foreman` | add0f8b3c114174a6 | 23:11 |
| robot | `.claude/worktrees/n1202-robot` | aae28e451f1dee0a1 | 23:12 |
| home | `.claude/worktrees/n1202-home` | a3e0e0aebf036eb98 | 23:12 |

All trees cut from `5ccd2118` and prepared by `tools/prep-tree.sh`. Preflight: fast tier on main 6/6 PASS; sleep off; disk 324 GB free.
