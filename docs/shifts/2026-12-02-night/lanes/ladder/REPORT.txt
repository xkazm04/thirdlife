Lane ladder, round 6: WP-05-04b, shield_wall's pilot on tap_at (night of 2-3 Dec, tree at 7d2a4a12 plus the edits below).

Change, in tests/support/pilot.gd:
- `lead` is gone: the pilot no longer sends a plain tap early by the hand's mean reaction. At the decision it now calls
  roll_at = hand.tap_at(&"roll", f + maxi(1, left - 10), 4) and parry_at = hand.tap_at(&"block", f + maxi(1, left - 7), 6).
  It uses the returned frames for the block-release window (parry_at + 6) and for the punish gate (parry_at + 8).
- The roll's steer is held from roll_at - 1 - reach to roll_at + min(2, reach). `reach` is the hand's slowest reaction,
  0 for perfect, so perfect keeps its old window. A lapse returns -1: no steer and no press, as a person loses it.
- pack.json: 0.1.1, kernelApi 1.32.
- lineage.json: the fork's "why" now names tap_at. Source sha unchanged; lineage 4/4.
- README: one line.
- No selftest cases changed; block 930 still passes, 2/0.

Proofs:
- Before the edit: perfect l0-l3, seeds 1-2, saved (.tl/lane/sw_before_perfect.json). After the edit, tl ladder --compare
  gives "unchanged frame for frame" in all 4 cells: same hash 2, same result 2 each.
- 30 cells, seed 1, after the edit against before:
  - These hash exactly as before: all 4 idle cells, all 4 perfect cells, and ablonlybash_regular, ablonlyheavy_regular and
    ablonlylight_regular (verbs that never parry or roll, so timed 0).
  - Every cell that parries or rolls shows timed > 0, for example l1_regular 23 (6 late), l3_newcomer 44 (14 late), l3_sharp
    63 (12 late). timed_late counts cues inside mid (6, 11, 19 frames) that could not be timed.
- Watchdog: 2 trips in this round, both tick_timeout of about 255 ms processor time.
  - ablnoheavy_regular, in the BEFORE pass, before any change of mine.
  - ablonlylight_regular, in the after pass. It re-ran clean, hash f85c8392 = before.
  - So I read these as machine load, as in WP-05-04a.
- One-pack gate on a copy (TL_GATE_PACKS_DIR): "FAIL packs ... verb runs 50 of 51", and the failing run is invariants.
  The cause is invariants.many_budget (p50 1.84 ms against 1.0). The copy is "not a pack of the engine's tree", so it is
  held to the village's one-of-many budget. That run covers the idle run and bot_gym, neither of which uses the pilot.
  In place, `tl.sh invariants --pack=engine/packs/shield_wall` gives exit 0: solo_budget p50 1.944 ms against 8.0,
  determinism 805cc728915e323c (equal to the copy's), bot_deterministic.
  The plan's one-pack gate method misjudges shield_wall's budget class. half_court passed only because its p50 is under 1.0.
- Fast tier (slot k=1): exit 0. arch 13/13, devx.test 321/321 (320 pass, 1 skipped by the environment), lineage 4/4,
  assets, cards, foreman.typecheck.
- Shape-reader check (your lesson): no devx output changed in this round.

Changed: engine/packs/shield_wall/{tests/support/pilot.gd, pack.json, README.md}, engine/packs/lineage.json.
Behaviour change: the non-perfect shield_wall cells play differently. A parry or roll now lands within the hand's
reaction spread of the moment the pilot aims at, where before it came from a plain tap sent early by the mean reaction.
The game and its bots are unchanged.
Question: the gate's copy method gets shield_wall's budget class wrong (many_budget). Should one-pack copies pass --home,
or should the plan's method change? That is area 06's call.
Next: WP-05-04c. Its before files (kart and biplane, perfect at 2 seeds and all cells at 1 seed) are running now,
read-only.
