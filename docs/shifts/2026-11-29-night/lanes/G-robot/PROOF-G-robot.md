# G-robot proof: Robot soccer to hockey parity (night of 29-30 Nov 2026)

Lane tree `.claude/worktrees/d29-robot`, branch d29-robot. The game: `engine/packs/robot_soccer/` (a house game: the
rink_game base plus a robot soccer cartridge, skin, pitch and robots). Every figure names the hand or probe it was read
through. `[estimate]` = a number I could not source.

## Step 0: teardown

### 0a. The Create game played as a person (window, real keys)

Run: the Create game (`.tl/proof-games/n_robot_taught`, v0.1.12, copied to `.tl/robot/n_robot_create`; the original is
untouched) in a window at 60 fps through `teardown/newcomer.devices.json` (a newcomer's stream: first only the keys the
screen names, then the W A S D a person tries), filmed by `tools/winplay.sh`. The run was cut at frame 1146 (19 s) by
my own wrapper's timeout, which counted the wait for the shared window lock; 19 s was enough to see the list below.
Contact sheet (1 frame a second): `stills/step0_create_newcomer_sheet.jpg`.

What stops a person from playing or winning (seen in the window, worst first):
1. **The screen never says how to move.** The hint line names Space (slide / shoot), A or D (pick a corner), F (hammer),
   Q (magnet) and R; W A S D are named nowhere. A newcomer who trusts the screen taps Space and stands.
2. **The first goal is not his.** The opening hands the ball to a scripted set piece: 1-0 at 0:04 while the newcomer
   only tapped Space. The win condition is not learnt; the first thing he sees is a goal he did not make.
3. **Bodies stuck: the player's robot drives into the goal net and stays there** (0:11 to 0:17 of the sheet), the camera
   behind the net looking at the stands. Nothing pushes him out; the screen does not say why he cannot move on.
4. **A HUD line that lies by staying**: "Hold F, let go: SMASH" fills the hint line for ten seconds whether or not a
   hammer target is near, so the line that should teach the next key never changes.
5. **Noise for a press at nothing**: Q at nobody still flashes YOINK! and ZAP! across the screen (0:16, 0:17): the
   answer to a key is big when it did nothing, so the eye cannot tell a hit from a miss.
6. **The ball is lost to the eye**: a white ball on a pale green pitch from a low camera; in the clutter it reads only
   when it is at your feet (0:04 to 0:07).
7. **The juice is the game**: two of six keys (F hammer, Q magnet) are crazy abilities; the plain game (move, pass,
   shoot, tackle) was never proved alone (direction 9: subtract before adding).

Decision (the brief's start): **rebuild as a cartridge on the rink core** (direction 10). The Create pack gives only the
look ideas (yellow and blue robots with big round eyes, the dark chest plate and lamp), and later the hammer and magnet
as cartridge abilities once the plain game stands.

### 0b. The reference: Rocket League (Psyonix, 2015), soccar 3 v 3

Sources: rlgym's game values sheet (https://rlgym.org/Cheatsheets/game_values; field, goal, ball, car max speed,
supersonic, boost, gravity, demo respawn), C. Devlin's RLBot ground kinematics page
(https://callumdevlin.github.io/ProjectPages/rlbot/ground-kinematics/; throttle top 1410 uu/s, throttle acceleration
1600 -> 160 uu/s2, braking 3500, coasting 525, time-to-distance table). 1 uu = 1 cm.

**The tempo map** (the player's units: shares of the field, the body's own length, seconds):

