G-kart REPORT (night of 29-30 Nov 2026): Bumper-kart football to hockey parity
House game: engine/packs/bumper_kart_football/ (rebuilt on Rocket League's car, ball and arena law). Evidence: PROOF-G-kart.md.

STEP REACHED
Steps 0-4 landed (d8129427, c166bf7f). Step 5 is landable with open items, so it is NOT fully met:
 - first 30 s: met (the newcomer's first touch at rookie went from 33 s to 2.6 s, median of 6)
 - mechanic matrix: partly met (boost no longer wins alone; the plain drive contests the ball; the flip shows no effect: open)
 - a playtester run whose worst three are small: not met (the worst three are listed below, and none is fixed)
 - idle near 0 (step 4's bar): broke again in step 5 (idle wins 3 of 6 at rookie and at pro): open

STEP 5 CHANGES
 - Bots now play every kickoff as a kickoff. Before, only the match's first one was: the check read the match clock (live_f), so it is now a kick_f counter in main.gd.
 - A rookie kickoff taker sees GO 24 frames late and drives in without boost (data/bots.json kick_late_f, kick_boost).
 - Pro and allstar bots boost up to supersonic (data/bots.json boost_top). Before, they never boosted past the throttle's top speed of 22 m/s.
 - The bots' reach estimate uses the car's own speed when it is faster than the throttle.
 - The pilot uses one plan for every hand: chase the ball. Before, sharp and perfect left the ball to a nearer mate.
 - The mechanic matrix's rival is now allstar. Against pro, the drive-only hand won 2 of 2, so pro no longer told the verbs apart.
 - Tried and thrown back:
   - rotation for every hand: perfect at allstar won 1 of 8, with 2.4 own goals a match
   - an aimed kickoff: pro and allstar takers scored straight from the kickoff, 27 goals against in a 1 v 1
   Both are in PROOF 5g-5i.

PARITY TABLE
Tempo rows (ours against RL): PROOF 1, 17 rows within 10 % (unchanged since step 1).

Hand ladder, 6 seeds a cell (wins of 6, goals for : against). 3 v 3, the mates at the chosen level.
| level   | idle            | newcomer        | regular         | sharp           | perfect         |
| rookie  | 3 (2.50 : 2.50) | 6 (4.33 : 1.50) | 3 (2.33 : 1.00) | 6 (7.17 : 1.00) | 6 (5.33 : 0.67) |
| pro     | 3 (2.50 : 2.50) | 2 (1.83 : 2.17) | 4 (2.50 : 1.67) | 4 (2.67 : 1.33) | 6 (4.00 : 2.00) |
| allstar | 1 (2.17 : 3.17) | 1 (2.00 : 2.83) | 3 (2.50 : 2.50) | 3 (2.83 : 2.17) | 4 (2.67 : 2.50) |
First touch after GO, newcomer: rookie 2.6 s, pro 49.8 s, allstar 7.4 s.
Seeds were cut from 8 to 6 by the Director (the governor gave about 1 run every 3 min).

Mechanic matrix: 1 v 1 against an allstar rival, the regular hand, 6 seeds (wins of 6, goals for : against).
| full      | 4 (3.50 : 3.00) |
| drive only| 2 (1.83 : 2.83) |
| only boost| 4 (4.00 : 3.50) |
| no flip   | 4 (2.83 : 2.33) |
Not re-run against allstar: no boost, no jump, only flip, only jump.
Against pro, at step 4 with 8 seeds (that table measured the kickoff race): full 7, no boost 1, no flip 5, no jump 7, drive only 1, only boost 8, only flip 1, only jump 1.

The playtester's worst three (clips/s5_round4_60s.mp4: the regular hand at pro, 0-0 into overtime):
 1. The camera goes behind the boards and hides the kart (at 0:39, 0:22 and 0:06).
 2. BOOST 0 for most of the round: the pads read as floor marks.
 3. Mates and rivals look alike (only the hat colour differs), and a ball near the lens covers a quarter of the picture.

CLIP
clips/s5_round4_60s.mp4: 75 s, 960 px wide, one full one-minute round from the countdown to OVERTIME. Frame sheet: stills/s5_round4_sheet.jpg.

KEYS
W/S throttle, brake and reverse | A/D steer | SHIFT or left mouse: boost | SPACE or right mouse: jump (twice for a double jump; with W/A/S/D for a flip) | C ball cam | H keys | R new match after the final whistle

GATES
 - packs (on this pack alone): PASS 11 of 11 (lint, smoke, the 8 manifest bots, invariants)
 - tl check --tier fast: 5 of 5 PASS (devx 230/230)
The 23 ladder and ablation cells run outside the manifest, through tools/run.sh (one slot.sh 1 kart claim per run).

CHANGED FILES (step 5)
engine/packs/bumper_kart_football/:
 - data/bots.json
 - scripts/bot/brain.gd
 - scripts/main.gd
 - tests/support/pilot.gd
 - tests/bot_ladder_abl*_regular.gd (the rival is now allstar)
 - README.md
Lane folder:
 - tools/runs.py, tools/table.py, tools/film.sh
 - PROOF-G-kart.md, STANDUP.md
 - clips/s5_round4_60s.mp4, stills/s5_round4_sheet.jpg

FOR THE OWNER
Play it with `tl play bumper_kart_football`. Rookie is the newcomer's level: a newcomer's hand wins it 6 of 6, and its first touch comes about 3 s after GO.

QUESTIONS FOR THE DIRECTOR
 - The idle bar against "mates at the level". Two mates hold three rivals about half the time, because a third rival adds little.
   Is it acceptable for an idle player to draw or win at rookie, as in RL's offline play [estimate]?
   If not, the next lever is a kickoff that aims for a post or corner, not a sure goal.
 - The flip has no measured effect at 6 seeds. To see one, either the regular hand needs a reason to flip (shots on goal), or more seeds.

NEXT THREE
 1. Make the kickoff taker aim for a corner: it should neither score every time (the aimed kickoff did) nor always send the ball wide (as now). Then re-measure idle.
 2. Fix the camera behind the boards, and teach the pads: a short arrow to the nearest pad on an empty tank.
 3. Tell the teams apart: a team colour on the kart body, not only on the hat.
