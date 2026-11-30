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

## Step 4: bots and the hand ladder

The bots are thirdjam's own brain (the core's, unchanged): they pass, shoot, poke, lift, check and brace, and take the
boosts; they never hold a trick (thirdjam: "Bots never hold one", CARTRIDGE.md `game.abilities`), so the trick on F is the
person's edge, not a weapon used on him. Every level's bots play; a level is easier by their clumsiness (thirdjam's
DifficultyProfile: rookie skates at 0.85 of top, never lifts, checks only from 6 m/s, pokes 10 f late), never by absence.

### The hand-limited player (`tests/support/player.gd`, landed with step 4)

A person's hockey through the keys and the cursor only, every press through `TLHand` (idle presses nothing). Changes for
step 4, each because the first version could not win a match at pro with any hand:
- **Steering as a person steers**: W alone while the target is within 25 degrees of straight ahead, W and a side key up to
  80, a side key alone to 125, S beyond. The first version picked the nearest of eight ways every frame; because the lens
  turns with the skater, a held W+D walks him in a circle round his target (seen in the scenes of step 2).
- **The stick lift** (the left button without the puck) on a carrier within 1.9 m, as thirdjam's own hands defend (PLAY.md:
  the cross-check is the hand's main defence, 9 presses a minute); the body check only when closing at 4 m/s or more; the
  poke only on a carrier coming at him (the poke never works from behind, PLAY.md section 1).
- **Shots from up to 17 m** with a 16-30 frame wind-up (was 13 m, 12-24 frames).
- It counts, for step 5: shots that left his blade, and **shots let go with the puck that never left** (the facing rule).
Tried and thrown away (measured worse): shooting only when facing the net within 45 degrees, and passing only up the ice
with 3 m of room; with both, the regular hand at pro went from 5 of 10 to 0 of 10 (10 seeds, `.tl/a/pt_pn.txt`). Then
thirdjam's own per-class ranges (shoot from 14 / 20 / 26 m, pass when a mate is 8 / 5 / 3 m nearer the net): the newcomer
stayed at 0 of 10 at pro, the regular fell to 3 of 10 (`.tl/a/pt_pn2.txt`); thrown away too.

### The ladder through the pack's keys (`tools/ladder.sh`: the house pack copied to `.tl/ladder/`, a manifest naming the 15 cells, `tl ladder --seeds 10` there; the cells stay out of the house manifest)

Seeds 1-10 a cell, a whole match each (first to three; 10 minutes at most), 150 of 150 runs completed:

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 4 of 10 (40 %), 1.9 : 2.3 | **9 of 10 (90 %)**, 2.8 : 0.9 | 9 of 10, 2.9 : 0.7 | 10 of 10, 3.0 : 0.4 | 10 of 10, 3.0 : 0.0 |
| pro | 2 of 10 (20 %), 1.1 : 2.6 | 0 of 10, 0.5 : 3.0 | 5 of 10, 1.9 : 2.4 | 5 of 10, 2.0 : 1.9 | 8 of 10, 2.5 : 1.1 |
| all_star | 3 of 10 (30 %), 1.4 : 2.6 | 1 of 10, 0.4 : 2.9 | 3 of 10, 1.3 : 2.7 | 6 of 10, 2.4 : 1.8 | 9 of 10, 2.7 : 1.5 |

(95 % intervals at 10 seeds are about +-30 points: the order is the reading, not the third figure.) Matches last 4,100
frames (perfect, rookie) to 14,800 (newcomer, rookie). The same player on hokej: `.tl/a/ladder_hokej10.txt` (below when done).

What it says:
- **A newcomer wins at rookie** (9 of 10), and skill shows at every level: the perfect hand wins 100 / 80 / 90 %, the sharp
  hand 100 / 50 / 60, the newcomer 90 / 0 / 10.
