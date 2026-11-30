# PROOF G-court: Half-court 3 v 3 to hockey parity (night of 29-30 Nov 2026)

Lane G-court, tree `.claude/worktrees/d29-court` (branch d29-court). House game: `engine/packs/half_court/`.

## Step 0: teardown

### 0.1 The game as a person meets it (v0.1.11, `n_court_taught`, Create)

How it was played:
- **In a window, through raw key events.** I ran `tl.sh play`'s worker in a real window, `--devices` = a newcomer's key
  stream, filmed by the engine's movie writer. The tool is `.tl/court/tools/winplay.sh`; the key stream is
  `.tl/court/tools/newcomer_v0111.devices.json`: 60 s, 70 key events.
  - The stream presses what the screen names (E, then C, Space, R) and the keys every game uses (W A S D, Space).
  - Reactions are 300 ms or more, and the presses come late.
  - Output: 0 script errors, 2782 input samples. The sheet is `stills/teardown_v0111_sheet.jpg`.
- **Headless, its own bots** (seed 1): newcomer hand, perfect hand, first minute, bot_play. I also added an idle probe of
  my own to a copy (`.tl/court/v0111/tests/bot_idle_probe.gd`). The original pack was never changed.

| Run (seed 1) | Result |
|---|---|
| idle (nobody at the keys) | lost 3-13 at the 300 s cap. 12 passes went to the idle player; 16 dead balls in 5 min (shot clock) |
| newcomer hand | won 22-15 in 16,972 frames, with only 47 presses in 4.7 min |
| perfect hand | won 21-4 in 10,093 frames, 54 presses |
| first minute | snag, make, swat, pickup and clear, all in 427 frames (the lesson script) |

**What stops a person from playing or winning** (worst first):
1. **The screen never names the keys that play the game.**
   - The words a newcomer meets are `HOLD E ON THE CHALK`, `C: ALLEY-OOP`, `SPACE: SWAT AS THEY RISE`,
     `CLEAR IT PAST THE ARC`, `TURBO` (no key given) and `R: REMATCH`.
   - Moving (W A S D), shooting (Space with the ball), passing (Q), dunking (F) and turbo (Shift) are never shown.
   - A person given only the screen cannot find the shot or the pass.
2. **Nine verbs on eight keys, four of which change meaning with possession.**
   - Space shoots or swats, E screens or pokes, F dunks or sky-blocks, C throws an alley-oop or calls for one.
   - The meaning that applies now is never shown.
3. **A key that does nothing.** Space with the ball while a clear is owed returns `false` in `start_verb`: no pose, no
   motion, only a hint line. That is a dead key in the first possession after every steal and rebound.
4. **Mates carry the game; the player is optional.** The newcomer hand won 22-15 with 47 presses in 4.7 minutes. The
   mates pass the ball into the idle player 12 times a match, and the shot clock then runs out (16 dead balls in 5 minutes).
5. **The opening waits on a lesson.**
   - The shot clock is frozen until E is held on "the chalk", for up to 480 frames.
   - The chalk is two 18 x 36 cm marks beside a rival. In the film I could not see them at all.
   - Three teaching layers stack on top of each other: the teach module, the crews lesson and the oop cue.
6. **Overlays cover the play.** A 1.4 m yellow orb, a ring and `C: ALLEY-OOP` written twice (mid-screen and the bottom
   line) sit over the players, about every 50 s (`f41.jpg`).
7. **Two brains, two rule sets.**
   - The 2 v 2 core (`core/ai.gd`) plays Mags, Pip and Crane; the 3 v 3 module (`crews/brain.gd`) plays Dex and Moss.
   - Each has its own gaps, waits and shot rules (`crews.json` overrides `ai`).
   - Players of one team do not behave alike.
8. **The figures are small and the camera is far.** At 1080 lines a figure is about 40 px tall from 19 m away and 8 m
   up. The dunk camera's cut to the rim is a jump cut (sheet frame 13).
9. **Visual defects by design.** `TLVfx.squash` runs on every key press (0.08-0.15) and at every contact, so the figure's
   limbs change length. The figure's x is shaken by `_vibrate` (the pose pops).
10. **The jump shot's timing has no cue.**
    - The best release is frames 15-21 of a 36-frame jump. Nothing on screen shows the apex.
    - A tap of 8 frames or less is a pump fake. A newcomer's Space taps (6-9 frames) are mostly fakes.
11. **The match ends on the clock, not on the score.** First to 21 in 300 s. Idle play scored 16 in 5 minutes, about one
    make every 21 s, so the cap decides.

**Decision at step 0: rebuild, keeping the look.**
- **Rebuilt:** one deterministic simulation the game owns (direction 8), built 3 v 3 from the start.
  - One brain for all five bots, with three levels that differ only in clumsiness.
  - A key legend always on screen, giving the meaning each key has now.
  - The NBA Jam verb set on three buttons, with no dead key.
  - FIBA 3x3 rules.
