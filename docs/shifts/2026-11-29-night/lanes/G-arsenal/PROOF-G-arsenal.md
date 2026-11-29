# PROOF G-arsenal: Arsenal hockey to hockey parity (night of 29-30 Nov 2026)

Tree `C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-arsenal` (branch d29-arsenal, main aa56efbb). The house game:
`engine/packs/arsenal_hockey/`. Scratch and raw output: `.tl/a/` (not tracked). Every figure below names its hand. Nobody
has played the new game with real hands yet.

Instruments:
- **the lab** (`engine/cores/rink/lab/bin/rinklab.exe`, built here at 20:25): thirdjam's JamCore with thirdjam's own
  playtester classes (idle = no input, novice, regular, good; `PLAY.md` "How it was measured"); `rinklab gym` prints the
  tempo probes. My aggregation: `.tl/a/tools/ladder.mjs` (copied into `tools/` here at the end).
- **the hand-limited player** (`engine/packs/arsenal_hockey/tests/support/player.gd`): one person through the pack's keys
  and cursor only, every press through `TLHand` (newcomer, regular, sharp, perfect; idle presses nothing). It sees the
  drawn snapshot (every skater, the puck), the controls panel and the hint line. It is a plain scripted hockey brain, much
  weaker than thirdjam's playtester (it never dekes, spins, lifts, one-times or braces). Run headless by `tl.sh bot`;
  filmed in a real window by `.tl/a/tools/clipw.sh` (the movie writer, the shared window lock).

## Step 0: teardown

### 0a. What the game is now (v0.1.32, `.tl/proof-games/n_arsenal_told`, copied to `.tl/a/cur`, original untouched)