- **The idle hand wins 40 % at rookie** because his four mates win it for him: thirdjam's and hokej's own rookie design
  (thirdjam's playtester table, PLAY.md: idle 60.5 % at rookie). Accepted by the Director (29 Nov, 22:10) and noted here.
- **Not met yet: the newcomer is below the idle hand at pro and all_star** (0 against 20 %, 10 against 30 %). A newcomer who
  plays gives the puck away more than a man who stands still: 68 passes in 10 matches at pro, 17 reached; 25 shots. Thirdjam's
  own novice class is above idle (34 against 15 % at pro). This is my player's newcomer as much as the game; it is the first
  thing step 5's playtester looks at.

### thirdjam's playtester on the same cartridge (the lab, 100 seeds a cell; `.tl/a/lad100_arsenal.txt`)

| level | idle | novice | regular | good |
|---|---|---|---|---|
| rookie | 60 % | 99 % | 100 % | 100 % |
| pro | 15 % | 34 % | 73 % | 83 % |
| all_star | 16 % | 29 % | 66 % | 70 % |
| thirdjam regular, pro (PLAY.md, 200 seeds) | 9.5 % | 24.5 % | 75.5 % | 76 % |

### The tricks by ablation (the lab, pro, 100 seeds a cell, thirdjam's hands; `.tl/a/abl_arsenal_pro.txt`)

| | novice | regular | good |
|---|---|---|---|
| Arsenal as shipped (four tricks from the boosts) | 34 % | 73 % | 83 % |
| without the shotgun (three tricks) | 31 % | 72 % | 73 % |
| no tricks (the boosts only) | 20 % | 58 % | 76 % |
| the trick is the hand's only verb (skating, the stick's aim and F; four tricks) | | 40 % | 54 % |
| the same, three tricks (no shotgun) | | 34 % | |
| the same, the shotgun as every boost's trick | | **73 %** | |

**The shotgun ruling.** The +27 points I reported came from a cartridge in which every boost hands out the shotgun: there
the shotgun alone wins as much as the whole hand (73 %): a verb that wins alone. In the game as thirdjam ships it, the trick
is one of four drawn at random, and the trick as the hand's only verb wins 40 % against the whole hand's 73: **no verb wins
alone in Arsenal as shipped.** Taking the shotgun out of the pool costs the regular hand nothing (73 to 72) and the good hand
10 points (83 to 73): it is the trick a better hand turns into wins, which is skill showing. So it stays on, as thirdjam
ships it; the shotgun-for-every-boost cut is the one that must never ship. (Kept as a data fact: `game.abilities` of
`data/arsenal.cartridge.json`, verbatim.)

### Step 4 exit
- Bots use every verb and answer it: thirdjam's brain, unchanged (the lab's ablation shows their play answering each of the
  person's verbs; bot_contact shows them hitting and being hit, 31-43 hits a match).
- The ladder spreads results at every level: met for the top (perfect 100 / 80 / 90, sharp 100 / 50 / 60) and at rookie;
  **not met at the bottom of pro and all_star** (newcomer below idle). Said plainly.
- Every figure above is quoted with its hand.

### Why the newcomer lost to the idle hand at pro and all_star (restart, 29-30 Nov, 23:16 on)

Read from the matches' own events (`tests/support/player.gd` now keeps a log of every carry of the human's: how it began,
where, how long, how it ended; `carries_log` in the result; `.tl/a/tools/carries.mjs` reads it). Pro, seeds 1-10, the
player as it stood at 22:49 (`.tl/a/pt_diag.json`), a match each, newcomer against idle:

| per match (pro, 10 seeds) | idle | newcomer |
|---|---|---|
| goals for : against | 1.1 : 2.6 | 0.6 : 2.9 |
| goals against a minute of play | 1.33 | 1.25 |
| the human's own losses of the puck a minute | 4.46 | 4.00 |
| mates' shots a match (a minute) | 2.8 (1.44) | 2.0 (0.86) |
| mates' passes to the human (caught) | 7.4 (2.2) | 9.7 (4.1) |

