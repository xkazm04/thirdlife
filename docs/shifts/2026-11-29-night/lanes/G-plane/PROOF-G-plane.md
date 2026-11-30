# G-plane proof: Biplane duel to hockey parity (night of 29-30 Nov 2026)

Lane tree `.claude/worktrees/d29-plane`, branch d29-plane. The game: `engine/packs/biplane_duel/` (a house game, rebuilt
tonight). Every figure names the hand or probe it was read through. `[estimate]` = a number I could not source.

## Step 0: teardown

### 0a. The Create game played as a person (window, real keys)

Run: the Create game (`.tl/proof-games/n_biplane_taught`, v0.1.11, copied to `.tl/plane/create`; the original is
untouched) in a window at 60 fps, 1800 frames (30 s), through `teardown/newcomer_create.devices.json`: a newcomer who
presses only what the screen names ("Arrows fly. Hold W. SPACE fires, SHIFT rolls"): W held, arrows in human-length
holds, Space taps and two short holds, Shift twice. Filmed by `tools/winplay.sh` (the robot lane's window tool, through
the governor). Contact sheet, 1 frame a second: `stills/step0_create_newcomer_sheet.jpg`. Run result
`.tl/plane/create_newcomer.json` (state hash 657793..., 0 script errors).

What stops a person from playing or winning (seen in the window and in the run's events, worst first):
1. **The guns answer half a second late.** SPACE starts a 30-frame "wind-up" (moves.json `short.windup` 30, `long` 48,
   `charged` 54) before a single bullet leaves: the run's events show `windup_start` at f90 and `fired` at f119, every
   press. A dogfight's one verb is a Souls-like attack with a telegraph. All 7 of the newcomer's presses: `whiff`.
2. **Damage dealt in 30 s: 0, taken: 0.** Both hulls 100 at the end; the rival never shot. The newcomer cannot learn
   what wins because nothing happens.
3. **The screen teaches the juice, not the game.** From 0:06 to the end the hint line says "Q: harpoon Vesper,
   straight ahead of your nose" and a red "Q NOW!" ring sits on her: the harpoon (an ability) is the lesson; guns and
   flying are taught in one line for 5 s.
4. **The flight law is not a plane's.** Turn rate does not depend on speed (`turn_low/mid/high` by an "energy" meter);
   speed comes from holding W, not from height: a climb costs a meter, not speed; the nose levels itself; there is no
   stall from speed (only a scripted "stall turn" move). Turn against speed, energy and stall, the reference's core,
   are absent.
5. **Bodies pressed together.** Two `wing` events in 30 s (f539, f1192): the planes are held apart by a hard shove
   that teleports both (`_keep_apart`), with a wobble each time.
6. **The camera swings.** Measured: camera yaw p90 91 deg/s, max 244 deg/s; camera move p90 54 m/s, max 130 m/s
   (planes fly at 21-26 m/s): the view cuts to a side three-quarter "framing" in exchanges (sheet 0:08, 0:55).
7. **Souls words for a dogfight**: poise, composure, stagger, riposte, feint, armour frames, perfect windows
   (tuning.json `combat`: 46 numbers). None is on screen; none is a verb a pilot has.

**Decision (the brief's start): rebuild the flight law in the pack** (direction 8: the game owns its simulation). The
Create pack's law cannot be tuned to the reference because the reference's rows (turn against speed, climb against
speed, stall) are not in it as quantities. Kept from the Create game: the look (the harvest valley dressing, the two
biplane models and their detail: `gen/planes.gd`, `gen/harvest.gd`, `scripts/scenery.gd` from `scripts/art/art.gd`),
the world heights. Switched off (subtract before adding): the harpoon, the loop's smoke ring "REVERSED", deflect, the
lesson modules, the season, poise and composure. They can come back on a plain game that stands.

### 0b. The reference: an arcade biplane dogfight (Crimson Skies, Star Fox 64 all-range) on a WW1 airframe

Sources: the Sopwith Camel's published figures (Wikipedia "Sopwith Camel", specifications: length 5.71 m, span 8.53 m,
max speed 182 km/h = 50.6 m/s, armament 2 x .303 Vickers); the Vickers gun (Wikipedia "Vickers machine gun": 450-500
rounds a minute, muzzle velocity 744 m/s); gravity 9.81 m/s2 (a climb trades speed for height: v2 = v0^2 - 2 g h).
Arcade compression (how far Crimson Skies and Star Fox shrink the real numbers) I could not source: every arcade row
is marked [estimate] and anchored to the airframe row next to it.

**The tempo map** (the player's units: body lengths, seconds, shares):

| # | Row | Reference | Ours (bot_gym, perfect keys) | how |
|---|---|---|---|---|
| T1 | cruise speed in body lengths a second | Camel 50.6 m/s / 5.71 m = 8.9 /s; arcade [estimate] 4-6 /s | 30 m/s / 6 m = **5.0 /s** | gym `cruise_mps` 30.0 |
| T2 | crossing the arena at cruise | arcade [estimate] 8-12 s | 300 m / 30 = **10 s** | world radius 150 |
| T3 | a full turn at the corner speed | Camel [estimate] 8-10 s; arcade [estimate] 4-5 s | **4.58 s** (sustained, speed falls 30 -> 25.9) | gym `turn360_s` |
| T4 | turn radius in body lengths | Camel at 40 m/s, 9 s: 57 m = 10 lengths [estimate]; arcade 3-5 | 26 m/s x 4.6 s / 2 pi = 19 m = **3.2** | derived |
| T5 | the turn falls off above the corner speed | real: g-limited, rate = g n / v | rate = 90 x 30 / v deg/s (**60 deg/s at boost 46**) | plane.gd `turn_rate` |
| T6 | stall speed / cruise | Camel ~48 mph = 21.5 m/s [estimate] / 50.6 = 0.42 | 17 / 30 = **0.57** | tune `stall_speed` |
| T7 | a climb pays for height with speed | g = 9.81 (physics) | g = 9.81; a 60 deg pull from 30 m/s stalls after **2.7 s, 46 m higher** | gym `stall_after_s`, `stall_climb_m` |
| T8 | boost top / cruise | Star Fox boost ~1.5 [estimate] | 45.7 / 30 = **1.52**, 90 % in **1.77 s**, tank 3.1 s | gym `boost_top_mps`, `boost_t90_s` |
| T9 | brake / cruise (make a chaser overshoot) | Star Fox brake ~0.6 [estimate] | 20.1 / 30 = **0.67**, in **2.55 s** | gym `brake_low_mps` |
| T10 | bullet speed / plane speed | Vickers 744 / 50.6 = 14.7; arcade [estimate] 4-6 (lead you can see) | (150 + 30) / 30 = **6.0** | tune `guns.speed` |
| T11 | gun range in body lengths | WW1 aces opened at 50-100 m [estimate] = 9-17 lengths | bullets live 1 s = 180 m; the rival fires inside 85-110 m = **14-18** | tune |
| T12 | rate of fire | 2 x 450-500 /min = 15-17 /s | **12 /s** (every 5 frames, guns alternate) | tune `guns.every_f` |
| T13 | time on target to kill | arcade [estimate] 2-4 s | 100 hull / 5 a hit / 12 a s = **1.7 s** of perfect hits | tune |
| T14 | the evasive roll | Star Fox barrel roll ~0.5 s, deflects shots | **0.6 s**, 9.0 m sideways (1.5 lengths), bullets pass f3-f26 | gym `roll_side_m` |
| T15 | the loop (somersault: the chaser overshoots) | Star Fox somersault ~1.5 s [estimate] | **1.62 s**, 14 m high, back on the same heading (0.0 deg) | gym `loop_s`, `loop_heading_deg` |
| T16 | key to answer | hockey parity: <= 3 frames | **1 frame** for all nine keys | gym `answer_*` |

**The verb list** (cost, reward, window, answer):

| Verb | Key | Cost | Reward | Window | Answer |
|---|---|---|---|---|---|
| steer | ARROWS / WASD (UP climbs) | turning bleeds speed (2 m/s2 at full stick); climbing costs speed (g) | nose on the target | always (soft in a stall: 35 %) | bank and nose move frame 1 |
| guns | SPACE (hold) | none (no heat: subtracted) | 5 hull a hit, 12 rounds a second | out of the intro | muzzle flash and tracer frame 1 |
| boost | SHIFT (hold) | 32 energy a second; the turn falls off when fast | +52 % speed: close or escape | energy > 0, not in a loop | speed and the energy bar frame 1 |
| brake | CTRL (hold) | speed (a slow plane turns less, stalls sooner) | a chaser overshoots | not with boost | speed frame 1 |
| roll | Q (tap) | 25 energy, half the turn for 0.6 s | bullets pass f3-f26, 9 m jink | from level flight; pressed busy: queued | the roll frame 1 |
| loop | E (tap) | 35 energy, 1.6 s committed | a close chaser flies under: you end behind | energy >= 35; pressed busy: queued | the climb frame 1 |

editor-finding: the Create builder ported a melee duel's verbs (wind-up, poise, riposte) onto a plane; a card for
"flying duel" needs the flight law's quantities (turn rate against speed, g on the climb, stall speed) named first.
editor-finding: the first-flight lesson taught the ability (harpoon), not the plain verb (guns); a lesson must teach
the verb that wins before any juice.

## Step 1: gym (exit met)

`tests/bot_gym.gd` (in the manifest): your plane alone (drill_gym parks Vesper) under the game's chase camera, 14
scenes through the real actions, perfect keys (ctx.input). Result (seed 1): **ok, 21 rows held, 2574 frames checked, 0
visual faults**.

| Row | Measured | Bound |
|---|---|---|
| answer, frames from the press to a visible change: left, right, up, down, fire, boost, brake, roll, loop | **1** each | 1..3 |
| cruise | 30.0 m/s | 28..32 |
| boost top / 90 % in | 45.7 m/s / 1.77 s | 42..48 / 1.5..6 |
| brake low / 90 % in | 20.1 m/s / 2.55 s | 19..22 / 1.5..6 |
| full sustained turn (right held) | 4.58 s, speed 30 -> 25.9 | 3.5..6 |
| 60 deg pull from 30 m/s: stall after / height gained | 2.73 s / 46.3 m | 2..7 / 25..90 |
| roll: sideways | 8.99 m | 6..12 |
| loop: time / height / heading after | 1.62 s / 14.1 m / 0.0 deg | 1.3..2 / 8..30 / +-3 |
| a loop pressed during a roll | flies after the roll (1 roll, 1 loop) | buffered, never dropped |
| a loop with an empty meter (after 3.3 s of boost) | refused, named on screen ("NOT ENOUGH ENERGY FOR LOOP") | refused visibly |
| every frame | plane above 0.5 m, camera above 0.5 m, plane basis unit length (no part changes length), no position jump > 2 m, nose change <= 8 deg a frame, camera jump <= 3 m | 0 faults |

Changes the gym forced (named): the Create law's turn by "energy" replaced by turn against speed; the stall from speed
(it did not exist: a 55 deg climb levelled out at 16.6 m/s, so stall 17 m/s and throttle_k 0.4); boost reached only
43.6 m/s before its tank ran dry (boost_k 1.3); a loop pressed in a roll was dropped after 18 frames (the buffer now
holds while busy); the ceiling flattened the nose in one frame (55 deg pop: now eased over the last 12 m).
Window: `teardown/newcomer_new.devices.json`, 30 s, `.tl/plane/new1.json` (0 errors); the camera looked down at the
ground when Vesper was below (now held within 25 deg of level, the horizon always in the picture).

## Step 2: the object, the shot (exit met)

`tests/bot_shot.gd` (in the manifest), five staged scenes (drills), seed 1: **ok**.

| Scene | Expected | Measured |
|---|---|---|
| ahead: Vesper 60 m ahead, SPACE held 1 s | first hit after the flight time (24 f +- 4), >= 90 % hit | first hit **f21**, **12 / 12** |
| far: 210 m ahead | no hit (rounds live 1 s = 180 m) | **0 / 12** |
| cross, one round with her ON the cross | miss (the lead ring is 9.6 deg ahead of her) | **0 hits** |
| cross, one round with the LEAD RING on the cross | hit | **1 hit** (fired with her 10.4 deg off the cross) |
| dodge: she sits 50 m behind, trigger held; Q at f60 | hits before; none inside the roll's f3-f26 | **10** before, **0** inside, **8** dodged |

## Step 3: contact (exit met)

`tests/bot_contact.gd` (in the manifest), four timelines, seed 1: **ok**.

| Contact | Timeline held |
|---|---|
| hit | f0 hull -5, wobble 12, the drawn plane leans **13.7 deg** within 2 f; f12 wobble 0, flying (she never stops) |
| shot down | f0 falling (flame, smoke, shake, "SHOT DOWN!"); corkscrew; on the ground at **f142** (<= 150), the wreck still |
| ram (nose to nose) | f0 both hull 92, wobble 24; never closer than **7.50 m**; one ram only; **83 m** apart 90 f later (they slide past) |
| ground skid (DOWN held from 12 m) | f0 hull 94, nose **12 deg** up, wobble 24; one skid in 30 f; never under 2 m; flies on |

Changes the tests forced (named): a head-on ram pushed the planes back along their line every frame (bodies pressed
together, the Create bug): now they are slid round each other across the closing line; a plane shot down high stopped
in the air at the fall's time-out: now it sinks fast enough to meet the ground inside 150 frames.

## Steps 1-3 in a window (a person's keys)

Clip `clips/step1-3_newcomer_keys_25s.mp4` (25 s, 960 px), sheet `stills/step1-3_clip_sheet.jpg`: round 1 played through
`teardown/clip_steps13.devices.json` (only keys the screen names: Space, arrows, Up, Q, Shift, E, Ctrl). 0 errors. The
loop showed the world upside down (the view rolled with the plane): now the view holds where it stood and watches the
loop (sheet before the fix: row 4, frame 1); `bot_gym` now also fails any frame with your plane out of the picture
(0 such frames after the fix). The blind stream hit nothing (76 rounds, Vesper broke away); the hand ladder (step 4)
is the measure of whether a person can win.

Gate for the landing (a copy of the pack as the only gate root, `TL_GATE_PACKS_DIR`): `PASS packs [1/1] found 1,
completed 1; verb runs 6 of 6` (lint, smoke, bot_gym, bot_shot, bot_contact, invariants). `tl check --tier fast`: PASS
5/5 (249 units). After the camera fix: bot_gym ok (2574 frames, 0 faults), bot_shot ok, bot_contact ok.

## Step 4: bots

**The rival** (`scripts/pilot.gd`, one mind for every level; the levels in `data/tune.json` `levels`). Every level flies,
chases, leads its aim, fires in bursts, boosts, defends (a break turn toward the side its chaser sits on, so it turns
across his nose), rolls when the chaser's guns are hot and loops off a close tail; the ACE also brakes to make a chaser
overshoot. Below 21 m/s it stops climbing (energy sense). A level is easy by clumsiness only:

| | ROOKIE | PRO | ACE |
|---|---|---|---|
| decides every (frames) | 26 | 14 | 7 |
| aim error (deg) / share of the lead | 9 / 35 % | 4.5 / 80 % | 2 / 100 % |
| aim between decisions | stale (the last look) | tracked | tracked |
| stick | 55 % | 80 % | 100 % |
| fires inside (deg, m) | 9, 85 | 6, 100 | 4.5, 110 |
| roll / loop off a tail (chance a look) | 10 % / 0 | 30 % / 12 % | 45 % / 25 % |
| boost / brake | no / no | yes / no | yes / yes |

**The player's hands** (`tests/support/hand_pilot.gd`): the same pilot mind at a player's settings (decides every 8
frames, 1.5 deg, full lead: what the lead ring shows) reads both planes and presses the declared keys through TLHand
(newcomer, regular, sharp, perfect); idle presses nothing. 15 cells `tests/bot_ladder_<level>_<hand>.gd`, kept out of
the manifest, run with `tools/ladder.sh` (tl ladder on a copy whose manifest names them).

Changes at step 4 (named): guns damage 5 -> 3 (time to kill with every round on target 100 / 3 / 12 = 2.8 s, the
Director's "about 3 s"; T13 in the tempo map moves from 1.7 s to 2.8 s); `drill_down` puts Vesper on 2 hull (one round
still downs her); the tests read the damage from tune.json.

**What the first window run of the hands showed** (`tools/winbot.sh`, rookie x newcomer, 90 s, before the fix): both
planes circled each other for the whole round (a Lufbery circle), Vesper broke away from every tail and fired 0 rounds
in 90 s, the newcomer hit 6 of 96, the round went to the clock at 0-0. A rival that never shoots is absent, not clumsy.
Fix: she notices a tail late (react_tail_f), breaks for at most defend_max_f, then reverses into her chaser
(reverse_f), and fires whenever her nose is on you or on the lead (the nearer of the two).

**Ladder C** (6 seeds, --par 2, all 15 cells; `ladder6_C.txt`), the rival above with ROOKIE stick 0.7, cone 14:

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| ROOKIE | 0/6 | 6/6 | 6/6 | 6/6 | 6/6 |
| PRO | 0/6 | 4/6 | 6/6 | 6/6 | 6/6 |
| ACE | 0/6 | 0/6 | 0/6 | 1/6 | 6/6 |

**Ladder D** (6 seeds; ROOKIE re-tuned: decides every 22, 7 deg, half the lead, stick 0.75, sees a tail after 45; ACE
softened once: every 8 frames, 2.6 deg; `ladder6_D.txt`): ROOKIE idle 0/6, newcomer 6/6, regular 6/6, sharp 6/6,
perfect 6/6; ACE idle 0/6, newcomer 0/6, regular 0/6, sharp 1/6, perfect 6/6. The Director (02:25): ACE too steep, a
sharp human should win sometimes; softened again (every 10 frames, 3.4 deg, sees a tail after 14, rolls 40 %, loops 20 %).

## Step 5 (in progress): the mechanic matrix

**Ablation at PRO x regular** (6 seeds each, `ablation6_E.txt`; base PRO x regular from ladder C: 6/6, 2.00 : 0.00):

| hand's verbs | wins | rounds for : against |
|---|---|---|
| all | 6/6 | 2.00 : 0.00 |
| all but guns | 1/6 | 1.00 : 1.67 |
| all but boost | 6/6 | 2.00 : 0.00 |
| all but brake | 5/6 | 1.83 : 0.50 |
| all but roll | 6/6 | 2.00 : 0.17 |
| all but loop | 6/6 | 2.00 : 0.00 |
| steer + guns only | 6/6 | 2.00 : 0.17 |
| steer + boost only | 0/6 | 0.17 : 2.00 |
| steer + brake only | 2/6 | 1.17 : 1.50 |
| steer + roll only | 1/6 | 0.50 : 1.67 |
| steer + loop only | 1/6 | 0.50 : 1.67 |

Read honestly: at PRO a regular hand wins with guns alone; boost, roll and loop cost it nothing. The base is saturated
(6/6), so the matrix cannot show what a verb is worth there. Wins without guns come from rounds that go to the clock
(the rival loses hull on the ground and in rams). The matrix is being re-read at ACE x sharp, where the base is not
saturated.

## Step 4 exit: the ladder as landed (6 seeds a cell, --par 2, wins of a best-of-three, rounds for : against)

PRO from ladder C (its numbers and the mind's code did not change after it), ROOKIE from ladder D, ACE from ladder F
(`ladder6_F_ace.txt`, after the Director's softening). Every figure through the named TLHand profile.

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| ROOKIE | 0/6 (0.00:2.00) | **6/6** (2.00:0.00) | 6/6 (2.00:0.00) | 6/6 (2.00:0.00) | 6/6 (2.00:0.00) |
| PRO | 0/6 (0.00:2.00) | 4/6 (1.67:0.67) | 6/6 (2.00:0.00) | 6/6 (2.00:0.17) | 6/6 (2.00:0.17) |
| ACE | 0/6 (0.00:2.00) | 0/6 (0.17:2.00) | 1/6 (1.00:1.83) | **3/6** (1.50:1.00) | **5/6** (1.83:0.50) |

- Idle is 0 everywhere; the newcomer wins at ROOKIE 6/6; perfect >= sharp at every level; ACE spreads 0 / 1 / 3 / 5.
- ROOKIE spreads by match length, not wins: newcomer 9689 frames a match, regular 5811, sharp 3379, perfect 4675 (no
  hand loses a round at ROOKIE: she is easy, she still fires 10-20 rounds a round and hits).
- Round length (cell runs, seed 1, before ladder D): ROOKIE x newcomer rounds 83 and 90 s (both to the clock on hull);
  PRO x regular 90 and 59 s. From the ladders' match lengths (frames less intros and endings, per round played):
  ROOKIE x sharp ~25 s, PRO x perfect ~32 s, ACE x sharp ~60 s.

**Ablation at ACE x sharp, before** (`ablation6_G_ace_before.txt`, 6 seeds, base ACE x sharp 3/6): all but guns 0/6, all
but boost 1/6, all but brake 1/6, all but roll 3/6, all but loop 3/6; steer + guns only 0/6, + boost only 0/6, + brake
only 0/6, + roll only 0/6, + loop only 0/6. Guns alone do not win at ACE. But no-roll and no-loop gave the base's very
frames (11828): the hand never rolled or looped, so those two verbs were unmeasured, not worthless.

**Making the defensive verbs pay** (the Director, 02:55): `tests/bot_verbs.gd` (now in the manifest). The ACE sits 25 m
on your tail with her mind on; you answer with one verb for 5 s. Her hits on you:

| answer | her hits in 5 s | places swapped (she ahead, nose off you) |
|---|---|---|
| none | 34 | never |
| Q roll each time her guns are hot (6 rolls) | **14** | never |
| CTRL brake 3 s | **21** | never |
| E loop at once | **5** | never |

Each defensive verb pays in hull. None of them swaps the places against the ACE: she does not fly into a braking or
looping plane. Found on the way and fixed: a chaser at the ram distance was slid along beside its target for 2 s (the
ram resolution held them at 7.5 m while she kept aiming at him): now any pilot inside 15 m and closing pulls up and away.
The ACE's brake was a chaser's brake (it matched a braking target, so no brake could ever make her overshoot): now
she brakes only when defending. The players' hands defend more (roll 60 %, loop 30 % of the looks when tailed inside a
30 deg cone), so every hand ladder was re-read (ladder H, below).

## Ladder H: the final reading (all 15 cells and the ACE ablation, 6 seeds, --par 2; `ladder6_H_final.txt`)

After the rival's 15 m break-away, the defender's brake, and the hands' defence (above). Every figure through the
named TLHand profile; wins of a best-of-three (rounds for : against).

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| ROOKIE | 0/6 (0:2) | **6/6** (2.00:0.00) | 6/6 (2.00:0.00) | 6/6 (2.00:0.00) | 6/6 (2.00:0.00) |
| PRO | 0/6 (0:2) | 3/6 (1.50:1.17) | 6/6 (2.00:0.17) | 6/6 (2.00:0.17) | 5/6 (1.83:0.33) |
| ACE | 0/6 (0:2) | 0/6 (0.00:2.00) | 1/6 (1.00:1.67) | **2/6** (1.17:1.50) | 4/6 (1.50:1.33) |

- Idle 0 everywhere; the newcomer wins ROOKIE 6/6; ACE: sharp 2/6 (the Director's 2-4), perfect 4/6 above it.
- **Not met at PRO: perfect 5/6 < sharp 6/6** (one seed; the intervals overlap, 54..100 against 100..100). The perfect
  hand presses every defensive want at once (roll 60 % of the looks when tailed), and a roll halves the turn.
- ROOKIE spreads by match length only: newcomer 11752 frames a match, regular 7422, sharp 5377 (no hand loses a round).

**The mechanic matrix at ACE x sharp** (base 2/6):

| the hand's verbs | wins | rounds for : against | what the verb is worth |
|---|---|---|---|
| all | 2/6 | 1.17 : 1.50 | |
| all but guns | 0/6 | 0.17 : 2.00 | guns: the win itself |
| all but loop | 0/6 | 0.67 : 2.00 | loop: -2 wins, -0.5 rounds |
| all but boost | 1/6 | 1.00 : 1.67 | boost: -1 win |
| all but roll | 2/6 | 1.33 : 1.50 | roll: 0 wins (it pays in hull in bot_verbs, not in wins here) |
| all but brake | 3/6 | 1.50 : 1.17 | brake: +1 win without it (the brake costs this hand) |
| steer + guns only | 1/6 | 0.67 : 1.83 | guns alone win 1 of 6 (half the base) |
| steer + loop / roll / boost / brake only | 0/6 each | 0.33 / 0.17 / 0.00 / 0.00 : 2 | |

Read: guns, loop and boost each carry wins; guns alone win 1/6 against the full hand's 2/6, so **"guns alone must
not win" is not met** (1 of 6, not 0); roll pays in hull, not in wins; the brake does not pay this hand (its mind brakes
when tailed inside 30 m, and the ACE does not overshoot: it only slows the escape).

## Step 5: the match

**Rules and the win a newcomer can reach.** Best of three rounds. A round ends when a plane is shot down, or at 90 s,
when the plane with more hull takes it (an equal hull is a drawn round). Keys 1 2 3 choose the level; R or SPACE after
the match starts a new one. Through the newcomer hand: ROOKIE 6/6 matches, PRO 3/6 (ladder H).

**The HUD.** Top: YOU n, the clock, n VESPER, and "ROUND r - LEVEL - FIRST TO 2". Bottom left: HULL, ENERGY (its costs
named), SPEED in km/h, "STALL: NOSE DOWN". Top right: Vesper's hull. Centre: the gun cross at 80 m; a box on Vesper
with her distance; the lead ring (red when the cross is on it); an edge arrow with her name and distance when she is
out of the picture; "HIT", "SHOT DOWN!", "YOU ARE HIT!", "ON YOUR TAIL! Q roll E loop or turn hard", "EDGE OF THE
VALLEY: TURNING YOU BACK", "ROLL QUEUED", "NOT ENOUGH ENERGY FOR LOOP". Bottom: every key, always.

**The first 30 seconds.** Round 1 opens with Vesper 70 m ahead and 4 m above, both at cruise: "ROUND 1 / Vesper is
ahead: put the cross on her and hold SPACE" for 1.5 s, the guns live from then. The regular hand's first hit lands at
2.5 s (the window run below); the newcomer's at ROOKIE lands inside the first round in every ladder match (it wins
them all) [the exact second not read for the newcomer].

**The 60 s clip** `clips/step5_full_round_rookie_regular_60s.mp4` (960 px, from 13 s into the round to its end), sheet
`stills/step5_full_round_sheet.jpg` (one frame each 2 s of the 75 s film): the regular hand at ROOKIE in a window, the
real renderer and HUD, `tools/winbot.sh`. Round 1 lasted 68 s of fighting: you hit 23 of 69 (33 %), she rolled once,
you looped once; SHOT DOWN at 0:25 on the clock, the corkscrew, "YOU TAKE THE ROUND", ROUND 2 opens head on.
Your plane in the picture 93 % of the fight.

**The playtester's worst three** (the window films of the newcomer and regular hands at ROOKIE, and the ladders):
1. **At ROOKIE Vesper hardly fights back**: 6 rounds fired in 68 s, 0 hits (the regular film); no hand lost a ROOKIE
   round in 30 matches. Easy is right for ROOKIE, but a rival who does not shoot teaches nothing about defence (the
   Q / E / CTRL verbs never come up). Fix in flight: ROOKIE sprays from a 25 deg cone (wide and late, mostly misses),
   ladder re-read below.
2. **Your own plane is big and often seen side-on in a hard turn**, and in a close fight it covers Vesper for a moment
   (sheet 0:53): the camera's pull toward her (up to half the way) swings the view off your tail. Small: the edge arrow
   and her box keep her found; she is in the picture most of the time.
3. **Fights are tight scrums** (10-30 m apart, both circling), so the lead ring sits close to her box and the duel
   reads as a knot more than as passes. Small: it is where hits happen; a bigger valley or a faster plane would open
   it, and that is a tempo change I did not make tonight.
ROOKIE x sharp rounds of about 25 s: fine for ROOKIE (a sharp player should finish a rookie fast; the newcomer's
rounds at ROOKIE run 60-90 s, which is the case ROOKIE is for).

**After fix 1 (ROOKIE sprays from 25 deg; `ladder6_I_rookie.txt`, 6 seeds):** ROOKIE idle 0/6, newcomer 6/6, regular
6/6, sharp 6/6, perfect 6/6 (sharp and perfect matches frame-identical to ladder H: she never got her nose that near
them). Cell runs, seed 1: against the regular hand she fired 12 rounds and hit 6 (was 6 fired, 0 hits); against the
newcomer 27 fired, 8 hit; rounds 68 / 52 s (regular) and 66 / 90 s (newcomer). Better, still timid: worst thing 1 is
smaller, not gone.
