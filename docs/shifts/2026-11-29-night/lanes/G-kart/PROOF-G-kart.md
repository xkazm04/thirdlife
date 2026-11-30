# PROOF G-kart: Bumper-kart football to hockey parity (night of 29-30 Nov 2026)

House game: `engine/packs/bumper_kart_football/` (from `.tl/proof-games/n_kart_shelled` v0.1.12; the original is untouched).
Reference: Rocket League (Psyonix, 2015), Soccar 3 v 3.

## Step 0: teardown

### 0a. Sources for the reference's numbers
- [RLBot wiki, Useful Game Values](https://github.com/RLBot/RLBot/wiki/Useful-Game-Values): arena, goal, ball radius, mass,
  restitution, car speeds, boost, braking, coasting, turning curvature, pads.
- [RLBot wiki, Jumping Physics](https://github.com/RLBot/RLBot/wiki/Jumping-Physics): jump impulse 292 uu/s, hold 0.2 s
  (about 1460 uu/s^2), double jump 292 uu/s inside 1.25 s, gravity 650 uu/s^2.
- [RLGym game values](https://rlgym.org/Cheatsheets/game_values): supersonic 2200, demolition respawn 3 s, flip torque 0.65 s,
  double-jump delay 1.25 s, pad recharge 4 s / 10 s.
- [Ground kinematics (C. Devlin)](https://callumdevlin.github.io/ProjectPages/rlbot/ground-kinematics/): the throttle curve
  (1600 uu/s^2 at rest to 160 at 1400, 0 at 1410), straight runs from rest (1000 uu in 1.38 s throttle, 1.03 s with boost).
- [estimate] marks a figure from memory of the RLUtilities code (the dodge impulse 500 uu/s, the Psyonix ball-hit scale
  0.65 / 0.55 / 0.30 at 0 / 2300 / 4600 uu/s, the Octane hitbox 118 x 84 x 36 uu, the ball's air drag 0.0305/s) or from
  watching play (goals a match).

Units below: **CL = one car length** (Rocket League's Octane hitbox 118 uu = 1.18 m [estimate]; ours: the sim body
1.8 m across, the drawn tub 1.9 m long).

### 0b. The current game played as a person (Create pack v0.1.12, copied to `.tl/kart_orig`)
- **Window:** `.tl/tools/win.sh` (the machine's window lock, Godot's movie writer), 3600 frames, a newcomer's open-loop
  key stream on only the keys the screen named (W, SHIFT, SPACE, then E; taps 6-9 frames, steering bursts):
  `.tl/tools/keys_newcomer.py`. Stills: `stills/s0_orig_t2s.jpg` .. `s0_orig_t55s.jpg`.
- **Probe:** a fixed key script, one trace row a frame (`.tl/kart_probe/tests/bot_probe.gd`, `.tl/tools/an_probe.py`).
- **Hands:** the pack's own `bot_hand_newcomer` (lost 2-3, 79 touches) and `bot_hand_perfect` (won 3-0) through TLHand.

What stops a person from playing or winning (source in brackets):
1. **The camera never turns, the steering is the kart's own** [window, code `chase.gd`]: drive back toward your own goal
   and A/D are mirrored on the screen; the near goal's red net covers the play in front of it (`s0_orig_t40s.jpg`).
2. **A touch does not shoot** [probe]: at 10.7 m/s into the still ball, the ball leaves at 4.6 m/s (0.43x the kart).
   Goals come from a hidden rule (the SPACE lunge adds 14-23 m/s). In Rocket League a full-throttle touch sends the
   ball off faster than the car (about 1.46x, from its two impulses) [estimate from the formula, 0a].
3. **A key pressed in the air is lost** [probe]: SPACE (bump) pressed while the kart is still in a jump changes nothing,
   no pose, no sound: a dead key.
4. **The kart is a top, not a car** [probe]: it turns 3.2 rad/s at every speed and on the spot (2.1 kart lengths of
   radius at cruise; RL 5.5 car lengths); coasting stops it in 1.4 s (RL 2.7 s).
5. **The screen names a verb without its key** [window]: "Drive through a rainbow box" stays 30+ s; the shell's key F
   is never shown. The README names keys the screen does not (E or right mouse whirl, Q jump).
6. **Too much at once on an unproven drive** [code, window]: bump, ram, whirl, jump-stomp, flip-throw, red shell, prize
   boxes, tells that beep about once a second (69 tells a match in the newcomer run), a lesson mode with its own rules.
7. **The arena is small for its karts** [code]: 44 x 72 m with 1.8 m karts is 24 x 40 kart widths (RL 69 x 87 car
   lengths); a first-to-3 match is over in about 80 s (6 goals in 78 s of live play, newcomer run).
8. **The goal is narrow for its ball** [code]: 14 m for a 3.6 m ball, 3.9 ball widths (RL 9.6).

### 0c. The reference: Rocket League, Soccar 3 v 3
**Tempo map** (player units: CL car lengths, s; ours after the rebuild, by `tests/bot_gym.gd` and the match tests):

| # | Row | Rocket League | Create pack (measured) | Rebuild |
|---|---|---|---|---|
| 1 | Arena length / car | 87 CL (10240 uu / 118) | 40 kart widths | 87 CL (same uu) |
| 2 | Throttle top speed / boost top | 11.9 / 19.5 CL/s; ratio 1.63 | 6.7 / 10 widths/s; 1.5 | 1410 / 2300 uu/s, gym row |
| 3 | 1000 / 2000 / 4000 uu from rest, throttle | 1.38 / 2.15 / 3.57 s | (0.77 s to 90 % of cruise) | 1.383 / 2.150 / 3.567 s |
| 4 | the same with boost | 1.03 / 1.56 / 2.43 s | - | 1.033 / 1.65 / (tank) gym row |
| 5 | Turn radius at throttle top | 645 uu = 5.5 CL | 2.1 widths (turns on the spot) | 645 uu |
| 6 | 180 degrees at throttle top | 1.44 s (curvature 0.00155) | 0.98 s | 1.436 s |
| 7 | Brake from throttle top | 0.40 s | 0.5 s | 0.417 s |
| 8 | Coast deceleration | 525 uu/s^2 (2.7 s to rest) | 1.4 s to rest | 525 uu/s^2 |
| 9 | Full jump height / ball diameter | 233 / 185.5 = 1.26 | 2.94 / 3.6 = 0.82 | gym row 235.6 uu |
| 10 | Goal width / ball diameter | 1785.5 / 185.5 = 9.6 | 3.9 | 9.6 |
| 11 | Ball off a full-throttle touch / car speed | about 1.46 [estimate] | 0.43 | step 2 |
| 12 | Boost: a full tank / kickoff boost | 3.0 s / 33.3 | 3.0 s / 33 | the same |
| 13 | Goals in a 5-minute 3 v 3 | about 5-7 [estimate, watching ranked play] | about 23 (6 in 78 s) | step 5 |

**Verbs** (cost, reward, window, answer):

| Verb | Cost | Reward | Window | Answer |
|---|---|---|---|---|
| Drive + steer | none; a car needs speed to turn | position, the touch | always on the ground | positioning, shadowing |
| Boost (SHIFT) | 33.3 a second of a 100 tank; refilled at pads | +991.7 uu/s^2, top 2300, supersonic | while it lasts | a bump, a cut-off, a pad stolen |
| Jump (SPACE) | you leave the ground for about 1.4 s; no steering grip | reach a ball up to 2.6 m over the deck (ours drawn) | hold 0.2 s for the full height | wait it out under the ball |
| Double jump / flip (SPACE again, with a direction: a dodge) | the second jump; 0.65 s without air control | +500 uu/s and the hardest hit on the ball | within 1.25 s of the first jump | a shadowing defender; a missed flip leaves you out of play |
| Bump (contact at speed) | your speed (75 % kept) | a rival thrown off the ball line, 0.5 s without control | contact closing over 400 uu/s | dodge, keep your speed up |
| Demolition | supersonic, the boost to get there | a rival out for 3 s | supersonic nose-first contact | stay out of a supersonic line, keep moving |
| Pads | the route to them | 12 (small, 4 s) or 100 (big, 10 s) boost | on the ground over the pad | take it first |
| Ball cam (C) | none | the ball in view | always | - |
Dropped tonight (subtract before adding): powerslide, wall driving, air roll; the Create pack's whirl, lunge-bump,
ram tells, stomps, the red shell and prize boxes, the lesson mode.

### 0d. Decision: rebuild the car and ball law, keep the art (direction 8)
- Keep the Create pack's structure and the numbers fail rows 2, 5, 6, 8, 9, 10, 11 by 40-160 %, and four of the eight
  defects are its law itself (2, 3, 4, 6). Tuning it toward RL would be our system bent toward another (DIRECTIONS 1).
- So the car, the ball, the arena and the contacts are Rocket League's own numbers in its own units (`data/tuning.json`,
  uu), drawn at 1.6 cm per uu so the Octane's 118 uu hitbox is the pack's 1.9 m tub: every ratio is RL's by
  construction. Kept: the kart, driver, ball and pier art (`gen/`), the boost pads' look, the HUD style.
- **Measured at once** (first gym, 21:00): rows 3, 5, 6, 7, 8, 9 within 1 % of RL.

## Step 1: the gym (exit met, 20:45)
`tests/bot_gym.gd` (the `t_gym` hook: the player's kart alone, the ball out, the play camera; each drill re-staged;
perfect presses, the machine is measured): **PASS**, 8 keys, 17 rows, the eye over 2142 kart-frames.

| Key | First drawn answer |
|---|---|
| W (at rest) | 2 frames (the squat and the move) |
| SHIFT+W / SHIFT alone | 2 / 2 frames (squat, flame, move) |
| S (braking at speed) | 1 frame |
| D (moving) / A (at rest: the hands turn the wheel; a car does not turn standing, as RL's) | 1 / 2 frames |
| SPACE (jump) | 2 frames |
| SPACE again + W (the flip) | 1 frame |

| Row | Ours | RL | |
|---|---|---|---|
| throttle 1000 / 2000 / 4000 uu from rest | 1.383 / 2.150 / 3.567 s | 1.38 / 2.15 / 3.57 s | ok |
| throttle top / reverse top | 1410 / 1410 uu/s | 1410 / 1410 | ok |
| boost 1000 / 2000 / 4000 uu from rest | 1.033 / 1.55 / 2.433 s | 1.03 / 1.56 / 2.43 s | ok |
| coast | 525 uu/s^2 | 525 | ok |
| brake from 1410 uu/s | 0.417 s | 0.403 s | ok |
| turn radius / 180 degrees at 1410 uu/s | 644.6 uu / 1.436 s | 644.9 / 1.437 (wiki curvature) | ok |
| full jump height / time to the top | 235.6 uu / 0.90 s | 233 / 0.90 (from the wiki's impulse, hold, gravity) | ok |
| tapped jump | 90.9 uu | 83 (3 ticks of hold) | ok (10 %) |
| double jump | 431 uu | higher than the full jump | ok |
| forward flip speed gained | 501 uu/s | 500 [estimate] | ok |

The eye (`tests/support/eye.gd`, every frame): no drawn corner under the deck (worst 0 m), no part moved in the kart
(worst 0 m), the largest turn of the drawn body in a frame 0.24 rad (a flip; the bar is 0.35), no kart through a kart.
Window: `clips/s1_drive_window.mp4` (25 s, a real match, a scripted key stream through the real keys: W, SHIFT, D,
SPACE, the flip, A, C ball cam off and on, S), stills `stills/s1_sheet.jpg`. Seen there and fixed after: the keys line
covered the kart (now one line, gone after 20 s, H brings it back); the ball cam put the lens behind the boards when
the kart was against them (now kept inside the boards and lifted).

## Step 2: the ball (exit met, 20:52)
`tests/bot_object.gd` (staged scenes, `data/scenes.json`, the `t_scene_<name>` hooks): **PASS**, 15 rows, the eye clean.

| Scene | Ours | Expected (RL law) |
|---|---|---|
| full throttle into a still ball (kart 1343 uu/s) | ball 1.37x the kart | 1.3-1.65x (inelastic 6:1 + Psyonix 0.55-0.65) |
| boost into it (kart 2296 uu/s) | 1.32x | 1.3-1.65x |
| the climb off the nose | 0.32 of its speed | under 0.45 |
| forward flip into it (kart 1649 uu/s) | 2798 uu/s (1.70x) | 2600-3600 uu/s [estimate] |
| a dropping ball met by a held jump | climbs 359-425 uu/s | 300-2000 |
| a 15 m/s ball into a still kart | 0.52 of its speed off, backwards; the kart pushed 1.3 m/s | 0.4-1.0; 1-3.5 m/s |
| the boards at 45 degrees | across 0.60 kept, along 1.00 | 0.6 (RL restitution), no friction |
| dropped from 10 m | first bounce 0.335 of the fall | 0.36 |
| a straight drive from 15 m | a goal | a goal |
| a ball over the bar's height | kept in by the wall above | kept in |
| the ball on the roof at full throttle | rides 32 frames (measured; RL: a skill to hold) | - |
A first run found the flip shot at 1.42x only (2338 uu/s): RL's flip hits hard because the rotating nose sweeps into
the ball. Added: during frames 4-30 of a flip the contact point moves 350 uu/s faster along the flip [estimate: the
flip's 2 pi in 0.65 s at the hitbox's 59 uu nose, averaged over the sweep]. Behaviour change named: flip shots harder.

## Step 3: contact (exit met, 20:56)
`tests/bot_contact.gd` (staged kart-against-kart scenes): **PASS**, 15 rows, the eye clean.

| Hit | Timeline (frames from the contact) |
|---|---|
| bump (p1 at 1339 uu/s closing into a still side) | 0 contact: sparks, clang, both squash, the victim thrown 1.02x the closing speed; 1 lifted off the deck; 0-30 the victim's keys dead (stun); 46 down; the attacker keeps 0.75 of its speed and its keys at once |
| bumped (a rival into p1 at 1408 uu/s) | the same on p1: W and D held all through answer again at frame 47 (down at 46, the stun over at 30) |
| demolition (p1 supersonic, 2300 uu/s, boost held) | 0 the victim gone (debris, smoke, break sound; drawn nowhere); 180 back at its own end with 33.3 boost (RL: 3 s); the attacker keeps its speed (1.00) |
| soft push (closing about 220 uu/s) / a team mate at speed | no bump, no demolition; the bodies never pass through |
Named against RL: RL leaves a bumped car its air control; ours takes the keys for 30 frames, so a bump reads as a hit
(a kart game's knock), and the victim lands before it drives again.

## Step 4: bots
### 4a. The brain (`scripts/bot/brain.gd`, levels in `data/bots.json`)
Rocket League's three roles by rank on the team (nearest the ball on the right side goes, the next supports from
behind the ball, the last shadows the goal), its kickoff (boost straight in, a flip at about 11 m), flips into a low
ball close ahead, held jumps under a high one, pads when low, a demolition run when a rival is lined up ahead (pro,
allstar), come round the ball rather than through it, back off the boards when stuck. It sees the game through a
reaction delay (the history of positions) and drives with an aim error and a wobbling hand. A level is the same brain
with clumsier numbers: rookie reacts in 20 frames, aims 0.22 rad off, wobbles 0.35, chases with all three (no
rotation), flips rarely, never hunts; allstar 6 frames, 0.035 rad, rotates with a goal-keeper, flips 4 of 5 chances.
Since 21:40: the level is the rivals' only (the player's two mates always play at pro, as the Create pack's own
mate_tier rule had it); the second man presses a ball that comes within his reach (10 / 18 / 24 m by level); a bot
decides a flip once an approach (before, the chance was drawn every frame, so rookies flipped as often as allstars).

### 4b. Event rates, bots alone (`tests/bot_bots.gd`, 2 min of live play a level, p1 idle)
First pass (20:57, the five bots measured, mates at the level too):
| Level | touches /bot/min | jumps | flips | boost share | bumps /min | demos /min | pads /bot/min | kickoff 1st touch | 3 chasing | still | answer (median) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| rookie | 5.7 | 3.4 | 1.5 | 0.060 | 18.5 | 0.0 | 8.2 | 154 f | 0.502 | 0.027 | 132 f |
| pro | 3.0 | 2.2 | 1.4 | 0.045 | 3.0 | 2.5 | 5.9 | 153 f | 0.011 | 0.018 | 152 f |
| allstar | 2.7 | 2.8 | 2.3 | 0.042 | 3.5 | 0.0 | 6.8 | 153 f | 0.016 | 0.015 | 269 f |

### 4c. The hand ladder, first pass (21:03, `tl ladder --seeds 6`): the pilot was the problem, not the hand
Cells rookie / pro / allstar x idle / newcomer / regular / sharp / perfect, one whole 3 v 3 match a seed. The first
pass did not spread under perfect (pro: idle 33 %, newcomer 17 %, regular 33 %, sharp 67 %, perfect 100 %): the
pilot (the plan the hand presses, `tests/support/pilot.gd`) asked for a 0.3 throttle while turning, under TLHand's
ON threshold (0.35), so every human hand coasted 40 % of the match (measured: slow share 0.40 regular, 0.11 perfect).
Fixed in the pilot (W held while turning as a person does; the ball's flight read forward to meet it; the ball left to
a nearer mate). Touches then spread (pro, seed 2): newcomer 8, regular 14, sharp 26, perfect 65.

## Step 5: the match
### 5a. Rules, win condition, HUD, the first 30 seconds (`tests/bot_first_match.gd`)
Rules as RL's Soccar: 3 v 3, 5:00 on the clock (it stops for the countdown and the goal hold), the most goals wins, a
draw at 0:00 plays a golden goal (OVERTIME +m:ss). Kickoff from RL's spots (random layout by the seed), 3-2-1, GO.
A newcomer's first match at rookie: **PASS**, the HUD read against the game on 19260 frames, 0 lies (scores, clock,
boost, countdown, GOAL banner, end card with "R  play again"); the keys line up for the first 20 s (1379 frames);
the kart moves 33 frames after GO (the newcomer's reaction), the first touch 701 frames (11.7 s) after GO.

## Editor findings
- editor-finding: take a reference game's numbers in its own units with one drawing scale; every ratio of the tempo map
  then holds by construction (the Create pack chose a number per verb and lost the ratios: rows 2-11 off by 40-160 %).
- editor-finding: a touch must send the ball off faster than the car came (RL about 1.4x); the Create pack's 0.43x made
  goals come from a hidden lunge rule.
- editor-finding: when the steering is the body's own (a car), the camera must turn with it or with the ball; a camera
  that never turns mirrors A/D on the way home.
- editor-finding: the screen names every key it asks for, and nothing else; a hint that names a verb without its key
  (the "rainbow box", F never shown) is a dead verb for a newcomer.
- editor-finding: keyless test hooks (`ctx.input.declare(&"t_gym", [])`) let one pack stage its gym, scenes, ladder and
  ablation runs through the same input path; no test mode in data.
- editor-finding: a bot pilot that asks TLHand for an analog value under ON (0.35) presses nothing: a hand coasted 40 %
  of every match and the ladder measured the pilot, not the hand.

### 5b. The first playtester round, and the camera it showed wrong
`tests/bot_round_film.gd` (a one-minute round, the `t_minute` hook: 3 v 3, p1 through a regular hand at pro) played in
the window and filmed (69 s, the countdown to the final whistle; lost 0-1, p1 3 touches; the clip was cut, its frames are `stills/s5_round1_sheet_a.jpg`).
What a player would say, worst first:
1. "I can't see the ball, it's a speck." Measured: Godot's lens angle is vertical; the tuning's 90 (RL's field of view,
   horizontal) was used as vertical, about 122 degrees across: everything a third of its size. Fixed: 90 across.
2. "My kart drops out of the picture / the camera cuts through it when the ball passes me." Measured by
   `tests/bot_camera.gd` (every live frame: the ball and the kart in the 16:9 picture): the ball-cam swing cut across
   the kart and the boards pushed the lens in. Fixed: the lens circles the kart at its distance, and never tilts so far
   up that the kart leaves the bottom edge; the camera sits higher and further back (520 uu back, 260 up: the driver is
   2.4x taller than an Octane, so RL's 270/100 would look at the back of his helmet).
3. "SHIFT does nothing" (BOOST 0 for most of the round). Fixed: SHIFT on an empty tank beeps and says
   "NO BOOST: drive over the glowing pads" for 2 s.
After: `bot_camera` seeds 3 and 4: the ball in the picture 95.9 % / 95.0 % of live frames (longest gap 92 / 72 frames:
a ball high over the kart leaves the top, the kart is kept in first), the kart 100 % / 99.9 %.

Now (21:41, the three rivals measured at their level, the mates at pro):

| Level | touches /bot/min | jumps | flips | flips a touch | boost share | bumps /min | demos /min | pads /bot/min | kickoff 1st touch | 3 chasing | still | answer (median) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| rookie | 7.5 | 1.5 | 0.3 | 0.04 | 0.055 | 2.5 | 0.0 | 5.2 | 155 f | 0.321 | 0.061 | 292 f |
| pro | 2.0 | 3.0 | 1.7 | 0.83 | 0.058 | 2.0 | 0.0 | 6.5 | 153 f | 0.004 | 0.013 | 422 f |
| allstar | 2.3 | 1.8 | 1.7 | 0.72 | 0.037 | 1.0 | 0.0 | 5.5 | 153 f | 0.007 | 0.025 | 216 f |

Read honestly: the bots use every verb at every level and never park, and the levels part where RL's do (rookies
chase in threes and flip on 4 % of their touches against the allstars' 72 %, the allstars answer a rival touch
sooner than the pros); but they touch the ball 2-8 times a minute each, fewer than RL players do [estimate], they boost 3-6 % of
the time (RL players far more [estimate]) and demolitions are rare. They are bots a newcomer can beat, not RL's.

### 5c. Two more things a player would have met, found by the tests (21:45-22:08)
- **The ball lost behind the boards' lens.** `bot_camera` at seed 1 showed a ball gap of 163 frames: a kart near the
  boards pushed the lens in and up, and to keep the kart in the picture it looked down past the ball. Now the lens may
  stand behind the low boards, high enough to see over them (a TV camera on the rail), comes down as it is held in at
  the deck's edge, and a high ball pulls it back up to twice its distance. `bot_camera`, seeds 1 / 3 / 4 / 5: the ball in
  the picture 99.7 / 99.6 / 100.0 / 100.0 % (longest gap 10 / 31 / 1 / 0 frames), the kart 100 % on all four. Still
  seen in a still (`.tl/cap/cam3.jpg`): from behind the boards the rail can hide the kart's lower half for a moment.
- **Two karts orbiting a still ball for ten minutes.** The 1 v 1 ablation cell "drive only" ended 0-0 after a 10-minute
  overtime with 1 touch. Traced (`.tl/kart_diag`, the ball every 300 frames): the ball still at (-23.3, -12.3) from
  frame 900 on, p1 and the pro rival both circling it at about 10 m. RL's turning circle at full throttle is 645 uu
  (10.3 m drawn); a target inside it is never reached at that speed. A person lets go of W. Now the bots and the pilot
  come off the throttle when the target is inside the circle the kart can turn at its speed (and brake when deep
  inside). After: bot touches a minute rookie 5.5 -> 16.7, pro 2.0 -> 9.8; a regular hand's touches a match at pro 20 ->
  44, a perfect hand's 41 -> 203 (it now dribbles). Every bot and ladder figure before 22:05 is from the orbiting brain.

### 4b (again). Event rates after the orbit fix (22:10, `bot_bots` in the gate run; the three rivals at their level)

| Level | touches /bot/min | jumps | flips | flips a touch | boost share | bumps /min | demos /min | pads /bot/min | kickoff 1st touch | 3 chasing | still | answer (median) | goals /min (both sides, p1 idle) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| rookie | 16.7 | 1.7 | 0.5 | 0.03 | 0.053 | 6.0 | 0.0 | 5.2 | 154 f | 0.596 | 0.043 | 96 f | 0.5 |
| pro | 9.8 | 1.8 | 1.3 | 0.14 | 0.052 | 0.5 | 0.5 | 4.2 | 130 f | 0.062 | 0.013 | 169 f | 0.0 |
| allstar | 4.2 | 2.5 | 2.0 | 0.48 | 0.056 | 3.5 | 0.0 | 7.8 | 153 f | 0.013 | 0.015 | 123 f | 2.5 |

The levels part by clumsiness, every one present: rookies swarm the ball in threes (60 % of the time) and flip on 3 %
of their touches; allstars rotate (1 % in threes) and flip on 48 %. Still low against RL [estimate]: boost share 5 %,
demolitions rare (0-0.5 a minute).

### 4d. The hand ladder at 8 seeds (23:55-00:50, after the 23:10 stop; every run its own `slot.sh 1 kart` claim)
Tool: `tools/run.sh .tl/kart/lad8 8 2` (runs.py: one whole match a cell and seed through `tl.sh bot`, each run's own
result kept), `tools/table.py .tl/kart/lad8`. Earlier figures (before 23:10) were killed runs and are not used.

**Mates at the chosen level.** The first rookie row (mates fixed at pro, the Create pack's mate_tier rule) had an idle
hand winning 2 of 8 (two pro mates beat three rookies: easy by absence, not by clumsiness). Now `data/bots.json`
`"mates": "level"` fills both sides at the chosen level, as Rocket League's offline matches do. Rookie row again:

| level \ hand (wins of 8, goals for : against) | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 0 (2.00 : 4.25) | 5 (1.62 : 1.38) | 7 (3.12 : 0.88) | 6 (2.50 : 0.88) | 8 (4.12 : 1.00) |
| pro | 1 (1.50 : 3.38) | 4 (2.00 : 1.75) | 5 (2.62 : 2.00) | 4 of 7 (2.86 : 2.57) | 7 (3.12 : 1.50) |
| allstar | 2 (2.00 : 3.50) | 2 (1.62 : 3.12) | 3 (2.38 : 3.00) | 3 (2.38 : 2.25) | 6 (3.75 : 3.00) |

p1 touches a match (the hand's own): rookie 1.1 / 18.8 / 38.4 / 26.0 / 102; pro 1.1 / 14.9 / 40.6 / 40.3 / 207;
allstar 1.2 / 17.4 / 29.1 / 47.6 / 192. One pro sharp run of 8 did not complete in the pool's window (7 of 8 shown).

Read honestly:
- A newcomer's hand wins at rookie (5 of 8) and the idle hand never does (0 of 8); perfect >= sharp at every level.
- Every row climbs from idle to perfect in goal difference except the allstar row's bottom: there the newcomer (-1.5) is
  no better than idle (-1.5), and idle wins 2 of 8 (two allstar mates against three). At 8 seeds 2 of 8 is not told
  apart from 1 of 8 (95 % interval 0-55 %).
- sharp under regular at rookie (6 vs 7) and pro (4/7 vs 5/8) is inside the noise, and it is partly the plan, not the
  hand: the pilot's sharp and perfect hands leave the ball to a nearer mate, regular and newcomer chase it; with rookie
  mates that deference costs (sharp's touches 26 against regular's 38 at rookie). Next: one plan for every hand.
- **The first 30 seconds (step 5's):** at rookie the newcomer's first touch comes 33 s after GO (median of 8; 12-43 s);
  at pro and allstar 2.3 s (the kickoff). At rookie both rookie mates go for the kickoff with him (no rotation) and boost
  past him; the rookie rival taker arrives first too.

### 5d. The mechanic matrix by ablation (1 v 1 against a pro rival, the regular hand, 8 seeds; the hand's verbs taken away)

| cell | wins of 8 | goals for : against | p1 touches |
|---|---|---|---|
| full (boost, jump, flip) | 7 | 4.12 : 1.75 | 51.1 |
| no boost | 1 | 2.38 : 8.12 | 36.2 |
| no flip | 5 | 3.00 : 1.88 | 53.9 |
| no jump | 7 | 4.00 : 1.12 | 54.5 |
| drive only | 1 | 2.25 : 10.12 | 40.9 |
| only boost | 8 | 7.00 : 1.88 | 64.2 |
| only flip | 1 | 2.75 : 11.25 | 43.5 |
| only jump | 1 | 2.12 : 8.88 | 42.8 |

Boost carries the game (taken away: 7 -> 1 wins; given alone: 1 -> 8), the flip is worth about two wins of eight and a
goal a match, the plain jump nothing measurable to this plan (it jumps only at a ball 2.8-5 m up, rare in 1 v 1). As in
RL, boost management is the first skill [estimate: RL's coaching consensus]; unlike RL, the jump has no use here yet
(no aerials in the pilot's plan, no wall play).

### 4e. Step 4 gates (00:56, on the tree's pack, through `slot.sh 2 kart`)
`TL_GATE_PACKS_DIR=.tl/kart/gateroot tl check --tier full --only packs` (a copy of the tree's pack alone):
`PASS packs [1/1] found 1, completed 1; verb runs 11 of 11` (lint, smoke, the 8 manifest bots, invariants). The count
fell from 34 to 11 by design: the 23 ladder and ablation cells left the manifest (the gate would play 23 more whole
matches); they run through `tools/run.sh`. `tl check --tier fast`: arch 12/12, assets 4/4, cards 3/3, devx 230/230,
foreman typecheck PASS.

## Step 5 (after step 4 landed, c166bf7f)
### 5e. The first 30 seconds: the newcomer's first touch at rookie (01:10)
Three changes:
- **The bots' kickoff on every kickoff.** The brain left its kickoff when `live_f > 240`, but `live_f` counts the whole
  match, so only the match's first kickoff was played as one; every later kickoff the bots took the attack path (a
  shot lined up from the spot). Now `main.gd` keeps `kick_f` (live frames since this kickoff's GO).
- **The rookie taker is late and does not boost** (`data/bots.json` rookie `kick_late_f` 24, `kick_boost` false; pro and
  allstar boost in). Clumsiness, not absence: the rookie still drives in.
- **One plan for every hand** in the pilot (before, sharp and perfect left the ball to a nearer mate).
After, `rookie_newcomer` over 4 seeds: first touch 157 / 193 / 157 / 195 frames after GO, **median 2.9 s** (was 33 s;
target <= 10 s: met). Wins 2 of 4, goals 3.00 : 1.50.

### 5f. The matrix again: why boost "won alone", and what the old pro rival really was
After those changes the drive-only hand beat the pro rival 6 of 6 (was 1 of 8). A probe (`.tl/kart/probe_kick.gd`,
every kickoff of a 1 v 1, seed 1, the step-4 code) showed why: the old pro touched first at 153 frames on **every**
kickoff and scored within about 4.5 s of GO (7 goals from 9 kickoffs): its "kickoff" after the first was a lined-up
shot from the spot against a hand that had no boost to arrive in time. The step-4 matrix measured the kickoff race, not
the verbs. With every kickoff a real 50/50 (RL's), the pro rival in open play was weaker than a regular hand.
The bots also never boosted past the throttle's top speed (22 m/s, the `sp < 22.0` cap), so supersonic and demolitions
were the player's alone: now `boost_top` per level (rookie 22, pro 35, allstar 36 m/s) and the reach estimate uses the
car's own speed when it is faster than the throttle's.

**The matrix against an allstar rival** (01:50; 1 v 1, the regular hand, 6 seeds; the pro rival no longer told the verbs
apart: drive only beat it 2 of 2 on the new kickoff and boost):

| cell | wins of 6 | goals for : against | p1 touches |
|---|---|---|---|
| full (boost, jump, flip) | 4 | 3.50 : 3.00 | 43.8 |
| drive only | 2 | 1.83 : 2.83 | 53.3 |
| only boost | 4 | 4.00 : 3.50 | 61.0 |
| no flip | 4 | 2.83 : 2.33 | 44.2 |

The plain drive contests the ball (2 of 6, more touches than the full hand) and boost no longer wins alone (only boost
= full, 4 of 6). **Open: the flip shows no effect** (no flip = full, 4 of 6; at 6 seeds a difference under about 3 wins
is not seen). The other four cells (no boost, no jump, only flip, only jump) were not re-run at the allstar rival.
The boost itself is RL's ration already (100 a tank burns in 3 s; small pads 12 every 4 s, big 100 every 10 s).

**Tried and thrown (02:13-02:29):** rotation for every hand (the pilot leaves the ball to a nearer mate, going back
round it): allstar newcomer 6 of 8 then 3 of 8, allstar perfect 1 of 8 with 2.4 own goals a match. Back on the chase
plan. Note for every figure here: a bot decision draws from the game's one generator, so any change reshuffles every
later frame; differences under 3 wins of 8 are within what a re-shuffle moves.

**Seeds cut to 6** (Director, 02:40): the governor gave this lane about one run per 3 minutes from 02:30; the ladder
re-run is 6 seeds a cell, in the order allstar, rookie, pro.

### 5g. Idle came back up, and the kickoff that fixed it (03:00-03:35)
On the 02:30 code (every kickoff a real kickoff, taken at the ball's centre) the 6-seed ladder had **idle winning 3 of 6
at rookie and at pro** (step 4: 0 of 8 and 1 of 8). Isolation, rookie idle, 6 seeds: the kickoff counter reverted
(later kickoffs back on the attack path) -> 0 of 5; so it was the kickoff. A taker that drives at the ball's centre from
a diagonal spot sends it to the side boards; the attack path lines the ball up on the rival goal. An aimed point 1.5 m
behind the ball did not do it (pro idle 4 of 6, rookie 2 of 5).
Now `_kickoff` **is the attack's own line on a full boost** (behind the ball on the line to the rival goal, the flip
into it as the level flips; a rookie still sees GO 24 frames late and drives in without boost). An uncontested kickoff
is a shot, a contested one a 50/50. (`kick_dodge` in data/bots.json is no longer read: the attack's own flip decides.)
Idle on it, 6 seeds: **allstar 0 of 6 (2.17 : 4.67), pro 1 of 6 (1.33 : 4.83), rookie 2 of 6 (1.50 : 2.83)**.
Rookie newcomer on it: 5 of 6 (3.50 : 1.17), **first touch median 2.6 s** (6 of 6 touched; target <= 10 s: met).

### 5h. The playtester round, re-filmed on the landing code (04:24, `clips/s5_round4_60s.mp4`, 75 s, `stills/s5_round4_sheet.jpg`)
`tests/bot_round_film.gd` in the window (a one-minute 3 v 3 round, p1 the regular hand at pro): 0-0 at 0:00, the clip
ends as OVERTIME starts (the frame budget, 4500). (A first film at 03:48 was on the aimed kickoff of 5g, thrown back,
and deleted.) The worst three, as a player would say them (none fixed tonight):
1. "The camera goes behind the boards and I can't see my kart": at 0:39, 0:22 and 0:06 the lens stands behind the rail
   (5c's TV-camera rule) and the board fills the lower half of the picture; at 0:06 the kart is gone behind it.
2. "BOOST 0 all the time": the tank reads 0 in 9 of 12 frames of the sheet. The pads (amber discs, 12 each) read as
   floor marks; nothing leads a player to them except the empty-tank message.
3. "Which ones are mine?": mates and rivals are the same striped figure; the team shows only in the hat (red / mint).
   And a ball near the lens covers a quarter of the picture (0:33).

### 5i. The aimed kickoff thrown back (04:17): it made a goal machine
The whole 6-seed ladder on the aimed kickoff (5g) and two matrix cells told the rest: an allstar or pro taker aimed,
boosted and flipped into the ball scores straight from the kickoff against a hand that arrives late.

| level \ hand (wins of 6, for : against) | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 2 (1.50 : 2.83) | 5 (3.50 : 1.17) | 5 (2.83 : 1.00) | 5 (4.33 : 1.33) | 6 (4.33 : 0.33) |
| pro | 1 (1.33 : 4.83) | 1 (1.50 : 4.33) | 0 (1.83 : 6.17) | 2 (3.50 : 3.33) | 6 (5.50 : 2.33) |
| allstar | 0 (2.17 : 4.67) | 0 (1.83 : 6.50) | 0 (1.50 : 6.67) | 5 (3.50 : 3.00) | 4 (3.67 : 2.50) |

1 v 1 against the allstar rival: drive only 0 of 4 (1.75 : **27.25**), no flip 0 of 5 (3.20 : 17.40). The newcomer's
and regular hand's first touch at pro / allstar fell to 25-57 s (the taker always first). Idle is low, but because every
hand under sharp is crushed: worse to play than main. **Thrown back** to the 02:30 code (the kickoff at the ball's
centre: a 50/50 that sends the ball wide), the state this step lands with.

### 5j. The ladder that lands (6 seeds a cell, the 02:30 code; `.tl/kart/lad5b`, Director's cut to 6 seeds)

| level \ hand (wins of 6, for : against) | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 3 (2.50 : 2.50) | 6 (4.33 : 1.50) | 3 (2.33 : 1.00) | 6 (7.17 : 1.00) | 6 (5.33 : 0.67) |
| pro | 3 (2.50 : 2.50) | 2 (1.83 : 2.17) | 4 (2.50 : 1.67) | 4 (2.67 : 1.33) | 6 (4.00 : 2.00) |
| allstar | 1 (2.17 : 3.17) | 1 (2.00 : 2.83) | 3 (2.50 : 2.50) | 3 (2.83 : 2.17) | 4 (2.67 : 2.50) |

First touch after GO (median of 6): rookie newcomer 2.6 s, regular 2.5, sharp 2.3, perfect 2.2; pro newcomer 49.8 s,
regular 8.8; allstar newcomer 7.4, regular 13.8. Met: a newcomer wins at rookie (6 of 6), perfect >= sharp at every
level, the newcomer's first touch at rookie 2.6 s. **Open: idle wins 3 of 6 at rookie and pro** (two mates at the
level hold three rivals; step 4 had 0 of 8 and 1 of 8 because the rivals scored off the kickoff), and at allstar idle =
newcomer (1 of 6). What would close it, not done: a kickoff taker that aims without a guaranteed goal (aim at a post or
a corner, as RL kickoffs mostly do [estimate]), or the idle kart's two mates at a level's ordinary rotation (the third
rival as goalie adds little: two mates against three win half).

### 5k. Step 5 gates (04:20, the landing code, through `slot.sh 1 kart`)
`TL_GATE_PACKS_DIR=.tl/kart/gateroot tl check --tier full --only packs`: `PASS packs [1/1] found 1, completed 1; verb
runs 11 of 11` (lint, smoke, the 8 manifest bots incl. bot_first_match, bot_bots, bot_camera, invariants).
`tl check --tier fast` (03:48): arch 12/12, assets 4/4, cards 3/3, devx 230/230, foreman typecheck PASS.
