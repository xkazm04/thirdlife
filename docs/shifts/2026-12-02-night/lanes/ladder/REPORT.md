Lane ladder, round 1: WP-05-01 + WP-05-02 (night of 2 Dec)

Plan vs code: main had already moved past the plan. challenge-2026-12-01 packs-B (on main) finds cells on disk, stages a copy,
and prints the grid, inversions and --against. findCells over the 10 house packs gives 183 cells, 37 listed (the plan's
183, file read, no Godot). The plan's red-first step (half_court "found 0 cells") is not red on main any more. The code
wins; I built the rest of WP-05-01 and all of WP-05-02 on top of it.

WP-05-01 acceptance
- node --test devx/test/ladder.test.mjs: 24 pass, 0 fail (with ladderfile: 30/30). New cases: Wilson interval(10,20)=30..70,
  (20,20)=84..100, (0,20)=0..16; par 2 by default, TL_LADDER_PAR, cap 3 (--par 4 gives exit 2 and runs nothing); --from; unread
  won fails the cell with the cards' sentence; the draw rule; the staged copy is removed after a run and after a thrown error,
  and .godot is not copied; order_breaks; hockey columns only when reported; runs (seed, won, gf, ga, frames, hash) in JSON.
  Cells found on disk, staged manifest lists them, and listed-only means no copy were already covered by packs-B 1-3 and still pass.
- slot.sh 1 ladder -- tl ladder --pack engine/packs/half_court --seeds 1 --cells rookie_idle --par 1 (run with --save):
  "PASS  ladder:rookie_idle 23509 ms [1/1] 0 of 1 won (0 %, Wilson 95 % 0..79) through the idle hand, seeds 1..1",
  JSON "cells_found":1,"cells_completed":1, exit 0. That is 1 seed through the idle hand, rookie level.
- Parity: tl ladder duel wall_perfect seed 1 has run hash 45dec3a4052f83b2. tl.sh bot gives state_hash 45dec3a4052f83b2a5620e5f...
  The two are equal.
WP-05-02 acceptance
- node --test devx/test/ladderfile.test.mjs: 6/6 (round trip, --save refuses incomplete, unknown keys at every level, merge
  refusals: tree, dirty, version, overlapping seeds, changed re-hash; compare on equal and different hashes).
- Godot: --save .tl/lane/hc_save.json, then the same cell with --compare gives "rookie_idle 0 of 1 (0..79) -> 0 of 1 (0..79) +0 wins;
  seeds in both 1, same hash 1, same result 1; unchanged frame for frame". --print exits 0.
Gates: node devx/bin/tl.mjs check --tier fast gives exit 0, with PASS on arch 12/12, assets 4/4, cards 3/3, devx.test 291/291,
foreman.typecheck and lineage 4/4.

Changed: devx/lib/commands/ladder.mjs, devx/lib/ladder/cells.mjs (stagePack: run-<pid> copy, drop(), skips .godot),
devx/lib/ladder/grid.mjs (orderBreaksOf, ORDER lines), devx/test/ladder.test.mjs; new devx/lib/ladderfile.mjs and
devx/test/ladderfile.test.mjs.
Behaviour changes, with the test expectations they moved:
- --par default 6 -> 2, and the most it allows is 3.
- The interval is now Wilson: 10 of 20 reads 30..70, where it read 28..72.
- Draws: a won game with equal goals no longer counts as a draw (one H9 test moved from 3 to 2), and 0:0 is not a draw.
- A run without a boolean won used to count as a loss. It now fails its cell.
- The staged copy moved from .tl/ladder/<p>/<p> to .tl/ladder/<p>/run-<pid>/<p> and is deleted after the run (packs-B 2 now
  checks the manifest during the run).
- --against and last.json are unchanged.
Questions: contracts/PACK.md:205 still says every cell is listed and the gate runs one seed of each (Director only).
Three READMEs still point at dead commands (WP-05-14).
Next: WP-05-03 TLHand tap_at/release_at + ex_timed + selftest 950; then WP-06-03 testsReachable; then WP-05-14 READMEs.
