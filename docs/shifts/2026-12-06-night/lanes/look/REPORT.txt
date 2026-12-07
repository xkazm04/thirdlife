LANDABLE: WP-02-07 robot soccer gets a stadium (lane look, night of 6 Dec)

What: gen/pitch.gd builds a stadium round the pitch from the cartridge's length_m and width_m with TLKit.build (a
Create change of the rink size moves it): stands + crowd on the long sides (9 m outside the wall, length L - 8) and
behind each goal (12 m behind the goal line, length W - 10), four light_mast (16 m), two scoreboards, four flags
(bot_body, car_blue), an entrance in a corner under bunting, twelve pines beyond the corners. react() makes the four
crowds cheer for 90 frames after a goal event (drawing only). scripts/main.gd: 7 lines: keep the pitch script and node,
TLStyleMood.apply(ctx.root, "noon", {"clouds": 0.0, "reach": 110.0}) at frame 0 in the branch that had no light call,
and the react call beside react.frame(snap). No cartridge, rule, bot, HUD or match_view change.

Acceptance
- lookaudit.sh audit --targets robot_soccer: PASS sky_walls 0, kit_parts 32 (target 16+), crowd 1663 (target 400+);
  before: FAIL kit_parts 0, crowd 0 (red first). mood "noon".
- tl.sh bot bot_match_hand seed 1: bot.ok true, "13212 frames, score 11:0, ... core hash 95ff28f0dc6cf8df" before and
  after (the core's own hash equal); state_hash f2a2ddeb128398a2 -> 8507f60c04050a7f.
- tl pack check robot_soccer: lint, smoke, 12 bots, invariants PASS; hashes: 14 rows moved, every frame count equal.
  Accepted with tl hashes accept --pack robot_soccer (reason: the stadium's static bodies; the state hash covers every
  body under the pack; the sim did not move). Moved rows: smoke, invariants, invariants.bot and all 11 bot rows
  (bot_ball, bot_contact, bot_first30, bot_first_match, bot_gym, bot_match_hand, bot_match_visual, bot_round, bot_skin,
  bot_toys, bot_words). After accept: PASS hashes:robot_soccer [14/14] as recorded.
- looksheet.sh: PASS band robot_soccer luma 0.89 sat 0.97 (before 0.93 / 1.04).
- Block 880 (TL_QUIET, as the gate runs it): 14 passed, 0 failed. Fast tier: PASS 6/6 steps.

Stills (stills/): wp0207-robot-f600-before-after.jpg and wp0207-robot-f1500-before-after.jpg (the house sheet's
follow camera, same frames, before | after: a full stand behind the far wall instead of a lime field to the horizon);
wp0207-robot-top-after.jpg (the top camera at frame 600: the end stands at both sides). Not captured: a cheer (needs a
frame right after a goal).

Lineage: scripts/main.gd is already a declared fork of rink_game (the fork compares the source's sha, unchanged).
Triangles in the run: 144062 (look audit). Changed: gen/pitch.gd (+75), scripts/main.gd (+7, CRLF kept), README.md,
devx/hashes/robot_soccer.json.
Next: WP-02-06 kart part A (sky walls out, sea, mood, palette keys).
