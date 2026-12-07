# Bumper-kart football (house game)

Rocket League's Soccar on the pier, in bumper karts: three against three, five minutes, the most goals wins, a draw
goes to overtime by golden goal. Rebuilt on the night of 29-30 Nov 2026 (lane G-kart) from the Create pack
`n_kart_shelled` v0.1.12: the game owns its simulation (direction 8), on Rocket League's own numbers.
Play it with `tl play bumper_kart_football`.

| Key | Does |
|---|---|
| W / S (or the arrows) | throttle, brake and reverse; in the air: nose down / up |
| A / D | steer (a car turns only while it moves, as RL's); in the air: turn |
| SHIFT or left mouse | boost (100 a tank, 3 s; pads refill it: the small discs 12, the brass lamps 100; on an empty tank SHIFT beeps and the screen says so) |
| SPACE or right mouse | jump (hold for the full height); again in the air: a double jump, or with W A S D held a flip that way (+500 uu/s, the hardest hit) |
| C | ball cam on / off (on: the camera keeps the ball in view) |
| R | after the final whistle: a new match; held 45 frames during play: start the match again (a tap does nothing) |
| 1 2 3 | the bots' level (rookie, pro, allstar), before a match's first GO and on the final card |
| Enter | on the final card after a win below allstar: the next level |

Contact: touch the ball with the kart, it leaves faster than you came; a flip into it hits hardest. Hit a rival at speed
and you bump him off the line; at supersonic speed (boost to the top) nose first, he is demolished for 3 s.

| File | What |
|---|---|
| `data/tuning.json` | every number, in Rocket League's units (uu, 1 uu drawn as 1.6 cm), with its source in the lane's PROOF (docs/shifts/2026-11-29-night/lanes/G-kart/PROOF-G-kart.md, 0a) |
| `data/match.json` | the team size (1-3), the bots' level (rookie, pro, allstar), abilities switched off (a data flag: subtract before adding) |
| `data/bots.json` | the bot levels: the same brain, clumsier numbers (reaction, aim error, wobble, which verbs); `mates`: `level` puts your two mates at the chosen level too (Rocket League's offline rule), a level name fixes them there. A key the brain does not read is a script error at setup (`scripts/main.gd` BOT_KEYS) |
| `data/scenes.json` | the staged scenes of the ball (step 2) |
| `scripts/sim/law.gd`, `car.gd` | the simulation: car (throttle curve, boost, brake, coast, RL's turning curvature, jump with hold, double jump, flip), ball (gravity, drag, restitution), arena (boards, glass to the ceiling, goal boxes, posts and bar), car-ball (inelastic + the Psyonix push), car-car (bump, demolition) |
| `scripts/bot/brain.gd` | the bots: three roles (go, support, goalie), the kickoff flip, flips and jumps into the ball, pads |
| `scripts/view/hud.gd` | the broadcast HUD (7 Dec, kernel 1.41): the score bar (RED, clock, MINT, the level chip), the BOOST row, the key strip, banners for the countdown, GO, a goal, a demolition, an empty tank and the final card |
| `scripts/view/*` | the drawing: pose (lean, squat, hands, flip roll, landing squash, flame), camera (ball cam / car cam), boards, goals |
| `gen/pier/*`, `data/look.json` | the pier (WP-02-06, 6 Dec): scenery colours are palette keys drawn through one `TLMesh` per batch (glowing keys for the lamps), the sea is the style's water, the sky and its hour are the style's (`TLStyleMood.clock` 0.68 at frame 0 in `scripts/view/view.gd`); no band, sun or glint is built as geometry |
| `scripts/main.gd` | the match: kickoff, countdown, goals, overtime, HUD, test hooks (no keys: `t_gym`, `t_size_N`, `t_level_X`, `t_no_<ability>`, `t_scene_<name>`) |

| Test | Stair step |
|---|---|
| `tests/bot_gym.gd` | 1: every key's first drawn answer (frames), the tempo rows against RL, the eye (support/eye.gd) every frame |
| `tests/bot_object.gd` | 2: the ball's staged scenes (`data/scenes.json`) against RL's law: the touch, the boost touch, the flip shot, a jump into a dropping ball, a ball into a still kart, the boards, a drop, a shot, the bar, the roof |
| `tests/bot_first_level.gd` | 0.2.2 (WP-01-11, the first match): a fresh start is rookie and the level line names 1 2 3 during the first countdown; level_2 there gives pro without a restart; level_3 while live changes nothing; R tapped does nothing, R held 45 frames starts one new match |
| `tests/bot_contact.gd` | 3: bump, being bumped (p1's keys dead for the stun), demolition (3 s out), a soft push, a mate: the frame timelines |
| `tests/bot_bots.gd` | 4: the bots' event rates at each level (every verb a minute, the kickoff, chasing, standing, the answer); `metrics`: the longest stretch one rival stands still (`idle_max_f`) and the rarest given verb a live minute (`verbs_min_per_min`), reported, not judged |
| `tests/bot_first_match.gd` | 5: a newcomer's first match at rookie: the HUD read against the game every frame, the first 30 s, the end card |
| `tests/bot_ladder_<level>_<hand>.gd` | 4: the hand ladder: rookie, pro, allstar x idle, newcomer, regular, sharp, perfect. Not in the manifest (the gate would play 23 more matches): `tl ladder --pack engine/packs/bumper_kart_football --seeds N --par K` finds them on disk and runs them in a copy it stages at `.tl/ladder/bumper_kart_football/` (through the governor with k = K); `--against last` prints each cell before -> after. The night's lane tools (`docs/shifts/2026-11-29-night/lanes/G-kart/tools/run.sh`, `table.py`) still keep each run's touches and goals. The pilot's flip is two jump taps through `TLHand.tap_at`: the first a reaction, the second timed 8 frames after the first one lands (0.2.1; before, two independent taps each drew a reaction) |
| `tests/bot_ladder_abl<cell>_regular.gd` | 5: the mechanic matrix by ablation, 1 v 1 against an allstar rival through the regular hand: the hand without boost, jump or flip, or with only one of them (the same tool) |
| `tests/bot_smoke_match.gd` | the bots alone play a whole match to its end |

## The ladder (baseline, WP-05-05)

Printed by `tl ladder --pack engine/packs/bumper_kart_football --print docs/ladders/bumper_kart_football.json`; no figure typed by hand. Read through scripted hands (`TLHand`): the newcomer figure is an upper bound on a real newcomer. Re-read with `--compare`.

game.bumper_kart_football 0.2.1 at 63c87f95, pack tree 4f027a5502; 12/20/40 seeds a cell; wins of n (Wilson 95 %)

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 15 of 40 (24..53) | 29 of 40 (57..84) | 13 of 20 (43..82) | 19 of 20 (76..99) | 19 of 20 (76..99) |
| pro | 16 of 40 (26..55) | 7 of 20 (18..57) | 30 of 40 (60..86) | 15 of 20 (53..89) | 19 of 20 (76..99) |
| allstar | 21 of 40 (37..67) | 11 of 20 (34..74) | 12 of 20 (39..78) | 29 of 40 (57..84) | 13 of 20 (43..82) |

- abldriveonly_regular: 6 of 12 (25..75)
- ablfull_regular: 4 of 12 (14..61)
- ablnoboost_regular: 2 of 12 (5..45)
- ablnoflip_regular: 8 of 12 (39..86)
- ablnojump_regular: 9 of 12 (47..91)
- ablonlyboost_regular: 10 of 12 (55..95)
- ablonlyflip_regular: 9 of 12 (47..91)
- ablonlyjump_regular: 8 of 12 (39..86)