So the newcomer did not defend worse nor lose the puck more than the man standing still: **his team made less of the
puck going forward** (mates' shots a minute about half). Two causes, both the player's and not the game's:

1. **The won draw was thrown away.** The player held the left button from the faceoff countdown on (hokej's own hand taps
   it). The draw won, the button let go fired the shot from centre ice: seed 1's carries log, all three of its won draws:
   `faceoff, 42 m from the net, 18-21 frames, ended "shot" at 42-43 m` (a dump to the goalie). Now a 2-frame tap at the
   drop, as hokej's `bot_match_hand` does.
2. **His support spot was no outlet.** With a mate carrying, the old player skated to a point 9 m ahead of the carrier
   toward the net and 6 m aside: among the defenders between the carrier and the net. Now thirdjam's own support spot
   (`JamPlaytester.cpp`, `bMateCarries`): 12 m ahead of the carrier, 8 m off the middle on the far side of the ice. There
   the brain finds him open: its passes to him went from 9.0 to 17.5 a match (seeds 1-6), and the team's shots from 4.6 to 5.5.

Two more taken from thirdjam's novice with them: the newcomer never sprints (thirdjam's novice: `SprintPct 0`; a sprinting
carrier's puck rides at full reach, the shield is shorter), and the carrier's cursor sits where he skates, bent away from
the nearest rival inside the class's pressure distance (thirdjam's `Look`: 3 m newcomer, 4 regular, 5 sharper), not on the net.

Measured, newcomer at pro, seeds 1-6, a match each (`.tl/a/pt_diag.json`, `pt_c2`, `pt_S`, `pt_SP`):

| player | wins | goals for : against | shots: his + mates' | mates' passes to him (caught) |
|---|---|---|---|---|
| idle hand (the bar) | 2 of 6 | 1.5 : 2.3 | 0 + 3.7 | 6.3 (2.0) |
| newcomer as at 22:49 | 0 of 6 | 0.7 : 3.0 | 1.8 + 2.8 | 9.0 (4.0) |
| the tap, no sprint, the look | 0 of 6 | 0.3 : 3.0 | 1.3 + 1.2 | 7.2 (3.3) |
| **and thirdjam's support spot (kept)** | **2 of 6** | **1.7 : 2.7** | **2.8 + 2.7** | **17.5 (5.3)** |
| and thirdjam's novice pass rule on top (thrown away) | 0 of 6 | 0.0 : 3.0 | 0.8 + 0.0 | 6.7 (2.8) |

The support spot is the change that moves the figure. The novice pass rule (pass only to a mate 8 m nearer the net, open,
with the lane clear) starves the mates of the puck altogether (no mate shot in six matches) and is not kept. Every change
is in the test's player; the game itself (scripts, data, the core) is untouched by step 4.

editor-finding: a scripted (or LLM-made) hand's off-puck spot decides what its team does with the puck: thirdjam's
support spot (ahead, on the far side) doubles the passes the brain gives him; a spot among the defenders is no outlet.
editor-finding: one key doing two verbs back to back (the left button: the draw, then the shot) wants a tap from the
hand; a held press wins the draw and fires a shot from centre ice on release.

