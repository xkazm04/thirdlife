Lane ladder, round 7: WP-05-04c, the kart's flip and the biplane's seed (night of 2-3 Dec, tree at 23e27c0a plus the edits below).

Change:
- bumper_kart_football/tests/support/pilot.gd: the flip is `var d := hand.tap_at(&"jump", frame, 3)` (a cue seen now, so a
  plain reaction), then `flip_second = hand.tap_at(&"jump", d + 8, 3)`. `forward` is pressed on frame flip_second. This
  replaces two independent hand.tap calls.
- bumper_kart_football/scripts/main.gd: each bot car's row in pack_state()["cars"] gains `role` (go, support, goalie,
  from scripts/bot/brain.gd). p1 has no brain, so p1's row omits the key (absent value = absent key).
- biplane_duel/tests/support/hand_pilot.gd: the pilot's rng seed is `... + 7` for every hand, not hand_profile.length().
  7 is the regular and perfect stream.
- pack.json: kart 0.2.1 and kernelApi 1.32; biplane 0.2.1 (it uses no new API, so kernelApi stays 1.31). One README line
  in each pack.
- No selftest cases changed. Block 910 (kart) still passes: kart.gym, kart.contact, manifest.

Red first (a throwaway copy of ablfull_regular logging the frames the game sees `jump` go down; never committed):
- Before the change: flip gaps 6 to 12 frames over seeds 1-3 (82 flips; plan predicted 6 to 13).
- After: 6 to 10 (70 flips). That is the plan's target exactly.

Proofs (before files saved before any edit, .tl/lane/{kart,plane}_before_*.json):
1. Pilots only, perfect cells, seeds 1-2:
   - kart rookie/pro/allstar_perfect: "unchanged frame for frame".
   - biplane rookie/pro/ace_perfect: "unchanged frame for frame".
2. Biplane, all 35 cells, seed 1, against before: exactly the seed line's prediction.
   - Hash for hash: every perfect, regular and idle cell (19 cells, ablation cells included).
   - Moved: only the sharp and newcomer cells (16), whose names were not 7 letters. 3 of those kept their results.
3. Kart, with the role key added, perfect cells seeds 1-2: "same results, state differs". Same result 2, same hash 0 in all three.
4. Kart, seed 1, all 23 cells (direct runs):
   - Every cell whose hand may flip shows timed > 0. For example rookie_regular 42 (21 late), allstar_newcomer 16 (8),
     ablonlyflip 66 (33).
   - Half of each count is late, by design: the flip's first tap is a reaction to a cue seen now.
   - The cells that cannot flip (abldriveonly, ablnoflip, ablonlyboost, ablonlyjump) and idle show 0.
   - The plain held jump (`jump`, 12 frames) still goes through hand.tap (a reaction): the plan leaves it alone.
5. One-pack gate in place: `tl pack check bumper_kart_football` gives found 11, completed 11, all PASS.
   `tl pack check biplane_duel` gives found 7, completed 7, all PASS. Both match the plan's counts (11, 7).
6. Fast tier (slot k=1): exit 0. arch 13/13, assets 4/4, cards 3/3, devx.test 333/333 (332 pass, 1 skipped by the
   environment), foreman.typecheck, lineage 4/4.
7. Readers of changed output (your lesson): only the kart's state gained a key. selftest.d reads the kart only in block 910,
   which I ran (PASS). No devx output changed.
- Watchdog trips this round: none in 23 + 35 + 6 + 6 + 3 + 18 runs.

Changed: engine/packs/bumper_kart_football/{tests/support/pilot.gd, scripts/main.gd, pack.json, README.md},
engine/packs/biplane_duel/{tests/support/hand_pilot.gd, pack.json, README.md}.

Behaviour changes:
- Every kart hash moves once (the role key).
- The kart's non-perfect ladder cells play differently: the flip's second tap is timed.
- The biplane's sharp and newcomer cells play differently: one pilot stream for every hand.
- Neither game nor its bots changed.

WP-05-04 is now complete: a, b and c.
Next, not tonight (your ruling): the WP-05-05 baselines. Owner decision 3 (the duel's pilot) is still open.