- **Kept from v0.1.11:** the viaduct court (`arena.json`, `arena_layout.json`, `venue.json`, the arena module), the
  broadcast camera and the basketball pose clips (`clips.json`).
- **Switched off (subtract before adding):** alley-oop, on fire, screens, the lessons, rotating matchups and comeback
  refill. They come back only on a plain game that stands.

### 0.2 The reference: FIBA 3x3 (rules, court, real tempo) and NBA Jam (verbs, windows, shove)

NBA Jam is 2 v 2 full court. Its verbs and windows are the arcade reference. The 3 v 3 half court, its rules and its
real tempo come from FIBA 3x3.

**Sources**
- [S1] FIBA 3x3 rules, summarised by [FIBA](https://www.fiba.basketball/en/news/simple-fast-entertaining-get-to-know-the-rules-of-fiba-3x3-basketball)
  and [about.fiba.basketball](https://about.fiba.basketball/en/our-sport/3x3-basketball): 10 min or 21 points, 1 point
  inside the arc and 2 outside.
- [S2] [Basketball Ireland 3x3 rules](https://ireland.basketball/uploads/ed/BI3x3Rules.pdf): court 15 x 11 m.
- [S3] FIBA 3x3 short rules (Romanian federation PDF): a 12 s shot clock. The 2016 summary on slideshare: the ball is
  taken behind the arc after a defensive rebound or a steal.
- [S4] Jump-shot release time from the catch: 0.54-0.62 s on average. Sources: the JSSM 3-pt study table (0.57-0.68 s
  by distance), the Spalding note (NBA average about 0.54-0.60 s) and PMC11677033.
- [S5] [NBA CourtOptix](https://www.nba.com/news/nba-courtoptix): a sprint end to end at 16.0 mph, which is 7.15 m/s.
- [S6] A 3-pt launch speed of about 18 mph (8.0 m/s), from
  [SCU, Kesten](https://www.scu.edu/illuminate/thought-leaders/phil-kesten/the-science-behind-the-warriors-3-point-shots.html).
  My own computation: at 50 degrees from 2.3 m, the flight to a 3.05 m rim takes about 1.1 s.
- [S7] NBA Jam verbs, from [segaretro TE](https://segaretro.org/T-81137),
  [needsomefun tips](https://www.needsomefun.net/15-nba-jam-1993-facts-gameplay-tips-and-game-controls/) and
  [trueachievements](https://www.trueachievements.com/game/NBA-Jam-Windows-Phone/walkthrough/2):
  - three buttons: turbo, pass/steal, shoot/jump;
  - release the shot at the top of the jump;
  - a jump without the ball blocks;
  - turbo powers speed, jumps and the shove;
  - the shove knocks a man down and can free the ball; there are no other fouls;
  - three straight baskets set a player on fire.

**The body unit.** A figure is 1.9 m (H). The court is 15 x 11 m, which is 7.9 x 5.8 H [S2]. The arc is 6.75 m = 3.6 H.

**Tempo map** (the player's units; [estimate] = not sourced):

| # | Ratio | Reference | How |
|---|---|---|---|
| T1 | Sprint speed | 7.15 m/s = 3.8 H/s [S5] | NBA tracking |
| T2 | Running (no turbo) against the sprint | 0.70 [estimate: a game jog of about 5 m/s] | |
| T3 | Arc to rim at a sprint, against a jump shot's press-to-release | 6.75 m / 7.15 = 0.94 s against 0.54-0.62 s: **1.6** [S4, S5] | a drive from the arc takes 1.6 shots' time |
| T4 | A shot's press-to-release, against a closing defender's 2 m at a sprint (from rest, at 22 m/s^2) | 0.58 s against 0.48 s: **1.2** [S4; the defender's figure is an estimate] | a close-out is a race the shooter barely loses at 2 m |
| T5 | A 2-pt (6.75 m) shot's flight, against a rebounder's run | 1.1 s [S6, computed]: a man moves about 5.5 m before it lands | a crash from the arc reaches the rim |
| T6 | A pass's flight over 5 m, against a defender's step into the lane | 0.45 s at 11 m/s [estimate] against 1.2 m in 0.4 s [estimate] | a lane farther than 1.2 m is safe |
| T7 | Shot clock, against arc-to-rim | 12 s [S3] : 0.94 s = **13** | |
| T8 | Jump: rise / air time | a block jump of 0.7 m and 0.76 s air time (2 sqrt(2h/g)) [estimate h]; a jump shot of 0.45 m and 0.6 s [estimate] | |
| T9 | A block's window: how long the rising ball is in a jumping defender's reach | 0.15-0.25 s [estimate] | NBA Jam: jump with the shooter [S7] |
| T10 | Match | first to 21 or 10 min [S1]; 1-pt and 2-pt baskets [S1] | street pick-up is to 11 [estimate] |

**Verb list** (cost / reward / window / answer):

| Verb | Key (ours) | Cost | Reward | Window | Answer |
|---|---|---|---|---|---|
| Move | W A S D | none | position | always | a faster or better-placed man |
| Turbo | Shift (held) | the bar (3 s, refills when rested) | +40 % speed, a higher jump, the shove | while the bar lasts | the empty bar; a defender who waits for it |
| Jump shot | Space with the ball, hold, release at the top | 0.5 s set, then the air (no move) | 1 point inside the arc, 2 outside; odds by distance, timing and contest | the release; perfect within 3 frames of the apex | a hand up (a jump), a close-out, a shove in the set |
| Layup / dunk | Space near the rim (dunk: with turbo, up to 4.2 m) | the run-up, the turbo | a near-sure basket | the take-off | a jump at the rim (the block), a body in the lane |
| Pump fake | a tap of Space (released within 6 frames) | 14 frames | a jumping defender is in the air and beaten | the jump | a defender who does not jump |
| Pass | Q with the ball | 5 frames of wind-up | the ball faster than a man (T6) | the flight | a hand in the lane (the interception) |
| Call for the ball | Q without the ball, on offence | none | your mate passes to you | - | a defender in the lane |
| Steal | Q without the ball, on defence | a whiff locks you for 22 frames | the ball | 7 frames | the ball on the far side (shielded), a moving carrier, a pass |
| Shove | Shift + Q | 30 % of the bar, a whiff locks you for 26 frames | a knockdown (42 + 24 frames) and a loose ball | 5 frames | distance, a pass before it lands, an empty bar |
| Block / rebound | Space without the ball | a jump; 0.8 s in the air | the shot or the ball | the 14 frames after the release; the loose ball in reach | a pump fake; a later release |

**Copy, change, drop:**
- **Copy:**
  - Jam's three buttons (shoot/jump, pass/steal, turbo) and its shove;
  - the release at the top of the jump;
  - FIBA 3x3's 1 and 2 points, 12 s shot clock, the clear past the arc after a defensive rebound or a steal, and the
    inbound under the rim after a basket.
- **Change:**
  - first to 11 or 4 minutes (street pick-up length) instead of 21 or 10 minutes;
  - a pump fake instead of a dead key when a shot is not allowed (not cleared yet).
- **Drop for now:** on fire, alley-oop, screens and goaltending.

editor-finding: the Create court game never showed the key that shoots or passes; a game's control legend (every verb
the player has, with the meaning a context key has now) should be a required HUD element the editor checks.
editor-finding: Create layered three tutorial systems (teach, crews lesson, oop cue) over one core; a later version
should replace an earlier one's teaching, never stack on it.
editor-finding: two brains ran players of the same team (core ai + crews brain); the editor should keep one brain per
game and add behaviour inside it.

## Step 1: the gym (exit met)

You are alone on the court under the game's broadcast camera, with no ball (the drill `drill_gym`). Every key goes
through `ctx.input`. The test is `engine/packs/half_court/tests/bot_gym_moves.gd`: PASS, 937 frames, hash
`f6350d90e0099db4`, the same hash twice (invariants).

| Row | Ours | Reference / target | Held |
|---|---|---|---|
| Running speed (W A S D) | 5.0 m/s = 2.6 H/s | T2: 0.70 of the sprint [estimate] → 5.0 | yes |
| Sprint (Shift) | 7.1 m/s = 3.7 H/s | T1: 7.15 m/s [S5] | yes (0.7 %) |
| Sprint / run | 0.70 | T2 0.70 [estimate] | yes |
| First motion after a key | 1 frame | at most 3 frames | yes |
| 0 → 90 % of the run | 11 frames (0.18 s) | at most 15 [estimate, arcade] | yes |
| Stop from the run | 8 frames, 0.33 m | at most 15 | yes |
| Reverse (+5 → -4.5 m/s) | 20 frames | at most 20 | yes |
| Quarter turn (face within 10 degrees) | 5 frames | at most 10 | yes |
| Turbo felt after Shift | 0 frames (the same frame) | at most 3 | yes |
| Taps of 3 / 6 / 12 frames | 0.05 / 0.20 / 0.81 m | grow with the tap | yes |
| Jump (Space without the ball) | 0.75 m high, 46 frames in the air (0.77 s); the pose answers on frame 0 | T8: 0.7 m, 0.76 s [estimate] | yes |
| Reach (Q) and shove (Shift+Q) | pose on frame 0; the shove lunges at 3 m/s | at most 3 | yes |
| Visual checks every frame | foot under the court 0, bodies through each other 0, bone scale 0, pop 0 | 0 | yes |

What it took (each was found by the visual checks, not by looking):
- **Feet under the court.**
  - The Create pose clips drop the hips 0.25-0.32 m while a leg stays nearly straight (`ball_steal`, `swat`,
    `shoulder_dip`), which put a sole 0.17 m under the court.
  - Fix: the view lifts the figure by the lowest sole while grounded. The lift lets go at 0.015 m a frame.
- **A pose that pops.**
  - The kernel biped's gait snaps the arms when it starts and stops: 0.2-0.43 m a frame of change in hand speed. The
    worst case was 0.87 when a turning figure fed it local velocities that jumped.
  - Fix: the figure is told its speed in its own frame, ramped at 9 m/s^2 (`GAIT_ACCEL`), and gets no gait under
    0.7 m/s (kept on down to 0.3 m/s).
  - Gym worst is now 0.37, and 0 in a whole match. The gate is 0.45 (`POP`, about 27 m/s of change in one frame).
- **Measured wrongly at first.** Bone attachments update a frame late in a headless run, so the limbs are now read
  straight from the skeleton (`view.gd _limbs`).

Kernel finding (not fixed here): the biped gait's footstep planner moves a sole up to 0.5-0.9 m a frame^2 at a stop.
- It is counted as `foot_snap` and reported, not gated: 3 in the gym, about 10 in a 4-minute match.
- The arm snap at a gait start and stop is the rig's own: a pack that feeds it raw velocity gets pops.

Film: `stills/gym_step1_sheet.jpg` is the gym played by its bot in a window. It was filmed before the camera moved
closer; the closer camera is in `stills/cam_step1.jpg`.

## Step 2: the ball (exit met)

The test is `tests/bot_ball_scenes.gd`: PASS, 9140 frames, hash `7d31094594e3db18`. Sixteen staged scenes come from
`sim.gd` DRILLS (who stands where, who holds the ball), played through the keys; the rival's part is scripted in
`brain.gd _drill`.

| Scene | Expected | Measured |
|---|---|---|
| Pick-up of a ball on the floor 2.5 m ahead | taken on the run | 27 frames |
| Carry and dribble, a second of running | ball within 0.6 m of the body; 2+ bounces a second | 0.44 m; 3 bounces |
| Jump shot from 6.4 m, released at the top (frame 30 after the press) | timing `perfect`, odds 0.50 x 1.25 | perfect, 7 of 12 made (odds 0.55); flight 61 frames = 1.02 s (T5 1.1 s for 6.75 m) |
| The same shot tapped (released at take-off) | timing `poor`, fewer makes | poor, 2 of 12 (odds 0.24) |
| Pass to a mate 4.5 m away | caught | 3 of 3; wind-up 5 frames + 17 frames of flight (11 m/s; T6) |
| Running layup | inside 2.4 m it is a layup | 6 of 6 layups, 6 made |
| Turbo dunk from 3.6 m | the dunk | 4 of 4, all made; take-off to slam 30 frames |
| Block, jumping with the shooter (4 frames after his press) | blocked | 8 of 8 |
| Block, jumping 22 frames before the shooter / 32 after | not blocked | 0 of 4 / 0 of 4 |
| The dunk rejected by a man at the rim who jumps on time | rejected | 4 of 4 |
| Steal at a still carrier facing you / turned away (shielding) | open more than shielded | 8 of 16 / 3 of 16 (odds 0.51 / 0.18) |
| Shove at a carrier | down and the ball loose | 2 of 2: down 47 frames, get-up 24, stripped |
| Rebound off the rim | taken | 4 of 4, in the air |
| Drive at speed into a set defender | the body-up: the carrier staggers | 2 of 2, 15 frames |

The block window was measured three ways:
- jump with the shooter: blocked;
- jump early: you come down before his release;
- jump late: the ball is gone over the hand.

Getting there:
- an early jump blocked 4 of 4 until the hand had to be at or above the ball (`block.under` 0);
- a dunker's flight was flung at 27 m/s by the body separation until the flight was stepped from its own path.

## Step 3: contact (exit met)

The test is `tests/bot_contact_timelines.gd`: PASS, 668 frames, hash `26ed9fcc1bb0934e`. The frames are counted from
the press; `*` marks a body in hit-stop. Both bodies answer every contact.

| Contact | Attacker | Victim |
|---|---|---|
| Shove (Shift+Q) | `shove 0-5` wind-up, `shove* 6-11` impact freeze, `shove 12-32` recovery, free at 33 | `down* 6-10` freeze, `down 11-52`, `getup 53-76`, free at 77 (1.3 s out of the play); pushed 1.3 m; the rig plays `fall_front` then `get_up_front`; a carrier drops the ball |
| Steal (Q) at an open ball | `steal 0-3` reach, `steal* 4-6` the take, free at 28 | `free* 4-5`: the ball is gone |
| Steal at a shielded ball (missed) | `steal 0-24`, free at 25 | unchanged (shielded) |
| Block | `crouch 24-27`, `jump 28-46`, `jump* 47-51`, lands at 80 | `air_shot* 47-51`, lands at 72 |
| Body-up (a drive into a set man) | carrier `stagger* 30-32`, `stagger 33-44` | `free* 30-32` |

Reaction against the reference: a shove's 1.3 s out of the play is a little less than a 3x3 possession's half
[estimate: NBA Jam's knockdown is about 1 s]. HOCKEY-BALANCE's ratio "seconds down against a possession" is the same
idea.

Film: `clips/contact_step3.mp4` (11 s, the five contacts) and `stills/contact_step3_sheet.jpg`.

## Step 4: bots and the hand ladder (exit met, 23:57)

**The brain** (`scripts/brain.gd`) is one brain for all five bots. Each bot:
- carries the ball and weighs its own shot (the game's own odds) against its best open pass;
- drives an open lane with turbo and dunks, or lays it up;
- takes the ball back past the arc after a change;
- turns the ball away from a closing defender (shielding);
- pump-fakes a defender in its face (10 / 25 / 40 % by level);
- on defence, guards its man between him and the rim, reaches and shoves at a carrier, jumps with a shot it sees
  (`react_f` late, `jump_err_f` wrong) and crashes the rebound.

**The levels differ only in clumsiness** (`data/tuning.json` levels):

| Level | Sees late (frames) | Re-plans every (frames) | Jump error (frames) | Release error (frames) | Guard gap (m) | Aim | Speed |
|---|---|---|---|---|---|---|---|
| ROOKIE | 26 | 24 | 12 | 10 | 1.9 | 0.9 | 0.85 |
| PRO | 14 | 15 | 7 | 6 | 1.4 | 0.95 | 1.0 |
| ALL-STAR | 8 | 9 | 3 | 3 | 1.25 | 1.05 | 1.0 |

(As of the step-4 exit. The person's two mates always play at PRO, NBA Jam's CPU partner; the level is the rivals'.)

Every verb is used by the bots in an autopilot match: `bot_match_auto` seed 1, 3.9 min, crew 11-10.
- 51 shots, 16 baskets, 19 passes;
- 3 steals, 3 shoves, 6 blocks, 1 dunk;
- 30 rebounds, 2 body-ups, 6 outs;
- 0 shot-clock violations.

**The pilot** (`tests/support/pilot.gd`) plays YOU through `TLHand`, reading only what a player sees. Ladder cells
`tests/bot_ladder_<level>_<hand>.gd` × 15; one cell is one match.

Ladder a (8 seeds, the first brain, mates at PRO, the old release):

| Level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| ROOKIE | 38 % | 86 % | 88 % | 100 % | 100 % |
| PRO | 13 % | 13 % | 0 % | 86 % | 100 % |
| ALL-STAR | 0 % | 0 % | 0 % | 0 % | 0 % |

What it showed:
- 9 seeds stopped on a script error: the dunk and the pass shared a data key. Fixed, and not counted as passes.
- ALL-STAR was a defensive lock, with 1-3 points for the human's side in 4 minutes.
- The regular hand let go of the shot by the clock, not by the jump, so it released early.
- Mates at PRO carried a ROOKIE match without the person.

Changes:
- mates play at the chosen level;
- the pilot releases when it sees the top of the jump coming (early by the lateness its hand adds);
- a softer contest (tight 0.55, near 0.8, air 0.7);
- ALL-STAR guards at 1.25 m.

Ladder b (PRO, 10 seeds each, all completed): idle 10 %, newcomer 10 %, regular 20 %, sharp 100 %, perfect 80 %. The
cliff between regular and sharp is the open problem of this step.

### The newcomer, read match by match (restart, 23:15-23:35)

Ladder c had the newcomer at 0 % on every level, with the mates at the chosen level. Ladder d (mates fixed at PRO) was
killed at 23:10 and is not a result. The pilot now keeps a diary of what a person meets (`tests/support/pilot.gd`
`diary`): first touch, seconds with the ball, the longest stretch without it, steals and blocks against him, every shot
of both sides with its odds and timing, every possession by how it began, offensive rebounds, and the time from a
possession to its first shot.

Seven matches through the newcomer hand, one at a time (code of 23:10: rookie aim 0.75, rookie release error 14 f):

| Match | Score (crew:rivals) | His shots / makes | With the ball | Longest dry | Crew FG | Rivals FG |
|---|---|---|---|---|---|---|
| ROOKIE s1 | 6:3 won | 7 / 1 | 36.7 s | 33.9 s | - | crane 0 of 15 |
| ROOKIE s2 | 9:1 won | 7 / 3 | 32.8 s | 53.2 s | - | 1 of 23 |
| ROOKIE s3 | 6:7 lost | 8 / 3 | 41.5 s | 47.1 s | - | 5 of 25 |
| ROOKIE s4 | 9:3 won | 3 / 2 | 26.1 s | 44.6 s | - | 2 of 20 |
| ROOKIE s5 | 11:4 won | 8 / 3 | 35.8 s | 28.7 s | 7 of 18 | 2 of 21 |
| PRO s1 | 4:11 lost (2:15) | 6 / 2 | 54.8 s | 25.7 s | 2 of 8 | 8 of 13 |
| PRO s3 | 4:11 lost (2:46) | 8 / 2 | 57.4 s | 18.6 s | 3 of 11 | 6 of 12 |

What he fails at, and why:
- **At ROOKIE he no longer fails: the rivals do.** Rookie rivals made 5-10 % of their shots: aim 0.75 times a release
  error of 14 frames (11 of 21 rival shots "poor" in s5). The level was easy by the rivals hardly scoring, a near-absence;
  matches of 10 points in 4 minutes.
- **At PRO the crew's offence was the person alone.** Every inbound goes to him; on top of that a mate who took a rebound
  passed it straight back to him while clearing, and the open-pass bonus fed him. His mates shot 1-3 times a match.
  He held the ball 40 % of the match (55 s of 135 s).
- **His possessions are slow.** From the possession to the first shot: crew 6-10 s (s3), rivals 1.6-3.6 s. The pilot
  took the ball back to ARC + 1.0 while his shot rule wants him inside ARC + 0.8: an extra walk every possession.
- **Without the ball** he waits 19-53 s at a stretch. His call is answered only when a mate has cleared; a mate clearing
  a rebound never heard it.

Changes:
- ROOKIE rivals: aim 0.9 (was 0.75), release error 10 f (was 14). They still see 26 f late (PRO 14) and run at 0.85.
- The mates play their own ball. The unconditional give-back while clearing is gone. A call is answered while clearing
  too, when the person stands past the arc.
- The pilot takes the ball back to ARC + 0.6.

Ladder e2 after the changes (`tools/ladder.sh e2 6 <rookie and pro cells> 3`, 6 seeds, all 60 runs completed; one
cell is one match through the named hand):

| Level | idle | newcomer | regular | sharp | perfect | goals for:against (newcomer) |
|---|---|---|---|---|---|---|
| ROOKIE | 0 % | 50 % (10..90) | 83 % | 100 % | 100 % | 9.17 : 8.83 |
| PRO | 0 % | 17 % (0..46) | 33 % | 67 % | 100 % | 5.17 : 10.00 |

The rows rise with the hand at both levels, perfect >= sharp, idle 0. A ROOKIE match through the newcomer hand now
scores 18 points in 3.5 minutes (ladder c: 17.5, with the rivals ahead 11.6 : 5.9).

**Ladder f: the exit** (`tools/ladder.sh f 10 "" 3` through `slot.sh 3`; 15 cells x 10 seeds, 150 of 150 completed;
each figure is wins through the named hand, a 95 % interval in brackets):

| Level | idle | newcomer | regular | sharp | perfect | goals for:against (newcomer) |
|---|---|---|---|---|---|---|
| ROOKIE | 0 % | 60 % (30..90) | 80 % | 100 % | 100 % | 9.50 : 8.50 |
| PRO | 0 % | 10 % (0..29) | 40 % | 60 % | 100 % | 4.60 : 10.60 |
| ALL-STAR | 0 % | 0 % | 0 % | 30 % | 30 % | 1.70 : 11.20 |

- Each row rises with the hand; perfect >= sharp at every level; idle 0 everywhere. The idle person's crew loses with two
  PRO mates: the mates do not carry him.
- A newcomer wins at ROOKIE 60 % of the time. ROOKIE is easy by the rivals' clumsiness: they see 26 f late, aim 0.9,
  release ±10 f, run at 0.85. They still shoot, steal and block; they are not absent.
- Still weak: ALL-STAR is a grind. The perfect hand scores 3.8 points in 4 minutes there, against 6.3. That is the
  first thing to open in step 5.

**A visual defect the new play found** (packs gate, `bot_match_auto` seed 1): a hand pop of 0.51 m and 9 sole snaps,
all in passes.
- Mags slowed through 0.8 m/s in the middle of a pass. An upper-body clip takes its legs from the gait above that speed
  and its own below it, and the rig switches them in one frame.
- Fix (`scripts/view.gd`, drawing only): while a pass or call clip plays, the speed told to the gait stays on the side
  of 0.8 m/s it was on when the clip began.
- After: pop 0, foot_snap 1 (the gait's own footstep, reported, not gated).

**Gates** (23:56):
- Packs gate on the house game alone: PASS [1/1], verb runs 9 of 9. That is lint, smoke, the 6 bot tests and the
  invariants, p50 0.430 ms.
- Main counts 24 runs, because main's manifest still names the 15 ladder cells. They are out of the house manifest by
  the Director's rule (22:20); `tools/ladder.sh` runs them on a snapshot. That is the only reason the count is lower.
- Fast tier: PASS 5/5 (arch 12/12, assets 4/4, cards 3/3, devx.test 230/230, foreman.typecheck).
- Playtester (`bot_playtest_newcomer`, PRO, seed 1). Worst three: 2 balls taken from me; 25.7 s longest without the
  ball (was 28.0 at 22:20); 1.2 s on the floor.

### Fixes found on the way to the landing (step 3 landing package)
- **The camera at the start.** In a window, the first possession starts at the top of the court (z 8.9) and you stood
  under the lower edge of the picture (`stills/match_preview_sheet_before_camfix.jpg`). The broadcast camera now
  slides in depth after the deeper of you and the ball (`camera.keep_z` 6.0, at most 3.5 m), keeping its angle. After:
  `stills/match_start_f60.jpg` shows all six figures, you in your ring with the ball, the legend and both clocks. The
  shot clock reads `--` when nobody holds the ball.
- **Frame budget.** The packs gate on the house game alone failed only `invariants.many_budget`, with a p50 of 1.37 ms
  against 1.0 (the machine at 100 % CPU).
  - Profile by ablation (four copies run at once under the same load): everything 1.20 ms; no bots 1.15; no arena or
    HUD 1.17; no rig ticks 0.61. The kernel rigs' pose is half the frame.
  - The pose, the foot lift and the visual checks are drawing and test instruments. They now run in a window or under a
    bot (`view.measure`), never in a headless run with no bot.
  - After: p50 0.630 ms, p99 2.14 ms. Determinism held.

## Step 5: match (exit evidence below, 03:05)

### 5.1 The ALL-STAR lock (00:10-00:40)

Ladder f had the perfect hand scoring 3.8 points in 4 minutes at ALL-STAR. Three matches were read through the
diary, with the code that landed as step 4:

| Match | Score | His shots | Blocked | Rivals' shots |
|---|---|---|---|---|
| ALL-STAR perfect s1 | 2:4 | 27 | 25 (Crane, his man) | 4 |
| ALL-STAR perfect s2 | 10:8 | 21 | 13 | 18 |
| ALL-STAR regular s1 | 3:10 | 17 | 13 | 12 |

The causes:
- **Every jump shot was blocked.** The new diary column (the nearest rival at the release) read 1.35-1.48 m. A
  defender a step off swatted every jumper.
  - A larger jump error did not change it: 20 blocks at ±5 and at ±7 frames.
  - The geometry did. The ball rises past a guard who stands on the shooter-rim line. At `reach_xz` 0.6-0.7 the
    blocks went to 0, but the staged on-time block (1.1 m) failed too. That knob is a cliff.
- **The guard tracked the carrier frame-perfect at 1.4 m**, as fast as he is. The carrier runs at 0.92 of a free
  runner, so he could never beat his man.
- **The pilot had a dead zone.** No shot unless he was open past 1.7 m, and no pass unless the guard was inside 1.4 m.
  Against a guard at 1.4-1.5 m he drifted away to 11.6 m and the shot clock made him shoot from there (13 of 27 shots
  in s1).

What was tried, and what was kept. Each variant ran one row per k=1 job, 6 seeds unless marked; win % through
idle / newcomer / regular / sharp / perfect:

| Variant | ROOKIE | PRO | ALL-STAR | Verdict |
|---|---|---|---|---|
| step 4 as landed (ladder f, 10 seeds) | 0/60/80/100/100 | 0/10/40/60/100 | 0/0/0/30/30, perfect 3.8:6.3 | the lock |
| g: block only within 1.25 m + guard lag 14/10/8 f + pilot passes inside 1.7 m and steps past the guard | 0/33/0/50/100 | 0/17/17/0/100 | 0/0/0/0/50 | the pilot change halved his shots: rejected |
| A (4 seeds): g's game + pilot shoots past 1.3 m, passes inside | -/50/75/-/- | -/-/0/0/- | -/-/-/25/25 | rejected |
| B (4 seeds): A without the first step | -/0/0/-/- | - | -/-/-/0/25 | rejected |
| E: step-4 pilot, block within 1.25 m, guard lag 10/6/4 | 0/33/50/83/100 | 0/0/17/50/83 | 0/0/0/17/0 | the crew lost its own blocks too: rejected |
| **F (kept)**: step-4 pilot and brain; a block's chance falls from 1 at 1.1 m to 0 at 1.6 m from the shooter, drawn once per shot and defender | 0/67/33/100/100 | 0/17/17/67/100 | 0/0/0/33/17, perfect 5.0:9.0 | kept |
| G: F + A's pilot | 0/17/83/67/83 | - | 0/0/0/0/33 | rejected |

The kept change (`scripts/sim_ball.gd` `_block_check`, `data/tuning.json` `block.sure_m` 1.1, `block.none_m` 1.6):
- A hand in the shooter's face swats the ball as before. The staged on-time block stands at 1.1 m and is still sure.
- A hand a step off gets a fingertip at best. At 1.4 m the chance is 40 %, drawn once per shot and defender.
- The guard lag and every pilot change are gone (subtract before adding).

What it gives at ALL-STAR:
- Blocks on the perfect hand: 25 -> 2 a match.
- His shots get through, and the match scores about 14 points instead of 10.
- The lock is opened in part, not in full: perfect 17 % and sharp 33 % over 6 seeds. Perfect is below sharp there
  (1 and 2 wins of 6, inside the noise).

Still open: the rivals out-rebound the crew on their own misses (14-17 offensive rebounds at ALL-STAR).

### 5.2 The ladder now (vF = the tree; 6 seeds a cell, 90 of 90 completed; wins through the named hand)

| Level | idle | newcomer | regular | sharp | perfect | goals for:against (perfect) |
|---|---|---|---|---|---|---|
| ROOKIE | 0 % | 67 % (29..100) | 33 % | 100 % | 100 % | 11.83 : 4.33 |
| PRO | 0 % | 17 % | 17 % | 67 % | 100 % | 10.83 : 6.17 |
| ALL-STAR | 0 % | 0 % | 0 % | 33 % | 17 % | 5.00 : 9.00 |

- A newcomer can reach the win: 67 % at ROOKIE.
- Idle is 0 at every level.
- Not monotone in two places, both inside the noise of 6 seeds:
  - ROOKIE regular (2 of 6) sits below newcomer (4 of 6). At 10 seeds in ladder f it was 80 %.
  - ALL-STAR perfect (1 of 6) sits below sharp (2 of 6).
- ALL-STAR is no longer a lock (blocks on him 25 -> 2 a match), but it is still hard and low-scoring: about 14 points in
  4 minutes for the perfect hand. Read the PRO regular figure against the matrix below.

### 5.3 The mechanic matrix by ablation (PRO, regular hand, 6 seeds a cell, 90 of 90 completed)

`tools/matrix.sh` (cells renamed `no<verb>` / `only<verb>`: the manifest schema allows no dash). Moving is always there.

| Cell | Wins | Goals for:against | His shots |
|---|---|---|---|
| full | 17 % | 7.17 : 10.67 | 49 |
| without shoot | 0 % | 1.67 : 9.00 | 0 |
| without pass | 67 % | 10.17 : 8.67 | 61 |
| without call | 67 % | 9.17 : 8.33 | 57 |
| without shove | 50 % | 8.33 : 8.67 | 46 |
| without turbo | 50 % | 8.50 : 8.50 | 45 |
| without jump | 17 % | 8.33 : 11.17 | 47 |
| without steal | 17 % | 7.17 : 9.33 | 46 |
| without dunk | 17 % | 7.17 : 10.67 | 49 (identical to full) |
| shoot only | 17 % | 9.33 : 10.83 | 58 |
| pass / steal / shove / jump / dunk only | 0 % | 1.0-2.2 : 8.2-9.8 | 0 |

What it says:
- **Shooting is the game.** Without it the hand scores 1.7 points; shooting alone matches the full hand.
- **The pass and the call cost the regular hand.** Without either, he wins 67 % instead of 17 %. When he passes or calls,
  the ball goes away from his shot and comes back late. The mates do not convert it: at PRO they shoot 1-3 times a
  match.
  - This is the strongest step-5 finding.
  - Next: a mate who receives with an open look should shoot it, not give it back.
- **Shove and turbo cost him too** (50 % without each). A shove spends 30 % of the bar. Why turbo costs him is not
  measured yet.
- **The dunk is a dead verb for the regular hand.** The cell without it has numbers identical to full. The
  pilot's dunk rule (turbo, under 4 m, an open lane) never fires at PRO.
  - editor-finding: a verb that a measured hand never reaches needs its own approach route, not just a key.
- Jump and steal: no effect at 6 seeds.

### 5.4 The playtester (newcomer hand at PRO, the keys the screen names; 3 seeds)

| Seed | Score | Worst three | First touch / first shot / first score |
|---|---|---|---|
| 1 | 2:11 | longest without the ball 25.7 s; balls taken from me 1; on the floor 1.2 s | 0.0 / 10.2 / 11.5 s |
| 2 | 3:12 | balls taken from me 2; on the floor 1.2 s; soles snapping 2 | 0.0 / 5.8 / 21.8 s |
| 3 | 8:12 | longest without the ball 20.3 s; dead keys 0; balls taken 0 | 0.0 / 6.0 / 25.5 s |

- The worst three are small. Time without the ball stays under 26 s in every seed (the 30 s line holds). There are no
  dead keys, at most 2 balls lost a match, and 1.2 s on the floor.
- What a newcomer would really feel is losing. At PRO the newcomer wins 17 %, which is the level's job, and ROOKIE is
  there for him.

### 5.5 The 60 s clip
- `clips/round_60s_step5.mp4`: 60.07 s, 960 x 540, newcomer hand at PRO, seed 3, from the first frame, in a window
  through the movie writer, 0 script errors.
- `clips/round_60s_step5_sheet.jpg`: a still every 2 s for the first 24 s. It shows the legend changing with the
  situation (shoot / call / block keys), the shot clock, both scores and the camera keeping all six figures.

### 5.6 Gates (03:03)
- Packs gate on the house game alone (slot.sh 1): PASS [1/1], verb runs 9 of 9.
  - The block drills' state hashes are unchanged (`bot_ball_scenes` ce40fa64…): the on-time block at 1.1 m is still
    sure.
  - `bot_match_auto` b65ca938… is unchanged.
- Fast tier: PASS 5/5 (arch 12/12, assets 4/4, cards 3/3, devx.test 230/230, foreman.typecheck).

### 5.7 Round 6 (03:14-04:10): measured, not landed

Catch-and-shoot, a reachable dunk and a sim fix (on offence Q without the ball is always the call) were measured: matrix full 17 -> 33 %, without pass 67 -> 50, without call 67 -> 100, without dunk now differs from full (the dunk fires). The sharp hand lost one win of 6 at PRO and ALL-STAR, so by the Director's rule nothing landed. Full figures and causes: REPORT.txt, addendum.