| # | Row | Rocket League | how |
|---|---|---|---|
| T1 | crossing the field's length at drive speed, from rest | 102.4 m at 1410 uu/s, 40 m in 3.57 s then 14.1 m/s: **7.9 s** | back walls +-5120 uu; the kinematics table |
| T2 | the first step: 10 % of the field's length from rest | 10.24 m in **1.38 s** (1000 uu) | kinematics table |
| T3 | boost against drive top speed | 2300 / 1410 = **1.63** | car max speed, throttle cap |
| T4 | the boost tank | **3.0 s** of boost (33.3 a second) | consumption rate |
| T5 | the hard stop from drive top | 14.1 m/s at 35 m/s2: **0.40 s, 2.84 m = 2.4 car lengths = 2.8 % of the field** | braking 3500 uu/s2; car length 1.18 m [estimate] |
| T6 | ball top speed against car top speed | 6000 / 2300 = **2.6** | ball and car max speed |
| T7 | the goal mouth's share of the field's width | 17.86 / 81.92 = **0.218** | goal centre to post 892.755 uu |
| T8 | goal height against the ball | 6.43 m / 1.825 m = **3.5 ball diameters** | goal height 642.775, ball radius 91.25 |
| T9 | ball against the body | 1.825 m / 1.18 m = **1.55 car lengths** [car length estimate] | |
| T10 | a demolition: time out of play | **3.0 s** (180 frames), only at supersonic (>= 2200 uu/s, 0.96 of top) | demo respawn, supersonic threshold |
| T11 | the turn | **5.5 rad/s** yaw rate at most | car max angular velocity |
| T12 | the field's shape | length / width = 102.4 / 81.92 = **1.25** | walls |
| T13 | team and match | 3 v 3, 5:00, golden-goal overtime [estimate: the game's standard rules, not from the two sources] | |
| T14 | goals in a match | [estimate] about 5 to 6 together in a 5:00 3 v 3 match | not sourced |

**Verbs** (cost / reward / window / answer):

| RL verb | cost | reward | window | answer | ours (rink core button) |
|---|---|---|---|---|---|
| drive, steer | none | position | always | the other's position | skate (W A S D) |
| boost | the tank (3 s), pads to refill | 1.63x top speed, more push | while the tank lasts | shadow defence; take his pads | sprint (Shift): skater.sprint |
| powerslide | speed | the tight turn | held | none needed | brake (Ctrl) and the reverse brake (S) |
| shot (a touch with the nose or a flip) | commits the car, leaves the goal open | a goal | the ball's arrival | a body in the line, the save | kick = shoot (left button; hold: harder and higher, the lift) |
| pass, dribble, flick | possession risk | a mate's shot | the mate open | the cut | pass (right button; hold: lob = saucer), deke (wheel), spin (E) |
| bump | speed spent | the opponent off his line | contact | dodge, jump | body check (right button without the ball) |
| demolition | supersonic speed, boost | a man out 3 s | supersonic contact | keep moving, jump | the knockdown at high closing speed (skater.check_speed_min, knockdown_frames) |
| challenge (50-50) | position | the ball | both arrive | the earlier touch | poke (Space): the foot jab that takes the ball |
| jump, aerial, double jump, flip | time in the air | the ball in the air | 1.25 s | positioning | **not in the core**: no jump verb (CARTRIDGE.md section 6); the lift only puts the ball up |

Copy: the field's proportions in time (T1, T2), boost as a scarce tank (T3, T4), the hard stop (T5), the shot faster
than any body (T6), the walls that play (rink boards), 3 v 3, the demolition as the big hit (T10). Change: the goal is
a low wide mouth (the core's goal is at most 10 m x 1.5 m: T7 is kept, T8 cannot be), the ball is smaller than the body
(the core's puck radius is at most 0.4 m: T9 cannot be), no aerials (no jump verb). Drop: the aerial game.

editor-finding: a ball game on the rink core cannot have a ball bigger than 0.8 m or a goal taller than 1.5 m, and has
no jump; an editor that picks Rocket League as a reference must say which rows the core cannot hold (T8, T9, aerials)
before it promises the game.

### Step 0 exit (20:45)
- Teardown list: 0a above (window run, sheet `stills/step0_create_newcomer_sheet.jpg`). Tempo map T1-T14 and the verb
  table: 0b above (sources named, estimates marked).
- The rebuild exists and runs: `engine/packs/robot_soccer` (base rink_game; cartridge `robot.soccer`, 3 v 3 on a 64 x 46
  walled pitch, a 0.6 m ball, robots on wheels). First look: `stills/first_look_strip.jpg` (follow camera, frames 420-600
  of the first match). Its packs-step verbs (`tools/packgate.sh`, the gate's own verbs for this folder):
  lint PASS, smoke PASS, bot_match_hand PASS (3598 frames, 3:0, scripted hand), bot_first_match PASS (rookie, 3:0 in
  2525 frames, end card held), bot_skin PASS, bot_toys PASS, invariants PASS. `tl check --tier fast`: arch, assets, cards,
  devx.test 230/230, foreman.typecheck all PASS.
- Not yet measured against the tempo map: that is step 1 (the gym).

## Step 1: the gym (exit met 21:00)

`tests/bot_gym.gd`: one robot (the other five parked and hidden, the base's gym mode) on the gym's own cut
`data/robot.gym.cartridge.json` (the same game, the human spawned at (-26, -15) clear of the ball on the centre spot: the
core cannot move the ball, and the first gym run drove over it, carried it and scored), the game's camera, the keys
alone (a perfect hand: each press on the frame it is decided). Bands: `data/gym_rows.json`.

**Every key answers within 3 frames** (frames from the bot's press to the first drawn frame that moved: root, body
pitch / roll / tip or the foot; one frame of input read included): W 1, S 1, A 1, D 1, Space (tackle: the foot jabs) 1,
LMB (shove: rock back, lunge) 1, RMB (bump: lunge) 1, E (spin) 1, Shift (boost: speed and lean) 1, Ctrl (brake) 2.
RMB did not answer at first (a bump pressed at nobody showed nothing): the robot now lunges on the human's press.

**The tempo rows against Rocket League (scaled to this 64 m pitch by the field's length; the robot's numbers are the
gym's, a perfect hand)**:

| Row | Rocket League | Robot soccer (gym) | band |
|---|---|---|---|
| T1 drive top speed | 14.1 m/s on 102.4 m = 8.81 m/s on 64 m | **8.79 m/s** | 7.49..10.13 |
| T2 10 % of the field from rest | 1.38 s = 83 frames | **85 frames** | 70..96 |
| T1 40 % of the field from rest | 3.57 s = 214 frames | **217 frames** | 182..246 |
| T1 the whole length from rest | 7.9 s | 7.98 s (217 frames to 25.6 m, then 38.4 m at 8.79 m/s) | |
| 95 % of top from rest | about 115 frames (the throttle curve) | 92 frames | |
| T3 boost top / drive top | 1.63 (14.37 m/s scaled) | **14.34 m/s = 1.63** | 12.2..16.5 m/s |
| T4 boost tank | 3.0 s | 180 frames (skater.sprint.drain_frames 180) | |
| T5 the hard stop from top | 0.40 s = 24 frames, 1.78 m scaled | **21 frames, 1.40 m** (S, the reverse brake) | 20..28 frames |
| T11 turn | 5.5 rad/s | **5.5 rad/s** | 4.68..6.33 |
| coasting (no keys) | 5.25 m/s2 = 3.3 m/s2 scaled | 1.33 m/s2: **NOT MET**, the core's glide_drag is at most 1 | |

Hokej for feel: the same core law (accel ramp, reverse brake, the lean of the body read from the sim each frame).
Speed in the body's own length: 8.79 m/s / 0.8 m = 11 robot lengths a second (RL: 14.1 / 1.18 = 12 car lengths).

**Visual checks, every drawn frame** (`tests/bot_gym.gd`, and `tests/bot_match_visual.gd` on a whole match of six robots):
no wheel, chassis corner or head under the grass; the leg's two bones 0.62 m each, held to 2 mm; no pitch, roll or tip
over 0.21 rad in a frame; the foot never over 0.6 m a frame; no two standing robots drawn under 0.7 m apart; the ball
never under the grass; the camera never inside the human's robot. Gym: 0 defects in 1861 frames, camera clearance at
least 2.10 m. Match (rookie, scripted hand, 4701 frames x 6 robots, 2 knockdowns drawn): 0 defects, camera clearance at
least 1.59 m.
Defects found and fixed on the way: a roll about the wrong wheel put one wheel 13.5 cm under the grass in every hard
stop; the knock fell 0.34 rad in its first frame (now smoothstep over 11 frames); a hit-stop held the hit pair's poses
and they jumped when it ended (robots are never held now; the camera still holds).

**The camera in the robot (the step-0 still)**: the chase camera is higher and further (height 4.6 m, distance 7 m,
5 m when the walls take its arm; it was hokej's 3.5 / 6 / 3); the check above holds it in every frame of the gym and of a match.
**Robot words**: the HUD's verbs are KICK, PASS, FEINT, SPIN, SHOVE, BUMP, TACKLE, DRIVE, BOOST, BRAKE; "WITH THE BALL";
ROUND and KICKOFF for PERIOD and FACEOFF; the 1755 lines the commentator and the robots can say are read through the
skin's `words` (puck -> ball, ice -> grass, skate -> drive, stick -> foot, boards -> walls, check -> bump ...):
`tests/bot_words.gd` finds no hockey word left. Stills: `stills/step1_gym_strip.jpg`, `stills/step1_match_camera_words.jpg`.

Gates: packs-step verbs for robot_soccer 10/10 PASS (lint, smoke, bot_gym, bot_match_visual, bot_match_hand,
bot_first_match, bot_skin, bot_toys, bot_words, invariants); `tl check --tier fast` 5/5 PASS.
Known: the gym shows the match's kickoff card frozen (the base draws the HUD only in match mode; the gym is a test mode a
person never meets).

## Step 2: the ball (exit met 21:10)

`tests/bot_ball.gd`: staged scenes in the gym (one robot, the ball on the centre spot, the game's camera, the keys and
the cursor), each with its expected result in `data/ball_rows.json`. The gym now draws the ball (it was hidden).
Rocket League's shot speeds are [estimates] (normal ground shot about 1500-2500 uu/s, power shot 3500-4600 uu/s: neither
of the two sources gives them), taken as multiples of its drive top speed so they scale with ours.

| Scene | Expected | Measured (perfect scripted hand) |
|---|---|---|
| pick-up: drive at the loose ball | his within 15 frames of coming within 2 m, drawn on his foot (<= 0.4 m) | **10 frames**, foot 0.15 m from the ball; again later: 10 frames |
| carry: two turns with the ball, 480 frames | never lost; slower than the free drive, 0.75-0.95 (RL dribble, estimate 0.8) | **0 frames lost**, carry top 7.99 m/s = **0.91** of drive |
| tap kick at the side wall | a normal shot: 1.4-2.1 x drive | **15.3 m/s = 1.74 x** |
| the wall gives it back | 0.5-1.0 of its speed | 11.5 m/s in, 11.1 out (**0.97**, at an angle: the normal part is the walls' 0.6) |
| the roll | | stops 6 s after the kick (0.5 m/s at 361 frames) |
| full kick (held 30 frames) at the goal | a power shot: 2.6-3.6 x drive; lifted under the 1.5 m bar | **28.1 m/s = 3.20 x**, lifted to **1.25 m** |
| spin (E) with the ball | kept | **0 frames lost** |
| the carried ball seen by the camera | hidden by his own robot <= 15 % of carried frames | **0.4 %** (3 of 845); in a whole match `bot_match_visual`: **0.15 %** (1 of 687) |

**The robot hid the carried ball** (the Director's ask): measured first, 81 % of carried frames in the gym and 59 % in a
match had the ball's centre and top behind the robot's own body (a line from the camera to the ball through the body's
two boxes). The fix is the Rocket League one: a low body. The robot is now a low rover (its top 0.81 m, was 1.42 m:
chassis on the wheels, a kick plate ahead, the head a dome on its back half with the eyes looking over the plate), and
the camera 5 m high (was 4.6) at 7 m. 0.4 % / 0.15 % hidden after. Still: `stills/step2_low_rover_match.jpg`.

Changes to the cartridge (tools/robot.v3.json): shot.speed 16 at speed_scale 1 (was 13 x 2 = 26 m/s, 2.9 x drive: a power
shot for a tap), charge bonus 13 over 30 frames, lift tap 0.1 / half 0.6 / full 1.2 m (hockey's 0.47 m full lift kept the
ball on the grass), ball top speed 32 m/s, pass speed 12.5 m/s [RL estimate 1.4 x drive].

Not staged here: the pass needs a mate (the gym parks them); passes and loose play are read from whole matches
(`engine/tools/rink.sh check-cartridge`, thirdjam's playtester, 10 seeds a level): completed passes 1.4 / 1.6 / 2.1 a match
at rookie / pro / all-star; the ball loose 18 / 24 / 33 % of play; a carry lasts 1.0-1.2 s. The same check warns: matches are
very short (0.8 min to 3 goals at rookie: a goal every 16 s, against Rocket League's one in about 50 s [estimate]) and the
mean speed is low (4.6-5.6 m/s): both are step 4-5 work (the goal's size, the bots), not the ball's.

Gates: packs-step verbs 11/11 PASS (lint, smoke, bot_gym, bot_ball, bot_match_visual, bot_match_hand, bot_first_match,
bot_skin, bot_toys, bot_words, invariants); `tl check --tier fast` 5/5 PASS.

## Step 3: contact (exit met 21:35)

`tests/bot_contact.gd`: the contact gym (a key-less `contact` action: the gym's cut with the parked robots drawn and
standing where the faceoff left them), each hit staged through the keys, its timeline held by `data/contact_rows.json`.
Frames from the press, a perfect scripted hand. Rocket League: a bump below supersonic shoves and nobody is destroyed; a
demolition needs supersonic (0.96 of top speed) and takes the victim out 3.0 s. Hokej's own law does the work: the core's
check with `skater.check_speed_min` 7.6 m/s and `knockdown_frames` 180 (tools/robot.v4.json).

| Hit | wind-up (sim) | press to impact | reaction | the hitter |
|---|---|---|---|---|
| bump (RMB) at drive speed, 8.9 m/s | 6 frames | **7** | stumbles **16 frames**, not down (RL bump) | stays up |
| demo (RMB) with the boost on, 14.3 m/s | 6 | **7** | **down 189 frames (3.15 s; RL 3.0)**; drawn on its side 8 frames after the impact (smoothstep over 11), lies, drawn standing again at 189, the frame the sim lets him play | stays up |
| shove (LMB, no ball) | 8 | **9** | stumbles 15 frames, not down | stays up |
| tackle (Space) at a carrier, in a whole match (`bot_match_visual`, the scripted hand at rookie) | | | 21 presses: **6 clean takes, 14 misses** (the miss is the core's stumble), **5 balls his within 10 frames** of a clean take | |

Against hokej (the lab's commit probes, thirdjam's law on both): the robot's check, lift and poke tables match hockey's
regular cut row for row in shape (head-on: check fells 14 of 21 against hockey's 15; chase: stumbles 7 against 8).
Still: `stills/step3_demo_timeline.jpg` (the demo: the run-up, the hit, the robot on its back, standing again).

**The goal's side net** (the Director's ask): `bot_match_visual` now flags a robot drawn inside the goal's frame or through
its side net (L/2 - 4 to 1.5 m behind, the posts at +-w/2) on every frame of a whole match: 0 frames. The step-2 still
showed a robot standing beside the side net, not in it.

Fixed on the way: the kicking foot could reach 1 mm under the grass in a hard turn (the target is now lifted until the
solved foot is 6 cm up); the per-frame probe the tests read is exported only when a test asks (the frame budget for a pack
in a world of many: p50 0.946 ms against 1.0 under a 99 % loaded machine; 1.11 with the probe always on).

editor-finding: `validate.mjs` accepted `skater.check_speed_min` 11 (in its 1..12 range) but the core's loader refused it
("above the skater's top speed 7.66, so no check could ever land"): the editor's cartridge check must run the loader, not
only the schema.
Gates (step 3): packs-step verbs 12/12 PASS (lint, smoke, bot_gym, bot_ball, bot_contact, bot_match_visual, bot_match_hand,
bot_first_match, bot_skin, bot_toys, bot_words, invariants: frame p50 0.946 ms under the 1.0 budget, machine at 99 % CPU);
`tl check --tier fast` 5/5 PASS.

## Step 4: bots and the hand ladder

**The ladder** (`tl ladder` on `tools/ladder.sh`'s copy of the pack, whose manifest names the 15 cells; 4 seeds a cell; one
whole 3:00 match a seed; the hand is `TLHand` with its person's limits, the brain `tests/support/ladder_hand.gd`, which
uses every verb: drive, boost, kick, pass, bump, tackle, shove). Wins of 4, goals for : against a match:

| level \ hand | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 0/4 (0.25 : 2.50) | **3/4** (2.50 : 2.00) | 4/4 (4.50 : 0.50) | 4/4 (6.00 : 0.00) | 4/4 (7.50 : 0.25) |
| pro | 0/4 (0.00 : 3.75) | 0/4 (0.00 : 3.75) | 2/4 (3.25 : 2.00) | 4/4 (6.00 : 1.50) | 4/4 (9.75 : 1.25) |
| all-star | 0/4 (0.25 : 4.75) | 0/4 (0.00 : 5.50) | 0/4 (1.00 : 5.25) | 1/4 (2.00 : 3.50) | 2/4 (3.75 : 4.50) |

Every level spreads its hands (rookie between idle and newcomer, pro between newcomer, regular and sharp, all-star between
regular, sharp and perfect), and the goal difference climbs with the hand inside every row. Quote: "a newcomer's hand
wins 3 of 4 at rookie, a regular hand 2 of 4 at pro, a perfect hand 2 of 4 at all-star" (each figure through that hand).

**How rookie was made winnable by clumsiness, not absence**: the first table had the newcomer at 0 of 3 at rookie and
the idle hand winning 1 of 3 (his two mates out-played three rookies). The rules sidecar `data/robot.soccer.rules.json`
(the thirdlife core; no rule switches, only a level table) makes the rookie opponents react 12 frames later, aim 10
degrees looser, drive at 0.95 and shove (they did not before: every level now uses every verb), and the rookie mates
react 8 frames later and aim 6 degrees looser (Rocket League's own bots fill both sides at the chosen level). Rookie, 6
seeds: idle 0/6, newcomer 4/6, regular 5/6.
(`red_skill=0.7` was tried first and moved nothing: it is the opposing side's extra speed factor, not their skill.)

**The bots use every verb and answer it** (one 3:00 match a level, seed 2, the regular hand; the bots' side = the three
opposing robots, from the sim's own events):

| bots' side, a match | rookie | pro | all-star |
|---|---|---|---|
| kicks at goal (shot) | 36 | 17 | 34 |
| passes | 24 | 19 | 45 |
| tackles (poke) | 22 | 35 | 27 |
| bumps (check) | 7 | 14 | 5 |
| shoves (lift) | 17 | 12 | 12 |
| feints (deke) | 0 | 0 | 5 |
| boost, robot-frames | 2565 | 2938 | 9627 |
| the answer: frames until an opponent is within 3 m of him once he has the ball (mean) | 1.3 | 1.9 | 10 |

All-star boosts three times as much and passes twice as much; it lets him have the ball for a moment and closes the lane
instead of swarming (the pressure figure), which is what beats the regular hand there. Every level shoves since the
rookie tune (rookie did not shove before it); the feint is all-star's alone (the core's level profile).

The match rules changed for this step: 3:00 on the clock with the core's own golden goal for a tie at the horn (was first
to 3: an idle hand's match at rookie ran past 30,000 frames and never ended). Rocket League plays 5:00 with a golden goal;
3:00 is the shorter round of a minigame, its goal tempo is step 5's.
Gates (step 4): packs-step verbs 12/12 PASS (the house match now opens the thirdlife core through the rules sidecar;
bot_first_match: rookie, 6:0, the end card held); `tl check --tier fast` 5/5 PASS. The ladder: 15 cells found, 15
completed, 4 of 4 seeds each (`tools/ladder.sh 4 6`).

## Step 5: the match

**Rules and the win condition.** 3 v 3, 3:00 on the clock, the leader wins at the horn, a tie goes to a golden goal (the
core's own overtime, as Rocket League's). Reachable by a newcomer: the newcomer hand wins 3 of 4 at rookie (step 4) and
4 of 6 in the six-seed run.

**Goal tempo against Rocket League** (seconds of match per goal, both sides together, 4 seeds a cell; Rocket League
about 50 s a goal [estimate: about 6 goals in a 5:00 3 v 3 match, not from the sources]):

| level \ hand | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 83 s | **55 s** | 40 s | 34 s | 27 s |
| pro | 52 s | 52 s | **38 s** | 28 s | 20 s |
| all-star | 40 s | 37 s | 33 s | 39 s | 26 s |

A person's hands (newcomer, regular) score or concede every 38-55 s: Rocket League's tempo, a little quicker for the
regular hand. Only the perfect hand runs at twice it (20-27 s). The step-2 warning ("a goal every 16 s") was thirdjam's
playtester at first to 3, a stronger hand than any person's. Kept the goal at 9 m (T7, the share of the width) rather than
narrowing it to slow the skilled hands.

**The mechanic matrix by ablation** (pro bots, the regular hand, 4 seeds a cell, `tests/bot_ladder_pro{no,only}<verb>_regular.gd`;
the full hand wins 2 of 4 with a goal difference of +1.25 a match):

| verb | taken away: wins, goal difference | what its loss costs | only this verb (and driving): wins, goal difference |
|---|---|---|---|
| (all verbs) | 2/4, +1.25 | | |
| drive | 0/4, -3.50 | everything (an idle hand) | |
| boost | 2/4, -1.25 | 2.5 goals of difference | 0/4, -4.75 |
| kick | 1/4, -0.25 | 1.5 goals, a win | 1/4, -4.25 |
| pass | 1/4, -2.00 | 3.25 goals, a win | 0/4, -2.25 |
| bump | 0/4, -3.00 | 4.25 goals, both wins | 1/4, -1.25 |
| tackle | 2/4, 0.00 | 1.25 goals | 0/4, -4.25 |
| shove | 2/4, -0.50 | 1.75 goals | 0/4, -4.25 |

Every verb's loss costs goals (no dead verb: the smallest, tackle, still 1.25 a match); no verb wins alone (the best
single verb, bump or kick, wins 1 of 4 and loses on goals). The bump is the biggest verb (its loss costs both wins):
Rocket League's ground game is the same, bumps and demos clear the way. 4 seeds a cell: a win is +-25 %, the goal
difference is the steadier read.

**The playtester's run in a window (real keys).** A whole rookie match played in a window (the real renderer, the real HUD,
960x540 window, filmed at a fixed 60 fps) by the newcomer hand (`tests/bot_ladder_rookie_newcomer.gd`: TLHand presses the
declared keys through `ctx.input` as a person does, with a newcomer's reaction and aim), `tools/winbot.sh` through slot.sh.
The film is read as a person meets it: a frame every 5 s in sheets, then the goals and the end in full.

Fix 1 (seen in the first 30 s): **the header lied about the round.** The base's take is hockey's first-to-n idea (1 + the
leader's goals); on robot soccer's 3:00 clock the header read ROUND 2, ROUND 3 after each goal and the MATCH 1 card
("ROUND 2 - KICKOFF - ROOKIE") came back up mid-match. Now a match on the clock is one round (`scripts/hud/cards.gd`), and
a tie at the horn says GOLDEN GOAL in the header (`scripts/hud/hud.gd`). Held by `tests/bot_round.gd` (in the manifest:
the core plays a whole match bot against bot, every snapshot through the pack's own HUD): main's HUD fails it ("frame
7520: the MATCH card is up after 1 goals ('ROUND 2 - KICKOFF - PRO'); the header says 'ROUND 2'", 750 frames of the card
after a goal); ours passes seeds 1-4 (seed 1: 6 goals, ROUND 1 on all 12,157 frames, the card after a goal on 0; seed 3:
0:0 at the horn, GOLDEN GOAL on 3,111 frames).

The run: rookie, newcomer hand, seed 1: **won 4:3** (3:3 at the horn, the winner in the golden goal at 4:08 of play,
14,877 frames), 40 shots, 5 passes, 75 bumps, 74 tackles, 30 shoves, 1,578 frames on the ball; the hand's mean reaction
18.6 frames, aim lag 20 frames. 0 script errors, 0 engine errors. Frame time p50 60 ms in the window while filming 1080p
(the movie writer; the match itself runs at 60 Hz physics either way).

What the person meets, worst first (read from the film: a frame every 5 s, then 4 frames a second around the bad moments):
1. **The header lied about the round** (fixed, above): ROUND 2, 3, 4 and the MATCH card mid-match; the golden goal was
   "ROUND 4 0:00" and only the caption said "Sudden death".
2. **The camera in the corners and by the goal frame.** At 3:44 and 3:59 of the film (both in the golden goal) the human
   drives the ball into the rounded corner: the camera rises over him and the frame fills with grass, his robot cut by
   the bottom edge, the ball and every other robot off the screen for about a second; by the goal the view looks
   through the side net. This is thirdjam's follow camera (`scripts/cam.gd`, ported line by line; its boards view and
   corner lift) on a pitch whose robots are 0.81 m tall; not small: a camera change is a core-wide question (see below).
3. **The camera turns fast.** camera_yaw_p90 243 deg/s in the window run (the runner's "steady" bar is 15). Measured
   against hockey with the same scripted hand (`tests/bot_match_hand.gd`, headless): hokej 181 deg/s p90 (max 303),
   robot soccer 174 (max 297). Hockey parity: the same camera, the same whip; the newcomer hand's 243 is its own jitter
   on the keys. Not a robot-soccer fix; a note for the rink core's camera.
4. (small, fixed) **Hockey words left in what the robots say**: "Your backcheck arrives right after the buzzer" on the
   screen at 3:58. tests/bot_words.gd's list missed them. The skin's words now say track-back, press, horn, volley,
   halfway line, gripper(s), half-time(s), substitution, dribbling, wheels; bot_words holds the longer list.

How often the camera loses him, measured (`tests/bot_match_visual.gd` now counts, every frame in play, where the human's
robot and the ball fall in the 16:9 frame; the pack exports where the camera looks, presentation only, not hashed): with
the scripted hand's 11:0 match, him off the screen on 34 of 10,811 frames in play (0.3 %), at the frame's edge on 40
(0.4 %), the ball off the screen on 4. Rare, and short: the corner moments of the film are these. Left as a question for
the rink core's camera, not a lane fix.

**The ladder at 8 seeds a cell** (`tools/ladder.sh 8 2` through slot.sh, k=2: 28 cells found, 28 completed, 8 of 8 seeds
each; wins, the goal difference a match, seconds of match per goal; `ladder8.txt` beside this file):

| level \ hand | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 0/8, -2.50, 76 s | **5/8, +0.50, 64 s** | 6/8, +2.87, 39 s | 8/8, +7.00, 29 s | 8/8, +9.25, 22 s |
| pro | 0/8, -4.50, 42 s | 0/8, -3.50, 49 s | **3/8, -0.25, 35 s** | 6/8, +3.12, 28 s | 8/8, +6.50, 23 s |
| all-star | 0/8, -5.12, 37 s | 0/8, -5.62, 34 s | 0/8, -5.12, 32 s | 2/8, -1.38, 35 s | 6/8, +1.50, 26 s |

It spreads at every level (rookie 0 -> 5 -> 6 -> 8 -> 8, pro 0 -> 0 -> 3 -> 6 -> 8, all-star 0 -> 0 -> 0 -> 2 -> 6) and
the 4-seed table holds its shape (rookie newcomer 3/4 -> 5/8). A person's hands meet a goal every 35-64 s: Rocket
League's tempo (about 50 s [estimate]). Saturated ends: sharp and perfect both 8/8 at rookie; idle, newcomer and regular
all 0/8 at all-star (the all-star gate is for a sharp hand).

**The ablation at 8 seeds** (pro bots, the regular hand; the full hand 3/8, -0.25 a match):

| verb | taken away: wins, goal difference | its loss costs | only this verb (and driving): wins, goal difference |
|---|---|---|---|
| drive | 0/8, -4.50 | 4.25 goals | |
| boost | 4/8, -1.12 | 0.87 goals | 0/8, -4.75 |
| kick | 4/8, +0.25 | **nothing (-0.50: better without)** | 1/8, -4.12 |
| pass | 2/8, -1.38 | 1.13 goals, a win | 0/8, -3.50 |
| bump | 2/8, -1.62 | 1.37 goals, a win | 1/8, -2.00 |
| tackle | 3/8, -0.25 | **nothing (0.00)** | 0/8, -4.50 |
| shove | 2/8, -1.50 | 1.25 goals, a win | 0/8, -3.62 |

No verb wins alone (the best, bump or kick, 1 of 8). But the 4-seed reading "every verb's loss costs goals" does not
hold at 8 seeds: **the kick and the tackle are dead verbs for the regular hand** (taking the kick away even gains half a
goal: the hand that cannot kick carries the ball over the line instead and scores as many, 2.25 a match from 0 shots).
In Rocket League the shot is the verb that scores; here driving the ball into the goal pays as well. Not small (the
keeper's and the defenders' answer to a carrier, the kick's reward against a dribble); named as the next design work.
The bump, pass and shove each cost a win and over a goal; boost about a goal.

**The 60 s clip** (`clips/step5_full_round_60s.mp4`, 960x540, crf 30, 8.5 MB): the whole round of the playtester's
seed (rookie, newcomer hand) with the header fix, filmed in a window at 60 fps through slot.sh (k=1) and played at 4.2x
so the 4:13 of film (3:00 clock, the golden goal, the end card) fits 60 s: ROUND 1 through the match, GOLDEN GOAL at 0:00
with 3:3, the winner, YOU WIN 4:3.

Gates (step 5): packs-step verbs 13/13 PASS (lint, smoke, bot_gym, bot_ball, bot_contact, bot_match_visual 0 defects in
13,212 frames, bot_match_hand, bot_first_match, bot_skin, bot_toys, bot_words 1,755 lines 0 hockey words, bot_round,
invariants; `tools/packgate.sh` through slot.sh k=1); `tl check --tier fast` 5/5 PASS (devx.test 230/230); the ladder
28/28 cells x 8 seeds completed.

editor-finding: a game on a clock has no "take": the base's ROUND n (1 + the leader's goals) and its MATCH card belong to first-to-n rules only; a timed cut should say ROUND 1 and GOLDEN GOAL (tests/bot_round.gd is the check to copy).
editor-finding: a skin's words must cover the jargon in the bark bank, not only the nouns (backcheck, forecheck, buzzer, one-timer, blue line, glove, intermission, line change, stickhandling): scan every line the game can say against a genre word list.
editor-finding: the ablation needs 8 seeds a cell before a verb is called alive; at 4 seeds the kick and the tackle read as costing goals, at 8 they cost none.
