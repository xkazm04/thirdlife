LANDABLE: WP-01-11 (lane easy, night of 6 Dec). No API change.

Acceptance (plan 01, WP-01-11)
- tests/bot_first_level.gd seed 1: bot.ok true, "first match: all 4 checks hold": level rookie with no key and the line
  reads "BOTS ROOKIE   1 2 3: LEVEL" in the first countdown; level_2 there gives pro with match_index unchanged;
  level_3 while live changes nothing (line drops 1 2 3); R tapped nothing, R held 45 frames raises match_index by 1.
  Red first on main's kart: ok false, "a fresh start plays at pro, not rookie; ... the level line says 'BOTS PRO'".
- tl pack check bumper_kart_football: 12 of 12 PASS; tl hashes diff 12/12 as recorded after accept.
- Ladder vs docs/ladders/bumper_kart_football.json (20 seeds, par 2): rookie_newcomer 12 of 20 (60 %, 39..78), band at
  least 10 holds; rookie_idle 8 of 20 (40 %, 22..61), reported (no bar this week). Both cells: same result on all 20 seeds
  as the 6 Dec baseline ("same results, state differs"; baseline 29 of 40 and 15 of 40 over 40 seeds).
- Fast tier 6 of 6 PASS.

Kart files changed: data/match.json (level rookie), scripts/main.gd (level_1..3 on 1 2 3 and next on Enter;
_first_match_keys: 1 2 3 before a match's first GO and on the final card, Enter after a red win below allstar, R held 45
frames during play restarts; levels_open; level line and final card lines; pause-card rows; 600 lines),
tests/bot_smoke_match.gd (taps t_level_pro on frame 0: measured at pro), tests/bot_first_level.gd (new), pack.json
(0.2.2, test added), README.md. Also devx/hashes/bumper_kart_football.json.

Hashes moved (accepted with this reason): four new actions (level_1..3, next) enter every run's input hash.
- Same result and frames, only the hash (before/after on seed 1): bot_gym 5443bba1->19758f35, bot_object
  97ed8404->f7e96a09, bot_contact e5602793->de54e505, bot_smoke_match 6d5f26f0->e983ee08 (pinned at pro), bot_bots
  86158993->665ccfbe, bot_first_match c3ee9da7->92106320, bot_camera and bot_round_film ddb57888->ec9e7f09,
  invariants.bot 5443bba1->19758f35.
- smoke and invariants 8014bc8b->129b1bd6: also play at rookie now (no bot picks a level).
- New: bot_first_level 96973baa.

Still: wp01-11-start-kart.jpg (BOTS ROOKIE   1 2 3: LEVEL under the clock in the first countdown). The kart's own key
lines are still on screen (WP-10-11). Not exercised by a test: Enter after a win (needs a won match).
