G-plane REPORT: Biplane duel to hockey parity (night of 29-30 Nov 2026)
=====================================================================

Step reached: 5 (match), with two step-5 criteria NOT met (below). Steps 0-4 landed on main. Step 5 is landable now.
House game: engine/packs/biplane_duel/ (rebuilt tonight; the Create game v0.1.11 gave the look only).
Evidence: PROOF-G-plane.md (every figure, with the hand it was read through), STANDUP.md, ladder6_*.txt,
ablation6_*.txt, clips/, stills/, teardown/, tools/.

KEYS (on screen, always)
  ARROWS or W A S D  steer (UP climbs, DOWN dives, LEFT/RIGHT turn and bank)
  SPACE (hold)       guns, 12 rounds a second
  SHIFT (hold)       boost, +52 % speed for 3 s of energy
  CTRL (hold)        brake, to 2/3 speed
  Q                  barrel roll: 0.6 s, 9 m sideways, rounds pass through you in frames 3-26 (25 energy)
  E                  loop: 1.6 s, back on your heading (35 energy)
  1 2 3              the rival's level: ROOKIE, PRO, ACE (new match)
  R                  new match (SPACE too, after a match)

ACCEPTANCE, STEP BY STEP
 0 Teardown: MET. Create game played in a window with a newcomer's keys (stills/step0_create_newcomer_sheet.jpg):
   guns 29 frames late (a Souls wind-up), 0 damage either way in 30 s, the screen taught the harpoon, no turn-vs-speed,
   no energy, no stall, planes pressed together, camera swinging up to 244 deg/s. Decision: rebuild the flight law.
   Tempo map (16 rows, Camel / arcade reference, [estimate] marked) and verb list in PROOF.
 1 Gym: MET. bot_gym 21 rows, 2574 frames, 0 visual faults; every key answers in 1 frame.
 2 Object (the shot): MET. bot_shot: first hit f21, 12/12 at 60 m, 0 at 210 m, lead hits / no-lead misses, roll dodge.
 3 Contact: MET. bot_contact: hit, shot down (ground at f142), ram (never < 7.50 m, slide past), ground skid.
 4 Bots: MET (one PRO blemish). Final ladder (6 seeds, --par 2, wins of best-of-three; ladders H and I):
            idle  newcomer  regular  sharp  perfect
   ROOKIE   0/6   6/6       6/6      6/6    6/6
   PRO      0/6   3/6       6/6      6/6    5/6     <- perfect 5 < sharp 6 (one seed; intervals overlap)
   ACE      0/6   0/6       1/6      2/6    4/6
   Idle 0 everywhere; the newcomer wins ROOKIE; ACE sharp 2/6 (Director's 2-4), perfect above it.
   ROOKIE spreads by match length only (newcomer 10807 frames a match, regular 7817, sharp 5377).
 5 Match:
   rules + a win a newcomer reaches: MET (ROOKIE 6/6, PRO 3/6 through the newcomer hand).
   HUD + first 30 s: MET (round 1 opens with Vesper 70 m ahead, "put the cross on her and hold SPACE"; regular's first hit 2.5 s).
   Defensive verbs pay: MET in hull. bot_verbs (manifest): ACE 25 m on your tail, her hits in 5 s: none 34, roll 14,
     brake 21, loop 5. NOT MET as a reversal: she never flies into a braking or looping plane, so places never swap.
   Ablation, ACE x sharp (base 2/6): no guns 0, no loop 0, no boost 1, no roll 2, no brake 3;
     guns alone 1/6, loop / roll / boost / brake alone 0/6.
     -> guns, loop, boost carry wins; roll pays in hull not wins; brake does not pay this hand.
     -> "guns alone must not win": NOT MET (1 of 6, half the full hand's 2 of 6).
     At PRO x regular the matrix is saturated (base 6/6; guns alone 6/6): ablation6_E.txt.
   60 s clip: clips/step5_full_round_rookie_regular_60s.mp4 (window, regular hand at ROOKIE, a 68 s round to
     SHOT DOWN and YOU TAKE THE ROUND).
   Playtester's worst three: (1) ROOKIE barely shoots back (6 rounds in a 68 s round; after the fix 12-27 a match,
     6-8 hits: smaller, not gone); (2) your own plane big and side-on in hard turns, briefly covering her (camera pull);
     (3) fights are tight 10-30 m scrums. 2 and 3 are small; 1 is the next fix.
   Rookie x sharp rounds ~25 s: fine for ROOKIE (the newcomer's ROOKIE rounds run 60-90 s, the case it is for).

TEMPO (ours against the reference; full table in PROOF step 0)
  cruise 5.0 body lengths/s (Camel 8.9, arcade est 4-6); crossing 10 s (est 8-12); full turn 4.58 s (Camel est 8-10,
  arcade est 4-5); turn radius 3.2 lengths; stall/cruise 0.57 (Camel 0.42 est); climb pays g = 9.81 (stall after 2.7 s,
  46 m up a 60 deg pull); boost 1.52 x in 1.77 s; brake 0.67 x; bullet/plane 6.0 (Vickers 14.7; arcade est 4-6);
  time to kill with every round on 2.8 s (est 2-4); roll 0.6 s; loop 1.62 s; key answer 1 frame.

GATES (last run on this tree; a copy of the pack as the only gate root, through slot.sh)
  PASS packs [1/1] found 1, completed 1; verb runs 7 of 7 (lint, smoke, gym, shot, contact, verbs, invariants);
  tl check --tier fast PASS 5/5 (249 units). Steps 0-4 gated and landed by the Director (lint, smoke, invariants, gym,
  shot, contact, fast 5/5).

CHANGED FILES (since step 4 landed)
  engine/packs/biplane_duel/: data/tune.json (ROOKIE fire cone 25; ACE as landed), scripts/pilot.gd (tail cone per
  mind; break away inside 15 m; brake only when defending), scripts/main.gd (drill_tail 25 m), pack.json (+bot_verbs),
  tests/bot_verbs.gd (new), tests/support/hand_pilot.gd (defends 60/30 %), 10 ACE ablation cells (not in the manifest),
  README.md. Lane folder: PROOF, STANDUP, REPORT.txt, ladders, clip, sheet.
  Behaviour changes: the rival no longer flies along into you after a ram; the ACE no longer brakes to match a braking
  target; ROOKIE sprays. No test expectation was loosened; bot_verbs holds hits taken (the reversal is measured, not held,
  and reported not met).

FOR THE OWNER: play it with `tl play` on engine/packs/biplane_duel or from the dungeon row; start at ROOKIE (key 1).
  Watch whether ROOKIE feels like a fight and whether the camera's pull toward Vesper helps or hides her.

QUESTIONS FOR THE DIRECTOR
  - Is "pays in hull" enough for the roll and the brake, or must each move a win?
  - The ACE never takes the loop's or the brake's bait; should she (a chance per level), which would make the
    reversal real and the brake worth wins?

NEXT THREE
  1. ROOKIE fights back for real (bursts on the merge, a lazy chase that reaches your six) while the newcomer still wins.
  2. A reversal the ACE can fall for (she overshoots a brake or a loop with a level's chance); then the brake and the
     loop pay in wins, and guns alone drop to 0.
  3. The camera: a tighter tail view in hard turns (pull at most a third), and HUD text sized for 960 px windows.

editor-findings: (PROOF) a "flying duel" card must name the flight law's quantities first; a lesson teaches the winning
verb before any juice; a rival that never shoots is absent, not easy (measure her rounds fired per round).