**The faceoff press, and what six seeds can and cannot tell.** A press inside the faceoff countdown loses the draw
(`JamSim.cpp` StepFaceoff: "early"). The newcomer's tap, decided on the countdown's last frame, lands after the drop
(TLHand's reaction, 14-23 frames); the perfect hand presses at once, inside the countdown. Deciding the tap on the drop
itself for every hand (arm V4) moved the perfect hand to 6 of 6 at pro and 4 of 6 at all_star, and the newcomer at rookie
from 6 of 6 to 1 of 6, with the same draws won (3.8 against 3.5 a match, seeds 1-6): the match plays out differently from
the first faceoff on (the core is deterministic and chaotic: any change re-deals every seed), so a 6-seed cell moves by
tens of points on a change that changes nothing a person would see. Kept: the newcomer, regular and sharp hands decide on
the countdown's last frame, the perfect hand on the drop. Arms at all_star (seeds 1-6; perfect / regular / newcomer):
the look and the support spot for the newcomer only, the others as before (V2) 3 / 2 / -, (V3, with the drop tap) 3 / 1 / 0;
for every hand with the drop tap (V4) 4 / 1 / 0; the old held press (V5) perfect 2 of 6. The newcomer passing only on an
open lane (N1): 0 of 6 at pro and at all_star; thrown away.

### The ladder again, the player as it lands (30 Nov, 01:30-02:02; `tools/ladder_rows.sh`: the 15 cells one governor slot each)

Seeds 1-6 a cell, a whole match each (first to three), 90 of 90 runs completed, 15 of 15 cells:

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 4 of 6 (67 %), 2.5 : 1.8 | **6 of 6**, 3.0 : 0.8 | 6 of 6, 3.0 : 0.8 | 6 of 6, 3.0 : 0.7 | 6 of 6, 3.0 : 0.0 |
| pro | 2 of 6 (33 %), 1.5 : 2.3 | **2 of 6**, 1.7 : 2.7 | 1 of 6, 1.2 : 2.7 | 4 of 6, 2.2 : 1.8 | 6 of 6, 3.0 : 0.3 |
| all_star | 2 of 6 (33 %), 1.3 : 2.5 | **0 of 6**, 0.2 : 3.0 | 1 of 6, 1.0 : 2.8 | 1 of 6, 1.8 : 2.8 | 4 of 6, 2.7 : 2.0 |

(95 % intervals at 6 seeds are about +-40 points; the rows newcomer..perfect reproduce the arms they came from frame for
frame: rookie newcomer 15,336 frames in both runs.) Matches last 3,700 frames (perfect, rookie) to 15,700 (regular, pro).

- **Met at rookie and pro:** the newcomer at or above the idle hand (100 against 67 %, 33 against 33 %; was 90 / 0 at 10 seeds).
- **Not met at all_star (open):** the newcomer 0 of 6 against idle's 2 of 6. Counted (seeds 1-6, the newcomer's side as it
  lands, `.tl/a/pt_Hn.json`): 15 carries a match, 7.3 of them taken (poke 3.3, body 2.3, check 0.8); 10.3 passes pressed
  under pressure, 1.3 reach a mate; 3 of his 89 carries in six matches end in a shot that left; mates' passes to him 10.8 a
  match. At all_star a defender takes the puck inside the newcomer's reaction and wind-up (14-23 frames plus 6-11), and
  the brain feeds him the puck (thirdjam's `mate.pass_to_human`, the human open) that four AI mates keep when he stands
  still. thirdjam's own novice is above idle at all_star (29 against 16 %, 100 seeds): its novice reads the lanes and lines
  up its shots, mine does not; the next try is its shot (from 14 m, lined up within 8 degrees) in the player, not the game.
- Skill shows at every level: perfect 100 / 100 / 67, sharp 100 / 67 / 17; regular sits below sharp at pro (17 against 67 %).
- Every figure is quoted with its hand; every change in step 4 is in `tests/support/player.gd` (the game is untouched).

### Step 4 exit
- Bots use every verb and answer it: thirdjam's brain, unchanged (as above).
- The ladder spreads results at every level (perfect against idle: +33, +67, +33 points). The newcomer at or above idle:
  met at rookie and pro, **not met at all_star** (reported open, with the counts above).

### Gates at the step 4 landing (30 Nov, 02:02-02:20; `tools/gates.sh`, one Godot a governor slot, seed 1)

- `node devx/bin/tl.mjs check --tier fast`: PASS (arch 12/12, assets 4/4, cards 3/3, devx.test 230/230, foreman.typecheck clean).
- The pack (`tl.sh` on the absolute path): lint PASS (59 scripts, no fenced pattern); smoke PASS; invariants PASS;
  16 of 16 manifest bots PASS (found 19 gate jobs, 19 completed):
  - PASS bot_contact f537eabfc4e5@4381 11 hits (6 knockdowns) in 4380 frames; check wind-up 7..8 (median 7, n 3) f; down 72..135 (median 135
  - PASS bot_first_match f703ec317ba8@4274 level rookie; 3973 frames, score 3:1 (over), carried 1436 frames, 35 shots, 143 checks/pokes, cor
  - PASS bot_gym c8c1dc455e37@1553 tempo ok; answers {"A":1,"Ctrl":1,"D":1,"E":1,"LMB":1,"RMB":1,"S":1,"Shift":1,"Space":1,"W":1}; defects {
  - PASS bot_match_hand f4989a601403@5467 5466 frames, score 3:0 (over), carried 1343 frames, 17 shots, 181 checks/pokes, core hash 6ffd988c
  - PASS bot_obj_boost a1022a0b2e00@601 boost taken at frame 198; a trick (shield) in his hands at frame 198; the plate: 'F: SHIELD  READY  
  - PASS bot_obj_carry_pass 156813a33614@421 the puck on his blade from frame 9, kept 191 of 191 frames, top 10.12 m/s (thirdjam's carrier 1
  - PASS bot_obj_shot eba1dbb86e00@421 held from frame 151, released 181; the shot left 1 f after the release at 51.6 m/s (thirdjam full cha
  - PASS bot_obj_shot_crease b417aa36a6b9@421 held from frame 151, released 181; the shot left 1 f after the release at 51.6 m/s (thirdjam f
  - PASS bot_skin bdf584561855@2 title ARSENAL HOCKEY; teams ["Blue", "Orange"] in ["#1D4ED8", "#E8651A"]; commentary builtin (415 lines); b
  - PASS bot_toys 5bdfb272935d@2401 zones 0 of 0, obstacles 0 of 0, pickups put down 24, taken 16, standing 8 (core 8) at frame 2400
  - PASS bot_trick_hip c2976f3cc1c1@301 k_f at frame 24 on skater 5, closing at 4.60 m/s; down 5 f after the press, up again after 135 f; mo
  - PASS bot_trick_hip_plain 0dc0d458115a@301  at frame 24 on skater 5, closing at 4.60 m/s; he stays up; moved 13.94 m
  - PASS bot_trick_shield 5eced23c7d26@421 F at frame 12, shield up 360 frames; in the 360 frames from frame 12: 0 checks and 1 lifts by ora
  - PASS bot_trick_shield_none 27fd371a7448@421 no trick (the control); in the 360 frames from frame 12: 0 checks and 1 lifts by orange (1 c
  - PASS bot_trick_shotgun 1579c0ca487b@241 F at frame 30; the shot left 1 f later at 53.5 m/s (1.5 x 35.7 = 53.6); knockdowns by the shotgu
  - PASS bot_trick_slow aca5b2daf3e5@361 F at 30, pass at 40; the puck slow (x0.50) from frame 44 for 119 frames; speed 2.77 -> 5.49 m/s on 
  - PASS invariants dc1b84ce8d02@3600 
  - PASS lint 
  - PASS smoke dc1b84ce8d02@3600 
- **A behaviour change in a test, named:** `tests/bot_contact.gd` (a sharp hand at pro, the contact timelines) read
  its hits from a match played by the hand-limited player. The step-4 player re-dealt that match: 3 knockdowns by frame
  4800, 4 in the whole match (the floor is 5; every timing bar held). The test now extends `tests/support/player_s3.gd`,
  the step-3 player frozen (git HEAD a1df8ac4): the timelines are the core's, not the player's. Its hash is the step-3
  landing's, f537eabfc4e5@4381 (11 hits, 6 knockdowns). No bar moved.
- `engine/packs/arsenal_hockey/scripts/main.gd` carries the old agent's step-5 refused-shot line (the hint slot says
  "NO SHOT: SKATE AT THE NET, THEN SHOOT" when the left button is let go with the puck and no shot leaves; presentation
  only, the hash untouched): green in smoke, invariants and the 16 bots above; its own test (`bot_first30`) is step 5's.

## Step 5: the match

### The mechanic matrix by ablation (30 Nov, 02:35-03:05)

The regular hand at pro through the keys, as the ladder's player (`tests/support/player.gd`), its `VERBS` cut: every verb;
each verb taken away; each verb alone (with skating); skating alone. 16 cells, seeds 1-4, a whole match each, 64 of 64
runs completed (`.tl/a/pt_abl.json`; the cells: `tools/ablation/bot_abl_*.gd.txt`, copied into a scratch pack, out of the manifest).

| cell (regular, pro) | wins | goals for : against | his shots that left | taken off him |
|---|---|---|---|---|
| all | 1 of 4 | 1.3 : 2.5 | 6.5 | 18.5 |
| no_sprint | 3 of 4 | 2.5 : 1.8 | 3.3 | 11.8 |
| only_sprint | 0 of 4 | 0.8 : 3.0 | 0.0 | 12.0 |
| no_shoot | 1 of 4 | 1.3 : 2.5 | 3.5 | 12.8 |
| only_shoot | 1 of 4 | 1.3 : 2.5 | 0.0 | 14.8 |
| no_pass | 1 of 4 | 2.0 : 2.3 | 4.8 | 16.0 |
| only_pass | 0 of 4 | 0.5 : 3.0 | 0.0 | 12.0 |
| no_check | 0 of 4 | 0.5 : 3.0 | 3.0 | 12.8 |
| only_check | 0 of 4 | 1.3 : 3.0 | 0.0 | 20.8 |
| no_lift | 0 of 4 | 0.5 : 3.0 | 0.5 | 9.8 |
| only_lift | 2 of 4 | 1.8 : 2.3 | 3.3 | 19.5 |
| no_poke | 1 of 4 | 1.0 : 2.8 | 4.5 | 11.8 |
| only_poke | 1 of 4 | 2.0 : 2.5 | 0.0 | 25.8 |
| no_trick | 0 of 4 | 0.5 : 3.0 | 3.0 | 13.3 |
| only_trick | 0 of 4 | 1.0 : 3.0 | 0.0 | 19.0 |
| none | 0 of 4 | 1.3 : 3.0 | 0.0 | 15.3 |

What 4 seeds can carry (a 95 % interval is about +-50 points): only the large gaps.
- **Skating alone wins nothing** (0 of 4, 1.3 : 3.0), and neither does the sprint alone or the pass alone: the verbs carry
  the game, the skating does not.
- **The sprint costs the regular hand** (without it 3 of 4, 2.5 : 1.8; with it 1 of 4, 1.3 : 2.5), as it cost the newcomer
  in step 4. thirdjam's sprinting carrier carries the puck at full reach with a shorter shield; my player sprints on any
  long chase. The next measurement, with more seeds.
- **Alone, the lift (2 of 4) and the poke (1 of 4, 2.0 : 2.5) do as well as the whole hand** (1 of 4), which sits low at
  pro (the ladder's regular: 1 of 6). At 4 seeds that is no finding; it says only that no verb is dead weight and none
  wins by itself by a margin these seeds could show. The tricks by ablation with thirdjam's own hands, 100 seeds (step 4,
  above), stay the firm reading for F.
- **The left button is two verbs, and a late press turns one into the other**: with the lift alone (no shooting at all)
  3.3 shots a match still left his blade. A lift tap decided on a carrier lands, after the hand's reaction, when the puck
  is on his own blade: there the left button shoots. A person meets the same (step 4 found it at the faceoff draw too).
- Not readable at 4 seeds: the order of shoot, pass, check, poke, trick taken away (0-1 of 4 each).

### The playtester's worst three (the newcomer hand, the player as landed; seeds 1-6 a level, `.tl/a/pt_rS`, `pt_S`, `pt_Hn`)

Read as a person meets them: the keys he presses and what answers.

1. **His shots do not leave.** At rookie he winds up 46 shots a match and 4.2 leave his blade; at pro 2.5 and 2.8, at
   all_star 4.0 and 1.5. Most are taken during the wind-up (the hand's reaction 14-23 frames plus 6-11 of wind-up);
   2.2 a match at rookie are let go with the puck on his stick and nothing leaves (thirdjam's facing rule: the puck more
   than 60 degrees off his front). The hint line says so ("NO SHOT: SKATE AT THE NET, THEN SHOOT", 35 times in six rookie
   matches). **The first 30 seconds at rookie (`bot_first30`, seed 1): first touch at 1.7 s, no shot of his own in 30 s,
   5 of 8 carries taken, the hint at 2.0 s; FAIL** against its own bar (a shot inside 30 s). The step-4 shot it passed on
   was the faceoff dump from centre ice that step 4 removed. **Not small.**
2. **Space is dead one press in four.** 140 of 501 poke presses at rookie (28 %; pro 185 of 640, all_star 99 of 398) show nothing:
   thirdjam's poke has a window and a cooldown (`TryPoke`: PokeWindowFrames + 6 frames before the next), and a press
   inside it is dropped without a sign. My player presses every fourth frame in reach, so the share is high; a person
   mashing Space meets the same silence. The answer would be presentation (the poke's ready cue), not the core.
3. **Shift answers up to 2 s late on an empty bar.** The sprint showed as late as 99 frames after Shift went down
   (rookie), 118 (all_star), and 195 presses in six rookie matches were let go before it showed: the stamina is spent
   (`StepSkater`: no sprint at Stamina 0). Against 31,404 presses that answered, and with the bar on the HUD: **small**.
And the open one from step 4: at all_star the newcomer's carries end taken (7.3 of 14.8 a match).

editor-finding: a key with a cooldown needs a visible not-ready state; a press dropped in silence reads as a dead key.
editor-finding: one button for two verbs (the left: lift without the puck, shot with it) turns a late press into the other
verb; the ablation counted 3.3 shots a match from a hand allowed only to lift.

### thirdjam's novice shot for the all_star newcomer (arm N2: open)

The newcomer as thirdjam's novice shoots: from 14 m (was 22), the button held up to 24 frames and let go once lined up
within 8 degrees after 12, skating at the aim while it winds up. Seeds 1-6 (`.tl/a/pt_N2.txt`): rookie 6 of 6 (3.0 : 0.5;
landed 6 of 6), pro **0 of 6** (0.5 : 3.0; landed 2 of 6), all_star 1 of 6 (0.8 : 2.8; landed 0 of 6). At pro he got 0.2
shots a match off: inside 14 m a newcomer rarely arrives with the puck. Not kept; **the all_star newcomer below idle stays open.**

### The 60 s clip (30 Nov, 03:15)

`clips/s5_round60_newcomer_rookie.mp4` (62 s, 960 px, crf 30, 8.8 MB; sheet `stills/s5_round60_sheet_10s.jpg`): the engine in
a real window (`tools/clipw.sh`, the movie writer, the shared window lock, through slot.sh), the landed player as a
newcomer hand through the keys at rookie, seed 1, from the opening faceoff. **Not a full round:** a newcomer's rookie match
lasts about 4 minutes (15,336 frames, the ladder); the clip is its first minute (1 : 1 at 60 s). What it shows: the
controls panel switching between WITHOUT THE PUCK and WITH THE PUCK, the hint line's NO SHOT at 50 s, and a boost pickup
drawn tall and pink right in front of the lens (frame 5 of the sheet) covering the play. The window run printed one script
error at quit (`kernel/runner/worker.gd:387`, the watchdog's lock at shutdown: the kernel's, after the last frame).

## Step 5 exit: not met
- Rules, win condition, HUD: a newcomer wins at rookie (6 of 6); the HUD names every key (the panel, the hint line).
- First 30 seconds: **FAIL** (no shot of his own inside 30 s at rookie, seed 1).
- Ablation: run (64 of 64), readable only in its large gaps at 4 seeds.
- Playtester's worst three: two are not small (shots that do not leave; Space silent one press in four).

## Step 5, round 2: the dead keys fixed in the game (30 Nov, 03:20 on; the Director's ruling)

**What the "46 wind-ups, 4.2 shots" really was.** The player counted a shot each time it decided one, and decided the next
on the frame the last hold ended: the left button never came up. Seed 1 of the first 30 s: one carry of 224 frames from
15 m to the crease with the button held throughout, no shot, taken by a check at 1 m. The player now lets the button up
for a person's beat after each hold (24 frames newcomer, 12 regular, 8 sharp, 4 perfect) and counts real presses with the
puck (`windups`): rookie newcomer seeds 1-3, 9-11 a match, 2-3 shots leave.

**The game (`scripts/main.gd`, before the core sees the keys; deterministic, the core untouched):**
1. **The poke buffer.** Space pressed while the poke is not ready (`PokeReadyFrame`, `PokeWindow`, `StickLockLeft`) is
   kept up to 8 frames and handed to the core as a new press on the first frame the poke is ready. Rookie newcomer seeds
   1-3: 6-8 presses a match kept, 2-5 fired, 0-4 expired; Space answers within 8-14 frames where it answered never.
2. **The shot's release wait.** The left button let go with the puck more than 60 degrees off his front (TryShoot's
   facing rule) or inside the shot's cooldown is held for him up to 12 frames while the puck comes round and the cooldown
   ends, then let go. Rookie seeds 1-3: 4-5 waits a match, 0-2 fired a shot, the rest ended by the puck lost or the wait out.
3. **The refusal said with its reason** on the hint line: "THE PUCK WAS BEHIND YOU - SKATE AT THE NET, THEN SHOOT",
   "TOO SOON AFTER THE LAST ONE", "THE PUCK WAS OFF YOUR STICK", "YOU LOST THE PUCK - PRESS AGAIN". A press that built no
   charge (the draw's tap, a lift) is no shot and says nothing: the old line said NO SHOT two seconds into every match after
   the faceoff tap (seen in the 60 s clip at 2 s and in `bot_first30`'s hints).
4. **The boost beacon lowered** (`scripts/rink_toys.gd`, the pack's own drawing: shape at 0.8 m, 0.5 m across, pedestal
   0.6 m; thirdjam 1.25 / 0.8 / 1.0): it stood tall between the lens and the skater. Presentation only.

**`bot_first30` joins the manifest.** Its "no refused shot" bar now reads the game's own count (`refused_shots`, from the
keys that reached the core) instead of the player's, which timed 20 frames from its intent to let go (the hand lets go
14-23 frames later; the release wait may hold 12 more). A behaviour change in a test, named. Rookie, seeds 1-3, after the
changes: first shot at 17.4, 17.0 and 2.2 s; refused 0, 0, 0.

**The rookie and pro rows again** (03:36-03:52, `tools/ladder_rows.sh ... 6 "rookie pro"`, one slot a cell, 60 of 60 runs):

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 4 of 6, 2.5 : 1.8 | 4 of 6, 2.7 : 1.0 (was 6 of 6) | 6 of 6, 3.0 : 0.5 | 6 of 6, 3.0 : 0.2 | 6 of 6, 3.0 : 0.0 |
| pro | 2 of 6, 1.5 : 2.3 | **0 of 6, 0.2 : 3.0** (was 2 of 6) | 4 of 6, 2.2 : 1.8 (was 1) | 2 of 6, 1.8 : 2.5 (was 4) | 4 of 6, 2.7 : 1.3 (was 6) |

The idle rows are frame for frame the earlier ones (no keys, so no assist: the game is the same game). Every pressing hand's
matches are re-dealt by the new keys. The newcomer at rookie stays at idle (4 of 6 each); **at pro he falls below idle
again (0 of 6 against 2 of 6): the step-4 target is no longer met at pro.** At 6 seeds this moves by tens of points on any
change (step 4's own lesson); it is reported, not explained. all_star was not re-run (the Director's scope).

**Gates (03:53-03:59; `tools/gates.sh`, seed 1, one Godot a slot):** `tl check --tier fast` PASS 5/5 (arch 12/12 after
the ablation cells in the lane folder were renamed `.gd.txt`: a `.gd` without a `.uid` there is an arch orphan; devx.test
230/230). The pack: lint PASS, smoke PASS (dc1b84ce8d02@3600), invariants PASS, 17 of 17 manifest bots PASS (20 of 20
jobs): bot_first30 801039dfc64b@1801 (first shot 17.4 s, 0 refused), bot_contact f537eabfc4e5@4381 (unchanged). Named
hash moves (the assists re-read the keys of every test that presses them): bot_match_hand f4989a601403@5467 to
01ab9c772fcd@9411 (3:1), bot_first_match f703ec317ba8@4274 to a422fd76535d@3976 (3:1), bot_toys 5bdfb272935d to
862c88a2c728 (pickups 23 down, 15 taken, 8 standing = the core's 8). Every other bot's hash is the step-4 landing's.
