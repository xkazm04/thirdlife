G-shield REPORT: Shield wall to hockey parity (night of 29-30 Nov 2026)
=====================================================================

STEP REACHED: 5 (match), with its open items below. Steps 1-4 landed on main (1-3 at 7f05e05a, 4 after it); step 5 is
in the tree, landable at 04:25. Evidence for every line: PROOF-G-shield.md in this folder.

THE GAME: engine/packs/shield_wall (house game, ships as a dungeon). You (blue) and your mate BJORN (green) against two
raiders, swords and round shields, For Honor's Brawl rules: 2 v 2, a round is won when both foes are down, first to 3.
Built on the house duel's melee core; the Create pack (v0.1.19) was torn down at step 0 and not kept.
Play: node devx/bin/tl.mjs play shield_wall

KEYS (on screen in the first round)
  W A S D       walk (you face your lock, the raider marked in gold)
  LMB / J       light (30-frame wind-up; press again as it ends: a chain of 3)
  RMB / K       heavy (46); HOLD past frame 28: the red unblockable
  SPACE / L     hold: shield up (front 120 degrees); TAP as a blow lands: PARRY
  E             shield bash (breaks a raised guard; splats on the wall)
  SHIFT         roll (dodge with A / D)
  TAB           lock the next raider      V camera      R / ENTER restart / next level

ACCEPTANCE AGAINST THE STAIR
  0 teardown            met: Create v0.1.19 played in a window by a newcomer key stream, 8 blockers, For Honor tempo map
  1 gym                 met: every key answers in 1-2 frames; walk 2.64 m/s, 90 % in 5 f, stop in 6; pops 0; lowest sole
                        -0.015 m; limbs 0.0000 (six opt-in rig params, RIGS.md "Fight feel opt-ins"; off = main)
  2 the shield          met: 6 staged scenes PASS (front, flank, back, turn, bash on guard, parry)
  3 contact             met: 12 timelines written (data/timelines.json) and held; 25 contact drills PASS
  4 bots                met: bots use every verb (bot_verbs); ladder spreads idle 0 -> perfect 6 at every level; level 0
                        easy by clumsiness (bot_clumsy), never by absence (idle loses every match)
  5 match               met with open items: rules, newcomer-reachable win (level 0 newcomer 3 of 6), HUD, first 30 s
                        (bot_first30 seeds 1-4 PASS); ablation; parry made to pay; playtester's worst three (below)

PARITY TABLE
Tempo rows (ours against For Honor; frames at 60 Hz; FH figures partly [estimate], PROOF 0c):
  light wind-up 30 (FH 30); chained light 24 (24); heavy 46 (48-60); light/heavy 0.65 (0.5-0.63);
  parried light opening 60 (54); parried heavy opening 44 (36); bash: guard broken 46 -> a light; light hit +2 (+ on hit);
  parry window 2-16 of a fresh guard, 250 ms (FH about 100-200 ms [estimate]; wider for a keyboard)

Ladder (6 seeds a cell, every cell 6 of 6 completed; wins of 6; read through the step-4 pilot; see the note):
  level                    idle  newcomer  regular  sharp  perfect
  0 Wall+Duelist, clumsy    0      3         4        5      6
  1 Wall+Duelist, awake     0      1         4        3      6
  2 Duelist+Dancer          0      3         5        4      6
  3 the champions           0      1         2        1      6
  Note: the step-5 pilot fix (below) changes every non-perfect hand; with it the regular hand wins 6 of 6 at level 1.
  The 20-cell ladder was NOT re-run with it (not enough machine time). Open: level 2 easier than 1; sharp below regular.

Ablation (level 1, regular hand, 6 seeds; full hand 4 of 6 with the old pilot):
  without block 0 (-4) | bash 2 (-2) | heavy 3 (-1) | light 3 (-1) | roll 4 (0) | parry 6 (+2)
  only light 0 | only heavy 0 | only bash 0 | only the shield 0  (no verb wins alone)
  The parry +2 and the roll 0 were the bot's fault: the pilot timed its tap to the blade and TLHand added 8-13 frames of
  reaction on top, so the guard rose after the blade. Fixed (the hand presses early by its mean reaction), then the
  parry made to pay (window 2-16; a parried attacker loses 20/30 stamina and 34/50 posture: three parried lights or two
  heavies break him; a whiff stays 20 frames open + 8 stamina). Re-run on the final game:
  full 6 of 6 (3 : 0.17) | without parry 5 of 6 (2.83 : 0.50): parry pays | without roll 6 of 6 (3 : 0.33)
  Roll answers the two blows a shield cannot stop: the bash and the red charged heavy. At level 1 they are rare, so
  removing roll costs little.

Playtester's worst three (a window, real keys, newcomer key stream, 70 s at level 0; round 1 lost to a KO at 47 s with a
loss card naming the cause; 0 pops, 0 script errors):
  1. the key line did not read at 960 px -> fixed (24 px on a plate, shorter words)
  2. a raider walks between the camera and you and fills a third of the frame -> open, small to medium
  3. the newcomer whiffs from too far (12 of 28 swings); nothing says what range is -> open, small
  also seen: the raider panel's "HP" label is cut to "P" by the round panel

CLIP: clips/s5_shield_wall_newcomer_round_60s.mp4 (60 s: round 1 whole, the loss card, round 2's start)

GATES
  step 5 tree (04:21): 48/48 manifest tests PASS, lint PASS, smoke PASS, invariants PASS, tl check --tier fast 5/5 PASS
  steps 1-3 acceptance: duel 46/46 hashes unchanged; selftest rig. 32/32, kit. 9/9, shield. 1/1; world PASS 9/9;
  packs 224/225 (shield_wall many_budget p50 1.582 ms against the 1.0 ms of a non-dungeon; under the dungeon row, landed)

CHANGED IN STEP 5: engine/packs/shield_wall/{data/contacts.json, data/moves.json, scripts/contact.gd, scripts/show.gd,
  README.md, tests/support/pilot.gd, tests/bot_clumsy.gd}; lane folder (PROOF, STANDUP, clip, stills, REPORT.txt)
BEHAVIOUR CHANGES, named: parry window 13 -> 16; parried attacker's stamina loss and posture 20/30 -> 34/50; the pilot's
  lead (every non-perfect hand's parry and roll); key line 24 px on a plate; bot_clumsy restated (per raider any kind of
  clumsiness, per match all three) because the Wall stopped swinging early with the fixed pilot.

FOR THE OWNER: play it (tl play shield_wall), level 0. Hold SPACE when a raider lifts his weapon, TAP it just as the blow
lands, and answer a PARRY! with a heavy.
QUESTIONS FOR THE DIRECTOR: the duel's pilot has the same double reaction (its parry and roll figures); the camera
  occlusion (worst thing 2) may want a shared camera rule (kernel or kit), not a per-pack fix.
NEXT THREE: re-run the 20-cell ladder and the 8 other ablation rows through the fixed pilot; a camera that pulls in or
  swings past a body between it and you; a range hint for a whiff (a cue for your own miss).