It runs on the rink core like hokej, with the same scripts (the rink template, byte for byte but comments) plus
`scripts/harbour.gd` and `scripts/harbour_toys.gd` (1,189 lines of drawing) and a cartridge that changes a lot of the game
(`data/harbour.cartridge.json` against thirdjam's `hockey.regular`, key by key):

| What | hokej (thirdjam regular) | the old Arsenal |
|---|---|---|
| rink, net | 90 x 45 m, goal 4 m | **60 x 30 m, goal 2.8 m** |
| teams | 5 v 5 | **3 v 3** (thirdjam's own lane A156 moved its Arsenal mode from 3 v 3 to 5 v 5: "at three a side the human passes 0.2 to 0.8 times a play minute", MODES.md) |
| rules | first to 3 | 3:00 timer, plus "tide turns": the conceding side skates 12 % faster for 8 s after every goal |
| zones | none | 4 yellow arrows (fast ice: speed x1.35, acceleration x2 for 75 frames after crossing), 2 purple SLOW rings r 3.5 m at x = +-10 (slow ice 0.7: skaters and the puck), 2 boost spots |
| F | nothing | **the meteor**: `shotgun` with trigger `mode`, magnitude 2, back every 720 f (12 s): the next shot flies 2x and knocks down every skater within 1 m of its path |
| a landed check | a knockdown | **MEGA** for anyone who lands one, bots too: mass x2, speed x1.1, turn x0.6, check_speed_min x0.25 for 300 f; the drawing makes him twice as big and pulls the camera 3.5 m back and 2 m up when it is you |
| bots | regular | rookie by default; body_check 1, check wind-up 6 f (8), check reach 2 m, yield margin 0 |
| camera | 6 m back, 3.5 up | 7 back, 4 up |
| the pack | | F is taken out of the raw input for 60 f after every drop (`_lock_f`), while the plate says "F: METEOR READY" |

### 0b. Played as a person, through the keys

**Film** (`.tl/a/film/cur_newcomer_60s.mp4`, raw, not kept; stills in `stills/s0_old_*.jpg`): the newcomer's first 60 s at
ROOKIE in a real window (d3d12, 1280 x 720, the movie writer), the hand-limited player as a newcomer (TLHand: reacts in
14-23 f, cursor 15 m/s and up to 0.6 m off, lapses 6 a minute), pressing only the keys the panel names (WASD, Shift, LMB,
RMB, Space, F). What I saw on the sheet (`stills/s0_old_newcomer_sheet_3s.jpg`, a frame every 3 s):
- "YOU ARE MEGA!" at 3 s, 6 s and 33 s; at 21 s the giant own figure fills the bottom third of the screen
  (`stills/s0_old_f21.jpg`); "HIS CHECK MADE HIM MEGA: KEEP AWAY" and an orange "MEGA! 7 m" arrow for a rival who is off
  screen (`stills/s0_old_f18_mega_offscreen.jpg`).
- Two goals against inside 35 s, one GOAL banner laid over "YOU ARE MEGA!".
- Big purple SLOW words, yellow arrows and floating boosts in the middle of every view; the camera often looks at the side
  boards (the 60 x 30 rink is the width of the screen).

**Measured through the pack's keys** (the hand-limited player, seeds 1-3 a cell, a whole match; `.tl/a/pt_cur.txt`,
`.tl/a/pt_hokej.txt`; the same player and seeds on hokej):

| cell | old Arsenal: won, goals for : against, takes against him, passes (reached) | hokej (same player) |
|---|---|---|
| rookie, newcomer | 0 of 3, 2.0 : 5.7 in 3 min, 14.7 takes, 7.0 (1.7) | 2 of 3, 2.3 : 1.0, 8.3 takes, 9.0 (1.7) |
| rookie, regular | 2 of 3, 5.7 : 3.7, 17.3 takes | 3 of 3, 3.0 : 0.7, 14.3 takes |
| pro, newcomer | 0 of 3, **0.3 : 8.7** in 3 min | 0 of 3, 1.0 : 3.0 |
| pro, regular | 0 of 3, 1.3 : 5.3 | 0 of 3, 0.7 : 3.0 |
| MEGA starts a match (rivals / him) | 6-12 / 3-9 | - |

**Measured on the core** (thirdjam's playtester classes in the lab, 40 seeds a cell; `.tl/a/lad_harbour.txt`,
`lad_arsenal.txt`, `lad_regular.txt`; win %, goals for : against, knockdowns of all skaters a match):

| level | hand | old Arsenal (3:00) | thirdjam's Arsenal mode | thirdjam regular (PLAY.md, 200 seeds) | regular here (40 seeds) |
|---|---|---|---|---|---|
| rookie | idle | 3 %, 1.2 : 5.6 | 60 % | 60.5 % | 68 % |
| rookie | novice | 95 %, 7.9 : 3.5, 26 kd | 100 % | 97.5 % | 100 % |
| rookie | regular | 100 %, **14.5 : 2.8**, 31 kd | 100 % | 100 % | 100 % |
| pro | idle | 0 % | 18 % | 9.5 % | 10 % |
| pro | novice | 45 % | 45 % | 24.5 % | 23 % |
| pro | regular | 100 %, **12.6 : 6.3**, 35 kd (17 by the meteor) | 68 % | 75.5 % | 75 % |
| pro | good | 95 % | 73 % | 76 % | 70 % |
| all_star | regular | 100 % | 68 % | 39.5 % | 45 % |
| all_star | good | 100 % | 70 % | 53.5 % | 65 % |

The lab reproduces PLAY.md's regular ladder within its 40-seed noise (pro 10 / 23 / 75 / 70 against 9.5 / 24.5 / 75.5 / 76),
so the instrument holds. The old Arsenal is a shooting gallery: thirdjam's regular hand scores 12-15 goals in three minutes
at every level, 31-40 skaters go down a match (15-19 of them by the meteor), and skill stops showing above the novice.

**The tempo probes** (`rinklab gym`, the same 43 scenes): thirdjam's Arsenal mode prints the same 43 lines as
`hockey.regular`, byte for byte. The old Arsenal changes 41 of them: from rest to 95 % of top speed 89 f (thirdjam 36: the
start runs through the slush), a carried puck lost after 71 f (kept 418 of 418), a 30 m pass arrives at 4.0 m/s (8.6),
a held 15 m pass flies 42 f (34), a full shot 48.9 m/s (51.6).

### 0c. What stops a person from playing or winning (the old Arsenal)

1. **Goals against at 2-3 a minute.** The newcomer loses every seed even at rookie (2.0 : 5.7); at pro 0.3 : 8.7.
2. **MEGA is a rival's weapon.** Any landed check makes the checker heavy, bots included (rivals start MEGA 6-12 times a
   match against the newcomer); a MEGA man fells anyone he touches (check_speed_min x0.25). When it is you, your own giant
   figure and the pulled-back camera hide the play (`stills/s0_old_f21.jpg`).
