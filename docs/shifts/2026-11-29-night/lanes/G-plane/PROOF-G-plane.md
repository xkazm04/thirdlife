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
