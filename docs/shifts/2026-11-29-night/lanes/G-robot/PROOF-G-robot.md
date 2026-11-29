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