3. **The meteor decides matches.** Back every 12 s from the first drop; 15 uses and 15-19 knockdowns a match for
   thirdjam's regular hand. J1's own lab figure (27 Nov): wins at pro 39 of 40 with F, 23 of 40 without.
4. **The slush eats the puck.** Two slow rings sit 10 m from centre on a 60 m rink, where the play passes: the gym's
   carried puck is lost after 71 frames, a 30 m pass arrives at half speed.
5. **The arrows change the tempo under the player's feet**: x1.35 speed and x2 acceleration for 75 frames after a crossing.
6. **Three a side on a small rink**: the brain's shapes are for five (thirdjam's MODES.md); passes reach a mate 1-2 times a
   match for the newcomer.
7. **Skill does not show** above the novice (the core ladder above).
8. **A dead key the screen calls live**: F is filtered for 60 frames after every drop while the plate says "F: METEOR READY".
9. **The screen is full of words**: MEGA arrows for rivals off screen, "HIS CHECK MADE HIM MEGA", TIDE TURNS, the meteor's
   lines, all in the hint slot at once (the hint changes 30 times in the first 80 s).
10. **Rookie by default**: thirdjam's rookie is won by an idle hand (60 %); the old Arsenal's own rookie is the opposite (3 %).

### 0d. The reference

**thirdjam's own Arsenal mode** (`engine/cores/rink/native/content/Cartridges/modes/hockey.mode.arsenal.cartridge.json`,
"Grab a boost, get a trick on F."), on the same core as hokej: thirdjam's regular game (5 v 5, 90 x 45, first to 3) plus
boosts that spawn in a 70 x 14 m lane at mid-ice (speed x1.5 for 300 f, precision x2 for 480 f, every 120 f, 4 of each on
the ice; bots take them too), and a trick on F for the human when he takes a boost: one of shotgun, hip check, shield,
slow puck, three uses, 180 f apart. Its numbers were set by thirdjam's own lanes (A84, A105, A149, A156; MODES.md row
"Arsenal": 4.7 tricks a match, none in 13 of 200 matches). The genre reference behind it is the arcade hockey of NHL Hitz
and NHL '94 that thirdjam itself was built on (HOCKEY-BALANCE.md section 3).

**Tempo map** (the player's units; all measured on thirdjam's simulation by the lab gym, `PLAY.md` section 1, and the lab
prints the same lines for the Arsenal cartridge; none is an estimate):

| Ratio | thirdjam (Arsenal = regular) | old Arsenal |
|---|---|---|
| Crossing a third of the rink from rest against a body check's window | 30 m in 159 f : 20 f (8 windows) | 20 m (a third of 60 m) in about 120 f, through the slush |
| The carrier against a free skater | 10.12 : 12.65 m/s = 0.80 | the same body, but the puck dies in the slush |
| A chaser's gain against a poke's window | closes 2.53 m/s: a 5 m gap to stick range in 76 f : an 11 f window | chase probes broken by the rink's size |
| A 15 m tap pass against a defender's 10 m from rest | 63 f : 64 f (1.0) | 58 f : 64 f |
| A full shot's hold against a defender at speed | 30 f, in which he covers 6.3 m | 45 f (charge_frames_max 45) |
| A 10 m charged shot against the goalie's read | 11 f : 21 f | 12 f : 21 f; the meteor's shot 2x |
| The reverse stop against a 90 degree turn at speed | 29 f (3.0 m) : 50 f | the same |
| The sprint's bar: on against refill | 180 f : 359 f | the same |
| A possession; a carry (matches, regular hand, pro) | 2.35 s; 0.82 s | carries 0.77 s |

