# Task: a reference arm for `invariants.many_budget` (from /intake, 30 Nov 2026)

Origin: run `intake-gta6re-1130` (ai-registry), mining a reference index whose runtime forks measure
frame time on shared hobby machines. Two independent forks converged on what the registry's
`perf-regression-gating` already states (`noise-floor-before-the-threshold` step 8,
`baseline-bound-to-build-and-machine`, `host-independent-work-counts`). The seam hunt then found this
gate breaking those rules. Status: **planned, not run.** At the time of the run the machine stood at
83 % CPU against the owner's 70 % rule, and a load experiment that breaks the load rule proves nothing.

## The seam

`engine/kernel/host/invariants.gd:154` gates a pack in a world of many on its frame p50 against an
absolute `BUDGET_MANY_MS_P50 = 1.0` ms (line 16). The figure is written into `contracts/PACK.md:141`
and `contracts/RUNNER.md` (V3). The judge already takes each frame's best time over the idle runs
(`robust_frame_p99`, line 50). That removes a stall in one run, but it cannot remove a machine that is
busy for the whole job.

The record of false reds on unchanged trees:
- 22-23 Nov N3: hockey 1.323 and 1.445 ms.
- 27 Nov: 1.124 ms on main, 1.348 ms on the pre-shift tree.
- 29 Nov: 1.039 and 1.059 ms.

Every verdict explained it as "inherited, wall-clock". A gate that every verdict explains away has
become a recorder.

## Arms

- **A (now):** an absolute p50 of each frame's best over the idle runs, against 1.0 ms.
- **B:** in the same `invariants` job, run a frozen reference pack (one fixed seed pack with a known
  body count) interleaved with the pack's idle runs (A R A R). Take the same per-frame best for both.
  - Gate on the ratio `p50(pack) / p50(reference)` against the ratio a quiet machine gives for a pack
    exactly at 1.0 ms.
  - Keep the absolute p50 as an info line beside it.
  - Add the work count as the hard, host-independent assertion: awake bodies per frame (p50). The
    budget's own comment prices 1.0 ms at about 90 awake bodies at 0.011 ms each.

## Measurable and floor

- **Target:** flips on an unchanged tree. Run `invariants` on hockey 6 times across 30-80 % CPU (through
  the slot governor) under both arms. Count runs whose verdict differs from the quiet verdict.
  A flips today; B should flip 0 times.
- **Floor:** a planted regression must still fail under both arms. Use a copy of a light pack with
  enough added awake bodies to cost about 1.3x the budget on a quiet machine. A planted fail that B
  passes makes B `not-better`, whatever the flip count says.
- **Instrument:** `tl check --tier full --only packs` counts, plus `invariants` reports read for p50,
  ratio and body count.

## Size and gates

About 60 lines in `invariants.gd` plus one selftest case (seeded red on the planted regression).
`contracts/RUNNER.md` V3 and `contracts/PACK.md:141` need an amendment that names the ratio. That is
a Director-only edit and needs the owner's word, which is why this is a task and not a commit.
`tl check --tier full` must stay green with no lower test count.
