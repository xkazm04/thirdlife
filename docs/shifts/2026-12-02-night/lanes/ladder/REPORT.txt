Lane ladder, round 9: WP-05-06, the half_court half (the bot sheet). Tree at 00f7a80c plus the edits below.

Change:
- New engine/packs/half_court/tests/support/sheet.gd. Per level it plays one autopilot match (taps autopilot and
  level_<n>) and reads pack_state every frame for the three rivals:
  - fair: speed_ratio_max = the fastest free-act run (counted from 20 frames after the turbo goes off, so the turbo speed
    bleeding off is not read as a run) and turbo against move.run 5.0 and move.turbo 7.1; aim_max = the level row's aim.
  - present: idle_max_f = the longest stretch one rival stands in act free under 0.3 m/s while the ball is held or in the
    air; verbs (shot, pass, steal, shove, jump, dunk, fake) a live minute for the three together.
  - readable: tell_min_f and tells = frames from coming inside steal.reach of the other side's carrier to an act turning
    to steal or shove.
  - The mind counters (bites, fakes_at_rival, beaten, help) are read from pack_state "mind".
- New tests/bot_sheet_rookie.gd, bot_sheet_pro.gd, bot_sheet_allstar.gd, added to pack.json tests (9 -> 12 units).
- README: one row. Version unchanged: tests only, no play changed.

ok, and one deviation from the plan, by its own rule:
- ok = the match ended and speed_ratio_max <= 1.02.
- The plan's "every given verb at least twice a live minute" bound fails on main: the rivals never fake and never dunk in
  a match at any level, the rookies never pass, and the pro rivals never shove. The plan also says "no bound that fails on
  main without a package that fixes it". So the verbs are reported in `unused` and `slow_verbs`, not judged. WP-05-07 and
  -08 own the rivals' fakes and drives and should turn this into a bound when they land.

Acceptance:
- `tl.sh bot --pack=engine/packs/half_court --test=tests/bot_sheet_allstar.gd --seed=1`: "id":"bot.ok","ok":true and
  "aim_max":1.05 in the result (the finding, reported).
- `tl pack check half_court` (in place): found 12, completed 12, all PASS. The 9 earlier units hash as in round 4
  (bot_match_auto e68500af7f8171df, invariants 415040573cdf5cd4, and the others). The sheets hash fe07bc33 / a333912a /
  d669b705, the same on two runs.
- Perfect cells rookie/pro/allstar, seeds 1-2: before file saved after the test files existed but before the manifest
  edit. After adding the tests: "unchanged frame for frame", same hash 2 in each.
- Fast tier (slot k=1): exit 0. arch 13/13, devx.test 333/333 (332 pass, 1 skipped by the environment), lineage 4/4,
  assets, cards, foreman.typecheck.
- No selftest block reads half_court, so no case rows. No devx output changed.

The sheet's figures (seed 1, one autopilot match a level; reported):
| level | speed ratio | aim | idle_max_f | tells, fastest | unused verbs | under 2 a live minute |
|---|---|---|---|---|---|---|
| ROOKIE | 0.851 | 0.90 | 151 | 5, 27 f | pass, dunk, fake | - |
| PRO | 1.001 | 0.95 | 325 | 2, 4 f | dunk, shove, fake | pass, steal |
| ALL-STAR | 1.001 | 1.05 | 408 | 5, 3 f | dunk, fake | pass, steal, shove |

Read against T4 and T5. These are findings for 05-07 and -08, not bounds:
- A rival stands still while the ball is live for 151 / 325 / 408 frames, against a 120-frame target.
- A reach or a shove starts 3-4 frames after a rival comes into reach at PRO and ALL-STAR, against a 20-frame readability
  target. This is F7, confirmed by the instrument.
- ALL-STAR's aim is 1.05.
- No rival fakes or dunks.

Changed: engine/packs/half_court/{tests/support/sheet.gd (new), tests/bot_sheet_{rookie,pro,allstar}.gd (new), pack.json,
README.md}.

Hand-off notes (the lane can close here):
- Landed tonight: WP-05-01, 05-02, 05-03 (TLHand tap_at/release_at, KERNEL_API 1.32), WP-06-03 (tests-reachable half),
  05-14, the block 870 fix, 05-04 a/b/c, and both halves of 05-06.
- Open: WP-05-05 baselines (machine time, owner-gated), 05-07..05-13, the duel pilot (owner decision 3),
  robot_soccer ladder_hand ok=won (robot lane), and the tl.ladder/1 contract line (Director).
- Watch: tick_timeout trips under load, 5 tonight (3 half_court, 2 shield_wall). Each one re-ran clean, and one happened before any
  change of mine.