**Verb list** (cost, reward, window, answer). The ten plain verbs are PLAY.md section 2a word for word (skate, sprint, the
reverse stop, brake, deke, spin, the sweep shield, stick aim, pass and saucer, one-timer, tap shot, charged shot, poke,
lift and cross-check, body check, brace, draw, signals). The Arsenal adds (thirdjam: `JamSim.cpp` TryAbility 4500-4535,
StepShotgun 4537-4552, NotifyPickupTaken 573-588; CARTRIDGE.md `game.abilities`):

| Verb (key) | Cost | Reward | Window | Answer |
|---|---|---|---|---|
| Take a boost (skate over it) | a detour into the mid-ice lane | speed x1.5 for 5 s or precision x2 for 8 s; for the human, a trick on F if he holds none | while it lies there; bots take them too | get there first |
| Shotgun (F with the puck) | a charge; the shot leaves at once | the shot at 1.5x speed; every standing skater within 1 m of its path goes down | the frame of the press | not standing in the line; a skater in his release grace or under a shield stays up |
| Hip check (F without the puck) | a charge | the next check lands from a standstill, knocks down 1.5x as long and pushes 3 m | the check's window | stay out of reach; a shield |
| Shield (F) | a charge | 6 s in which checks and lifts on him fail (the body still bumps) | 360 f | a poke (the puck is not shielded); wait it out |
| Slow puck (F) | a charge | the next pass or shot travels at 0.5x for 2 s, then wakes up | 120 f | read it: it is slow |

## Step 0 exit

- Played as a person in a window through the keys: met (film and stills above; the player presses only named keys).
- The list of what stops a person: met (0c, ten lines with their evidence).
- The reference's tempo map and verb list: met (0d; sourced, nothing estimated).

## Decision (direction 1 and "subtract before adding")

