Lane robot, night of 2 Dec 2026. Round 5 (last): WP-01-12, scoped by the Director to robot soccer. Tree on main
055d1fd1. Then the lane closes.

ACCEPTANCE
- docs/design/PLAYTEST-CARDS.md: robot soccer's card. It holds FANTASY, 30 SECONDS, the four KILL IF lines (the
  hammer's noted as having nothing to judge), R1 in one line a player feels, two asks (the 90-frame kick hint hold;
  the tackle, keep or cut), the knockdowns and the corner camera to watch for, the three METHOD questions, the [H]
  items 2, 4, 13, 21, 26, 28 and 30 in words, and the build sha. Hokej, half-court and kart: a one-line placeholder
  each. MET.
- engine/packs/README.md: robot soccer's row. git grep --no-index -n "unplayed" -- engine/packs/README.md prints its
  line (23). The other games' rows are not tonight's scope. MET for its scope.
- docs/design/HOUSE-GAMES-DEBT.md: robot soccer's eight rows (the feint, spin, the tackle, T4 knockdowns, the hammer
  shape, the bump's opposite signs, the lab's saturated hands, the newcomer's first-30-s kick), each with its anchor,
  first experiment and whose area. MET for its scope.
- No verdict words. "fun" appears once, in "Nothing on a card says whether the game is fun".
- Fast tier: 6/6 PASS (devx.test 332 pass, 1 skipped). No pack file changed.

CHANGED FILES: docs/design/PLAYTEST-CARDS.md (new), docs/design/HOUSE-GAMES-DEBT.md (new), engine/packs/README.md
(one row), lane STANDUP and REPORT.

HAND-OFF NOTES (lane robot closes)
- Landed tonight: WP-01-03 and WP-01-02 (8395feb0: the design page and pack_cells.mjs); WP-01-04 R1 kept (699615f6);
  WP-01-05 R2 rejected (dd810741); WP-01-06 R3 rejected (055d1fd1); WP-01-12 robot soccer's slice (this round).
- The instrument: engine/cores/rink/lab/pack_cells.mjs reads any rink cartridge's ladder and matrix and pairs a change
  (--against, --against-out). Planning-hand cells cost about 430 s per 100 seeds per worker. One lab run at a time, at
  most 3 workers, k = workers.
- Raw reads kept locally (not tracked): .tl/packcells/robot.soccer-{625dbec255da (main), acbb8d55fa70 (R1),
  7274726e5a9b (R1+R2), 46ffe3ba38bd (R1+R3)}. The current pack's cells are in acbb8d55fa70, so the next experiment's
  before side is cached.
- Never run selftest block 804 (or selftest rink) while a lab run is live: it rebuilds rinklab-thirdlife.exe.
- For the owner: play robot soccer with the card. Two asks (the hint hold, the tackle). The T4 knockdown bar (missed on
  main) needs a decision before any hammer returns.
- Next three this lane would do: (1) the hammer in a rarer shape (bots' share about 0.1, or only the rivals' strikers),
  after the knockdown bar is settled; (2) the matrix at all-star (planning hand 75 %, not saturated) to settle the bump
  and spin; (3) WP-01-07, the second wind, with its lead-change baseline from the raw lines already on disk.
- Not done: Arsenal's ladder and toys check (WP-01-02 step 3, below the cut); the other games' cards and debt rows.
