# Robot Soccer: three robots a side on hockey's core (lane G-robot, night of 29-30 Nov 2026)

Robot soccer is the second cartridge on the rink core (docs/design/DIRECTIONS.md direction 10): thirdjam's simulation,
bots, camera and controls (the rink core, `engine/cores/rink`) carry the feel; this pack is the cartridge (a walled
football pitch, a ball for the puck, robots for skaters) and a skin. The reference game is Rocket League (3 v 3 soccar):
its tempo map and verbs are in `docs/shifts/2026-11-29-night/lanes/G-robot/PROOF-G-robot.md`.

Play it with `tl play robot_soccer` (the core must be built: `bash engine/tools/rink.sh build`).

| Key | Does |
|---|---|
| W A S D (or the arrows) | drive, camera-relative: W is away from the camera |
| the mouse | the kicking foot points at the cursor's spot on the grass (close in: held ahead) |
| left button | with the ball: kick (hold to charge: harder and higher, a chip); without: shove (hold: brace) |
| right button | with the ball: pass (hold: a lob); without: bump (a body check; fast enough, it knocks a robot over) |
| Space | jab the foot at the ball (a tackle) |
| Shift | boost (a 3 s tank that refills) |
| Ctrl | brake |
| wheel, E | dribble feint, spin |
| R | a new match |

**A goal must be kicked** (R1, 2 Dec 2026, `net_carry_wall` in the rules sidecar): a ball you carry stops on the goal line; kick it in. At the line the hint says KICK IT IN: LEFT BUTTON (at most three times a match, `data/kick_hint.json`; measured in `docs/design/ROBOT-SOCCER.md` section 7).

The match: 3:00 on the clock (Rocket League plays 5:00), the leader wins at the horn, a tie goes to a golden goal.
The header says GOLDEN GOAL while it plays; the end card says YOU WIN or YOU LOSE with the score and his numbers.

## Lineage (held by the gate, not by this page)

"Unchanged" in the files table below is held by `engine/packs/lineage.json`: robot_soccer is in the family of `engine/templates/rink_game` (with
hokej and arsenal_hockey, as its `"base": "rink_game"` says). Every shared file (`scripts/**`, `gen/**`, `assets/**`, the
tests both have) equals the template's (CRLF read as LF), or is a declared fork with a why and the template file's sha256
at review: `scripts/main.gd` (the robot switch) and the HUD's robot words in `scripts/hud/*`. `tl check --tier fast --only
lineage` fails on any other difference; its report (every fork's +/- lines) is `.tl/last/lineage.json`.

| File | What |
|---|---|
| `data/robot.soccer.cartridge.json` | the game: `tj.cartridge/1` (made from hockey.regular by `docs/shifts/2026-11-29-night/lanes/G-robot/tools/make_cart.py` and the tuned rows file beside it) |
| `data/robot.soccer.rules.json` (and the gym's copy) | the rules sidecar (`tl.rink.rules/1`, the thirdlife core): the rule `net_carry_wall` (a carried ball cannot cross the goal line: R1) and a level table, the rookie bots clumsier (later to react, a looser aim, a step slower, they shove) and the rookie mates too, so a newcomer's hand can win at rookie and an idle one cannot |
| `data/match.json`, `data/skin.json`, `data/view.json` | the cut and the bots' level, the words, `robots: true` (robots, ball, pitch) |
| `gen/pitch.gd` | the cartridge's rink drawn as a walled football pitch (grass, lines, walls, white goals) in a stadium of kit parts built from the rink's size (WP-02-07, 6 Dec: stands with a seated crowd on four sides, four masts, two scoreboards, flags, an entrance under bunting, pines); `react` makes the crowds rise for 90 frames after a goal; `scripts/main.gd` asks `TLStyleMood` for noon with no cloud shadows at frame 0 |
| `gen/robot_build.gd`, `scripts/robot_view.gd` | the robots: low rovers on two wheels (0.81 m tall, so the camera sees the carried ball over them) (the sim's blade is the kicking foot: two fixed-length bones) and the ball, posed from the snapshot |
| everything else | the rink_game base (`engine/templates/rink_game`), unchanged but for `scripts/main.gd`'s robot switch |
| `data/robot.gym.cartridge.json`, `data/gym.json`, `data/gym_rows.json` | the gym's cut (the human clear of the ball) and the tempo bands it is held to |
| `scripts/hud/*` | the base's HUD with the robot words (KICK, BUMP, TACKLE, DRIVE, BOOST; ROUND, KICKOFF) and the skin's `words` over the banks |
| `tests/bot_gym.gd` | stair step 1: every key answers within 3 frames; speed, first step, stop, turn, boost against Rocket League's rows; visual checks |
| `tests/bot_ball.gd`, `data/ball_rows.json` | stair step 2: the ball's scenes (pick-up, carry, tap kick, the wall, full kick and lift, spin) and how much of the carry the robot hides the ball from the camera |
| `tests/bot_contact.gd`, `data/contact_rows.json` | stair step 3: the bump, the demo (with the boost: down 3 s) and the shove, each with its wind-up, impact and reaction frames (the key-less `contact` action: the gym with the parked robots drawn) |
| `tests/bot_match_visual.gd` | a whole match with every robot checked every frame (under the grass, bone lengths, pops, robots drawn into each other, the ball, the camera in the robot) |
| `tests/bot_words.gd` | no hockey word left in anything the commentator or the robots say |
| `tests/bot_round.gd` | stair step 5: on the 3:00 clock the header says ROUND 1 the whole match (never ROUND 2 after a goal, no MATCH card mid-match) and GOLDEN GOAL at 0:00 while a tie plays on |
| `tests/bot_first30.gd` | the first 30 seconds (WP-01-04): PLAY NOW at ROOKIE through the newcomer hand; his first touch, first kick and first goal in frames, and the KICK IT IN hint |
| `tests/support/ladder_hand.gd`, `tests/bot_ladder_<level>_<hand>.gd` | stair steps 4-5: one whole match at a level through a person's hand (TLHand: idle, newcomer, regular, sharp, perfect) with a brain that uses every verb; `pro{no,only}<verb>_regular` are the ablation cells. Not in the manifest (the gate would play 28 more matches): `tl ladder --pack engine/packs/robot_soccer --seeds N --par K [--cells a,b]` finds them on disk and stages a copy at `.tl/ladder/robot_soccer/` that names them; the ablation cells print apart from the level x hand grid; `--against last` gives before -> after |
| `tests/` (the rest) | the base's match, first match, skin and toys tests |