Port the whole reference first: the new `engine/packs/arsenal_hockey` is the rink template (hokej's own code, byte for byte)
with **thirdjam's Arsenal mode cartridge verbatim** (`data/arsenal.cartridge.json`). Everything the old game added on top
(MEGA, the meteor's mode trigger, the arrows, the slush, tide turns, 3 v 3 on 60 m, the harbour drawing, the F lock) is
off by being absent. Nothing of it is deleted from the world: the old pack stays in `.tl/proof-games/n_arsenal_told`, and
any of it can come back as data once the plain game stands (the meteor is thirdjam's own `shotgun`, already one of the
four tricks).

## Step 1: the gym

`tests/bot_gym.gd` (seed 1; the gym's own ice `data/arsenal_gym.cartridge.json`: the game's cut without boosts and tricks,
so the gym is one body and nothing else; the other nine parked). Through the pack's keys only, under the game's camera
(`scripts/cam.gd`, thirdjam's follow camera, the template's byte for byte). The skater walks off the boost lane to a stop
at (-20.5, -19.7), then the drill.

| Row | Arsenal (through the keys) | hokej, same test | thirdjam (PLAY.md section 1) |
|---|---|---|---|
| top speed, free | 12.96 m/s (a brief overshoot; settles at 12.65) | 12.96 | 12.65 |
| from rest to 95 % of top | 36 f | 36 f | 36 f |
| 10 m / 30 m from rest | 63 f / 158 f | 63 / 158 | 64 / 159 |
| reverse stop from 12.65 m/s | 29 f, 2.97 m | 29 f, 2.97 m | 29 f, 3.0 m |
| sprint top; the bar | 14.59 m/s; empty after 180 f | 14.59; 180 | 14.55; 180 |
| the stop button: speed after 1 s | 5.01 m/s from 11.54 | the same | 119 f, 12.9 m from 12.65 |

And the lab: `rinklab gym -cartridge=arsenal` prints the same 43 probe lines as `hockey.regular`, byte for byte: every
tempo row of the reference (carrier, chase, pass and shot rows included) holds for the game's cartridge.

**Keys** (frames from the press to the first visible answer: the core's motion, or the figure's bones moving more than
2 cm against the frame before and more than twice their last six frames): W 1, A 1, S 1, D 1, Shift 1, Ctrl 1, LMB 1,
RMB 1, E 1, **Space 1** (it was 99: thirdjam draws the poke only when it meets a carrier, so a poke at open ice showed
nothing at all; `match_view.gd` `_open_poke` now plays the clean poke take for it. A change from the reference, named;
hokej still has the dead Space on open ice). F and Q have nothing to do in the gym (no trick, no puck): step 2.

**Visual defects every frame** (thirdjam's figure as `rigs/skater/review/skater_defects.gd` measures it), against hokej on
the same drill from the same stop: bone lengths 0 frames (both); blade 206 frames, worst 16.4 cm under the ice (hokej 206,
16.4 cm); skates 214 frames, worst 9.0 cm (209, 9.0); pops 36 frames, worst 101 degrees (33, 100.6: the 3 more are the new
open-ice poke); stick 9 (9); the puck band 65 (65). PASS at hokej parity (5 % and one frame of slack, the figure gym's own
gate). Honest note: parity is not the eye's ideal. The worst blade frames (5-20 cm under the ice for 1-2 frames) come where
the sprint's bar runs out and in the reverse stop; the pops at the stick socket. They belong to the shared figure
(`engine/rigs/skater`, `engine/cores/rink/view`) and are hokej's too.

**Film**: `clips/s1_gym_26s.mp4` (26 s, a real window, d3d12, 960 wide), sheet `stills/s1_gym_sheet_2s.jpg`. Seen: the
skater alone, the camera behind him, the stop and the sprint read. The HUD keeps the faceoff card ("MATCH 1", "2 HOLD")
through the gym (the gym steps the opening faceoff before the HUD's first frame: a test stand, not the game).

Step 1 exit: met (tempo rows equal, every key in 1 frame, defects at the house game's parity).

## Step 2: the object (the puck, the boosts, the four tricks)

Staged scenes: `data/scenes.json` and `data/scenes/*.cartridge.json` (the game's cut with the skaters placed by their
spawns; written by `tools/scenes.mjs.txt`). A test presses the key-less action `scene_<name>` on frame 0; `main.gd`
`_stage` opens the scene's cartridge and steps the opening faceoff, and the scene plays as the match does (all figures,
the camera, the HUD). Seed 1, through the keys.

| Test | Expected (source) | Got |
|---|---|---|
| `bot_obj_carry_pass` | the puck kept through a carry at the carrier's top 10.12 m/s; a tap pass leaves on the release; the mate has it within 90 f (thirdjam's 15 m tap: 63 f) | kept 191 of 191 f, top 10.12; left 1 f after the release; the mate carried it after 69 f |
| `bot_obj_shot` | a full 30 f charge leaves at 51.6 m/s (+-5 %); a goal at the open net within 20 f | 51.6 m/s, left 1 f after the release, GOAL 13 f after it |
| `bot_obj_shot_crease` | the same shot with orange's back in the crease: a goal or a save | saved 10 f after the release |
| `bot_obj_boost` | the boost his on the frame he crosses it; a trick in his hands on the same frame; the plate names it; faster than any unboosted skater; F answers within 3 f | taken at frame 198, trick (shield) the same frame, plate "F: SHIELD  READY  x3", top 17.80 m/s, F answered in 0 f |
| `bot_trick_shotgun` | F with the puck: the shot leaves at 1.5 x 35.7 = 53.6 m/s and all three on its path go down (thirdjam's own Jam.Core.Abilities scene) | left 1 f after F at 53.5 m/s; 3 of 3 down |
| `bot_trick_hip`, `bot_trick_hip_plain` | F, then contact at 4.6 m/s: he goes down and is pushed; the same contact with no key: he stays up | down 5 f after F, up 135 f later, moved 7.3 m; the control: stays up |
| `bot_trick_shield`, `bot_trick_shield_none` | 360 f of shield in which checks and lifts on the holder fail; the control without it | shield 360 f, orange's lift on him a miss; without it the same lift is clean and takes the puck |
| `bot_trick_slow` | the pass leaves at x0.5, stays slow 120 f unless a mate takes it, doubles on waking | x0.50 from 4 f after the pass for 119 f, 2.77 -> 5.49 m/s (x1.98) |

What the scenes taught, for a person: **a shot leaves where he faces, not where the cursor points.** With the cursor on
the net while skating across, the left button winds up 30 frames and then nothing leaves (thirdjam's TryShoot refuses a
puck more than 60 degrees off his front, `JamSim.cpp:2818`; no event, no sound). A person meets that as a dead key. It is
thirdjam's rule and hokej's; the playtester counts it in step 5.

Step 2 exit: met (every object verb staged with its expected result, PASS on seed 1).

## Step 3: contact

`tests/bot_contact.gd`: a match at pro, the hand-limited player as a sharp hand, 4,800 frames; every hit on the ice by
anyone written as a frame timeline (wind-up, contact, knockdown, the figure's pelvis 0.1 m and 0.25 m down, the core's
get-up, the figure standing). Seeds 1-3, all PASS:

| run | hits (knockdowns) | check wind-up | down | figure starts down / is down, after the knockdown | stands, after the get-up |
|---|---|---|---|---|---|
| Arsenal seed 1 | 11 (6) | 7-8 f | 72-135 f | 1-19 / 5-21 f | 0 f |
| Arsenal seed 2 | 13 (8) | 3-8 f | 66-135 f | 3-20 / 5-21 f | 0 f |
| Arsenal seed 3 | 30 (12) | 1-12 f | 65-150 f | 1-20 / 3-21 f | 0 f |
| hokej seeds 1-3 | 19 (11), 18 (10), 15 (10) | 1-12 f | 60-150 f | 1-21 / 3-22 f | 0-1 f (one knockdown in seed 3 whose figure never dropped) |

The bands the test holds are the house game's: every knockdown on its contact's frame or the next; the figure starts down
within 22 f and is down within 25 f; it stands within 40 f of the core's get-up; 30-240 f on the ice; a wind-up at most
12 f; the human's right button answers within 1 f. The tricks' contact (the shotgun's knockdowns, the hip check's
knockdown and push, the shield's refused lift) is in step 2's scenes.

Honest note: up to 21 frames (0.35 s) between the core's knockdown and the figure visibly going down is a lot for a person.
It is the shared figure's (thirdjam's hit-stop holds the picture, then the fall take plays) and hokej's own; not changed
here (cores/rink/view is shared by the rink lanes).

Step 3 exit: met (timelines written and held by a test on three seeds, at the house game's parity).

## Gates at the step 3 landing (re-run 21:45 after the Director's lint finding)

- The Director's re-run found lint.fence red: `tests/bot_contact.gd` built its summary through a lambda called with
  `.call(` (5 calls on one line; reflection is outside the fence, N4). My first lint ran before that test existed. Fixed:
  a named function `_stat`. No reflection left (`lint.fence`: no fenced pattern in 58 scripts).
- `node devx/bin/tl.mjs check --tier fast`: PASS (arch 12/12, assets 4/4, cards 3/3, devx.test 230/230, foreman.typecheck clean).
- The pack, `tl.sh` verbs on the absolute path, seed 1, one at a time as the gate runs them: lint PASS; smoke PASS;
  invariants PASS (with the Director's `engine/boot/dungeons.json` row: a dungeon, p99 5.27 ms and p50 4.36 ms against
  8 ms; 167 nodes, 0 bodies); 16 of 16 manifest bots PASS, exit 0 each: bot_match_hand f4989a601403@5467,
  bot_first_match f703ec317ba8@4274, bot_skin, bot_toys, bot_gym c8c1dc455e37@1553, bot_obj_carry_pass, bot_obj_shot,
  bot_obj_shot_crease, bot_obj_boost, bot_trick_shotgun, bot_trick_hip, bot_trick_hip_plain, bot_trick_shield,
  bot_trick_shield_none, bot_trick_slow, bot_contact f537eabfc4e5@4381. bot_trick_shield twice: 5eced23c7d26 both times.
- The ladder cells (`tests/bot_ladder_<level>_<hand>.gd`, 15) stay out of the manifest (the Director's ruling); `tl ladder`
  runs them.
