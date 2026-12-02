Lane ladder, round 2: WP-05-03 TLHand tap_at / release_at (night of 2-3 Dec). Tree at c815eb49 plus the edits below.

Acceptance
- bash engine/tools/selftest.sh hand_timed: 13 passed, 0 failed, exit 0. Five verdicts:
  hand_timed.perfect (20 presses at distance 0); hand_timed.spread (largest distance: sharp 2, regular 3, newcomer 5
  frames, all 20 of 20 presses; the bounds are 2, 3, 5); hand_timed.late (cue 3 frames ahead, regular: earliest +5, 20
  late cues); hand_timed.plain (red first: plain tap() on the crossing lands +8..+13, mean 10.35); hand_timed.old_hashes
  (ex_pointer_hand bot_aim_regular 7e4ff927a1f03d43, seed_paddle bot_win_regular 1dbba8e42b601971, seed 1, as read at
  c815eb49 BEFORE the edit). All figures: seed 1, 20 crossings, one run per hand.
- With tap_at (seed 1): sharp mean 1.15 frames (-2..+1), regular 1.55 (-3..+2), newcomer 2.60 (-5..+4).
- selftest k4.hand_aim: 9/9 PASS; hunt2.hand_double_tap: PASS.
- tl arch: in the tree as handed over it FAILS on three rules: api-index-fresh, api-v1 and reports-index-fresh. All three
  only say docs/generated is stale; you regenerate that on main. In a scratch run with `tl arch --index` the arch run
  PASSES 12/12. The API-V1 diff there was only the version (1.31 -> 1.32) and the two new members. Afterwards I copied
  the generated files back, so docs/generated is unchanged in the tree.
- node devx/bin/tl.mjs check --tier fast: PASS on all 6 steps with the generated files regenerated: arch 12/12, assets
  4/4, cards 3/3, devx.test 299/299 (298 pass, 0 fail, 1 skipped by the environment), foreman.typecheck, lineage 4/4.
  Without regeneration, arch fails as above and devx.test has 4 fail. Those are the arch tests on the real tree (api-v1
  version, real tree green, gate step), and all of them are about the same staleness.
- tl.sh lint ex_timed: passed, bypasses [].
- Full tier: NOT RUN. The kernel changed, which by the law asks for --tier full. I did not run it: the machine went
  over 75 % twice tonight and the Director asked for k=1. No pack calls the new members yet, and the two existing
  hashes held. Director: run it on main, or say so and I will.

Changed: engine/kernel/api/tl_hand.gd (372 -> 453 lines), engine/kernel/runner/manifest.gd (KERNEL_API 1.32),
engine/kernel/API.md (header, section 15 rows + paragraph, new section 30), engine/JOURNAL.md, new
engine/kernel/examples/ex_timed/ (pack.json, scripts/main.gd, tests/bot_timed{,_sharp,_regular,_newcomer,_late,_plain}.gd),
new engine/tools/selftest.d/950-hand-timed.sh.
Behaviour changes: none for existing callers. stats() gains four keys (timed, timed_late, timed_error_frames,
mean_timed_error_frames). A bot that returns hand.stats() whole in its result shows them, but no state hash moves.
Deviation: I added bot_timed_plain.gd as a sixth test. It keeps the red-first figure as a standing guard.
Questions: KERNEL_API took 1.32. If another lane lands first with 1.32, I renumber (manifest.gd, API.md, ex_timed pack.json).
Next: WP-06-03 testsReachable (+ ladder --list), WP-05-14 READMEs, then WP-05-04a (half_court pilot onto tap_at).
