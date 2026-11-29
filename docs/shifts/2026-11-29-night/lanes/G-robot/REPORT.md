G-robot (Robot soccer) - lane report, night of 29-30 Nov 2026
Tree: .claude/worktrees/d29-robot (branch d29-robot). House game: engine/packs/robot_soccer/ (a cartridge on the rink core).
Evidence for every line: PROOF-G-robot.md beside this file.

STEP REACHED: 5 (the match): written, measured and filmed; landable. Steps 0-4 landed on main (last c9bc8efd).
Step 5's exit with one honest gap: the playtester's three worst things are not all small. The header lie and the hockey
words are fixed; the corner camera (rare: 0.3 % of frames in play) and the camera's turn rate (hockey parity) belong to
the rink core's camera, not this pack. And the 8-seed ablation finds two dead verbs (kick, tackle) for the regular hand.

ACCEPTANCE, step 5
- Rules and a win condition a newcomer hand can reach: MET. 3 v 3, 3:00, leader wins at the horn, a tie plays a golden
  goal. Newcomer hand at rookie wins 5 of 8 (8 seeds), 3 of 4 (4 seeds). The playtester film's match was won 4:3 in a
  golden goal.
- HUD and the first 30 s: MET after a fix: the header said ROUND 2, 3, 4 after goals and the MATCH card came back
  mid-match; now ROUND 1, GOLDEN GOAL at 0:00 (tests/bot_round.gd: main's HUD fails it, ours passes seeds 1-4).
- The mechanic matrix by ablation: WRITTEN at 8 seeds. No verb wins alone (best 1 of 8). Not every verb pays: kick and
  tackle cost nothing when taken away (kick: +0.25 goals better without). That is a design finding, not met parity.
- Playtester run through real keys in a window: DONE (rookie, newcomer TLHand pressing the declared keys, real renderer
  and HUD, filmed). Its worst three below; two fixed, one is the core camera.

PARITY TABLE
Tempo rows (gym, against Rocket League scaled to the 64 m pitch):
  T1 drive top 8.79 m/s (RL 8.81) | T2 10 % of field 85 f (83) | T1 40 % 217 f (214) | T3 boost/drive 1.63 (1.63)
  T4 boost tank 180 f (3.0 s) | T5 hard stop 21 f, 1.40 m (24 f, 1.78 m) | T11 turn 5.5 rad/s (5.5)
  coasting 1.33 m/s2 vs 3.3: NOT MET (core glide_drag limit)
  Goal tempo (s of match per goal, 8 seeds): newcomer at rookie 64, regular at pro 35, regular at rookie 39;
  RL about 50 [estimate].

Ladder (8 seeds a cell; wins, goal difference a match):
  level     idle         newcomer     regular      sharp        perfect
  rookie    0/8 -2.50    5/8 +0.50    6/8 +2.87    8/8 +7.00    8/8 +9.25
  pro       0/8 -4.50    0/8 -3.50    3/8 -0.25    6/8 +3.12    8/8 +6.50
  all-star  0/8 -5.12    0/8 -5.62    0/8 -5.12    2/8 -1.38    6/8 +1.50
  Spreads at every level. 28 cells found, 28 completed, 8 of 8 seeds each.

Ablation (pro bots, regular hand, 8 seeds; full hand 3/8, -0.25):
  verb     taken away          only this verb
  drive    0/8 -4.50           -
  boost    4/8 -1.12           0/8 -4.75
  kick     4/8 +0.25 (DEAD)    1/8 -4.12
  pass     2/8 -1.38           0/8 -3.50
  bump     2/8 -1.62           1/8 -2.00
  tackle   3/8 -0.25 (DEAD)    0/8 -4.50
  shove    2/8 -1.50           0/8 -3.62
  (At 4 seeds every loss read as costing goals; 8 seeds overturns that for kick and tackle.)

Playtester's worst three (window film, rookie, newcomer hand, seed 1):
  1. The header lied: ROUND 2/3/4 after goals, MATCH card mid-match, golden goal shown as "ROUND 4 0:00". FIXED, held
     by tests/bot_round.gd.
  2. The camera in the rounded corners and by the goal frame: it rises over him, the frame fills with grass or net,
     his robot cut by the bottom edge for about a second. Measured: off the screen 0.3 %, at the edge 0.4 % of frames
     in play. NOT FIXED: thirdjam's follow camera (scripts/cam.gd, ported line by line); a rink-core camera question.
  3. The camera turns fast: yaw p90 243 deg/s in the newcomer's window run. Hockey parity: same scripted hand headless,
     hokej 181 deg/s, robot soccer 174. NOT FIXED: the same camera as hockey.
  (and a fourth, small, FIXED: hockey words on screen, "Your backcheck arrives right after the buzzer": the skin now
  maps 14 more jargon words, bot_words holds them.)

CLIP: clips/step5_full_round_60s.mp4 (960x540, crf 30, 8.5 MB): the whole round at 4.2x (3:00, golden goal, YOU WIN 4:3).

KEYS: W A S D drive (camera-relative) | mouse aims the kicking foot | LMB with the ball kick (hold: harder, higher),
without it shove | RMB with the ball pass (hold: lob), without it bump (fast enough: knocks over) | Space tackle |
Shift boost (3 s tank) | Ctrl brake | wheel / E feint, spin | R new match. Play: tl play robot_soccer (rink core built).

GATES
  packs-step verbs for robot_soccer 13/13 PASS (lint, smoke, 10 bot tests incl. new bot_round, invariants)
  bot_match_visual: 0 defects in 13,212 frames x 6 robots
  tl check --tier fast: 5/5 PASS (devx.test 230/230)
  ladder: 28/28 cells x 8 seeds completed
  Every Godot run through slot.sh (k=1 for runs and films, k=2 for the ladder). Tier full not run (no kernel, kit, rig,
  style or seed change).

CHANGED FILES (step 5)
  engine/packs/robot_soccer/scripts/hud/cards.gd   a match on the clock is one round (no take, no mid-match card)
  engine/packs/robot_soccer/scripts/hud/hud.gd     GOLDEN GOAL in the header at 0:00 while play goes on
  engine/packs/robot_soccer/scripts/main.gd        exports where the camera looks (probe only, not hashed)
  engine/packs/robot_soccer/data/skin.json         14 more hockey words mapped
  engine/packs/robot_soccer/tests/bot_round.gd     new, in the manifest
  engine/packs/robot_soccer/tests/bot_words.gd     the longer hockey list
  engine/packs/robot_soccer/tests/bot_match_visual.gd   framing counts (him and the ball on the screen)
  engine/packs/robot_soccer/pack.json, README.md
  docs/shifts/2026-11-29-night/lanes/G-robot/: PROOF, STANDUP, REPORT.txt, ladder8.txt, clips/step5_full_round_60s.mp4,
  tools/ladder.sh (LADDER_COPY)
  Behaviour change: HUD and words only. The sim and its hashes are unchanged: the film's core hash at frame 14,875 is
  7149633baa8b8986 before and after the fix.

FOR THE OWNER: play it (tl play robot_soccer, or the dungeon). Watch for the corner camera and whether shooting feels
worth it against just driving the ball in. The clip first if short of time.

QUESTIONS FOR THE DIRECTOR
  1. The rink core's camera: in corners and by the goal frame it loses the human for about a second (0.3 % of play);
     its turn rate p90 is 174-181 deg/s in both hockey and robot soccer. A core-wide camera lane, or accept as parity?
  2. Dead kick: carrying the ball over the line scores as well as shooting. Make the defence answer a carrier (keeper
     and defenders challenge a dribble), or make the kick pay more? Either is a cartridge or rules-sidecar change here.

NEXT THREE
  1. Make the kick pay: count goals by kind (shot vs carried in) per hand, then tune the keeper/defender answer to a
     carrier in the cartridge until the no-kick cell costs goals at 8 seeds.
  2. Make the tackle pay (it wins the ball 22 of 74 tries in the scripted match; a clean tackle should win it more
     often, or cost the carrier more).
  3. Bring back the Create game's hammer and magnet as cartridge abilities on the plain game, switched by a data flag.
