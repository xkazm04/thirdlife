G-court: Half-court 3 v 3 to hockey parity (night of 29-30 Nov 2026)
====================================================================

House game: engine/packs/half_court/ (its own deterministic sim, FIBA 3x3 rules, NBA Jam keys). Ships as a dungeon.
Evidence for every figure: PROOF-G-court.md in this folder. Standups: STANDUP.md.

STEP REACHED
------------
Steps 0-4: landed on main (steps 0-3 85a2a72c / f4e80852, step 4 d79b639b).

Step 5 (match): evidence complete, waiting for the Director to land it.
- Met:
  - the rules and the HUD (bot_match_rules);
  - a win a newcomer can reach (67 % at ROOKIE);
  - the first 30 seconds: first touch 0 s, first shot 6-10 s, first score 12-26 s;
  - the ablation matrix;
  - the playtester's worst three are small;
  - a 60 s clip.
- Not met in full:
  - ALL-STAR is no longer a lock but is still hard and low-scoring (perfect hand 5:9 in 4 min, 17 %).
  - The 6-seed rows are not monotone in two cells: ROOKIE regular is below newcomer, and ALL-STAR perfect is below
    sharp. Both are inside the noise; at 10 seeds before step 5, ROOKIE regular was 80 %.

PARITY TABLE
------------
Tempo rows (ours against the reference; [estimate] where no source; step 1, bot_gym_moves):
  Sprint                    7.1 m/s     NBA-scale sprint 7.15 m/s
  Run / sprint              0.70        0.70 [estimate]
  First motion after a key  1 frame     at most 3
  0 -> 90 % of the run      11 frames   at most 15 [estimate]
  Stop from the run         8 frames    at most 15
  Reverse                   20 frames   at most 20
  Quarter turn              5 frames    at most 10
  Jump                      0.75 m, 0.77 s in the air    0.7 m, 0.76 s [estimate]
  Shot: press -> release at the top   30 frames; perfect window +-3 f, good +-8 f
  Shot clock                12 s (FIBA 3x3)   12 s
  Game                      to 11 or 4:00     FIBA 3x3: to 21 or 10:00 (shortened for a street game)

Ladder (the tree now; 6 seeds a cell, 90 of 90 completed; wins through the named hand):
  Level     idle  newcomer  regular  sharp  perfect
  ROOKIE    0 %   67 %      33 %     100 %  100 %
  PRO       0 %   17 %      17 %     67 %   100 %
  ALL-STAR  0 %   0 %       0 %      33 %   17 %

At step 4 (10 seeds): ROOKIE 0/60/80/100/100, PRO 0/10/40/60/100, ALL-STAR 0/0/0/30/30. The perfect hand at
ALL-STAR then scored 3.8:6.3 and Crane blocked 25 of his 27 shots.

Ablation matrix (PRO, regular hand, 6 seeds a cell, 90 of 90 completed):
  full 17 %
  without: shoot 0, pass 67, call 67, shove 50, turbo 50, jump 17, steal 17, dunk 17 (identical to full)
  only:    shoot 17, pass 0, steal 0, shove 0, jump 0, dunk 0
Reading:
- Shooting is the game.
- Passing and calling cost the regular hand: the mates do not convert the ball he gives them.
- The dunk is never reached by the regular hand (a dead verb for him).

Playtester (newcomer at PRO, only the keys the screen names, 3 seeds). The worst three:
- longest stretch without the ball: 25.7 / 20.3 s (the 30 s line holds in all three);
- balls taken from me: 0-2 a match;
- on the floor: 1.2 s.
There were no dead keys.

60 s clip: clips/round_60s_step5.mp4 (60.07 s, 960 x 540, newcomer hand at PRO, seed 3). The sheet is
clips/round_60s_step5_sheet.jpg.

KEYS
----
W A S D (or the arrows)   move; W is toward the hoop
Shift (held)              turbo (a 3 s bar, refills at rest)
Space with the ball       shoot: hold, let go at the top of the jump (perfect within 3 frames)
Shift + Space near rim    dunk (up to 4.2 m)
Space while running in close   layup
Space without the ball    jump: block a shot, take a rebound
Q (or E, right mouse)     with the ball: pass; on offence without it: call for it; on defence: steal
Shift + Q                 shove (costs 30 % of the bar; a carrier drops the ball)
1 2 3                     ROOKIE / PRO / ALL-STAR (the first 2 s and after the end)
R                         a new match after the end
Play: tl play half_court

STEP 5 CHANGES (uncommitted in the tree)
----------------------------------------
- scripts/sim_ball.gd, data/tuning.json: a block's chance now falls from 1 at 1.1 m (block.sure_m) to 0 at 1.6 m
  (block.none_m) from the shooter. It is drawn once per shot and defender. Before, a defender a step off (1.35-1.48 m)
  swatted every jumper. The staged on-time block (1.1 m) is still sure, and its scene hash is unchanged.
- tests/support/pilot.gd: the diary (what a person meets, both sides' shots, possessions, offensive rebounds, the
  nearest rival at each of his releases). It reads only; it does not change play.
- tools/ladder.sh and tools/matrix.sh take a par count (default 3). matrix.sh cells are named no<verb> / only<verb>,
  because the manifest schema forbids a dash.
- Tried and rejected, with figures in PROOF 5.1:
  - a guard who follows where he saw his man (lag 14/10/8 and 10/6/4 f);
  - a hard 1.25 m block line;
  - three pilot variants (passing inside 1.7 m, shooting past 1.3 m, a first step past the guard).
  Each one made ROOKIE or PRO worse.

GATES
-----
- Packs gate on the house game alone (slot.sh 1): PASS [1/1], 9 of 9 runs (lint, smoke, 6 bot tests, invariants).
- Fast tier: PASS 5/5 (arch 12/12, assets 4/4, cards 3/3, devx.test 230/230, foreman.typecheck).
- Main's manifest lost its 15 ladder cells at step 4 (the Director's rule); tools/ladder.sh runs them on a snapshot.

FOR THE OWNER: what to look at, and how
---------------------------------------
- tl play half_court. Press 1 at the start for ROOKIE: a newcomer should win about two in three.
- Press 3 for ALL-STAR: it is beatable now (blocks no longer stop every shot), but it is hard and it scores little.
- Watch clips/round_60s_step5.mp4 for the first minute as a newcomer meets it.

QUESTIONS FOR THE DIRECTOR
--------------------------
1. Should the matrix finding (passing and calling cost the regular hand 50 points of win rate) be fixed in the mates
   (shoot an open look you receive) before the owner plays?
2. ALL-STAR: the next lever is the rebounding. The rivals take 12-17 offensive rebounds a match there. Should it go in
   the next lane window, or stay as it is?

THE NEXT THREE THINGS
---------------------
1. Mates who receive with an open look shoot it. Then rerun the matrix: pass and call should help, not hurt.
2. ALL-STAR rebounding: find why the rivals win their own misses (positions at the release, the chase), then a
   10-seed ladder.
3. Give the dunk an approach a regular hand reaches (or flag it off for him, as subtract-before-adding asks).

ADDENDUM: ROUND 6 (03:14-04:10). NOT LANDED: the matrix improved in part, and the ladder did not hold
------------------------------------------------------------------------------------------------------
Brought main in first (ff to f0f9937f). The Director's two asks, and what each change did.
Measurements: PRO regular-hand matrix rows and the PRO and ALL-STAR ladder rows, 6 seeds, one k=1 job per row.

(1) A pass must be able to pay.
- Change: a bot who has just caught a pass with an open look (no hand within its level's shot_open, and the game's
  odds at least its shot_q) shoots it at once. A mate answers the person's call only when he has no open look himself.
  (scripts/brain.gd; scripts/sim_ball.gd marks the catch frame)
- Result: the cost of passing shrank. "Without pass" minus "full" went from +50 points (67 vs 17) to +17 (50 vs 33).
  Passing still does not help him.

(2) The dunk for the regular hand. Why his rule never fired:
- His dunk rule wanted him under 4 m with the ball AND an open lane there.
- But he shot the open jumper at the arc first, and drove only when not shooting.
- Under 4 m the help defender always stands in the lane. So he was never there with the lane open, and "without dunk"
  gave numbers identical to "full".
- Changes (tests/support/pilot.gd):
  - he takes an open lane with turbo from outside (4 m to ARC + 1.5, lane > 1.2, bar > 0.5);
  - under 4 m with the bar he goes up whoever stands there, as an NBA Jam player does (the risk is a rejection).
- Result: the dunk fires now. "Without dunk" differs from "full" (8.67:10.33 against 8.50:10.17).

(3) Found on the way: the call (on Q) cost him because of a sim bug, not because of his mates.
- Answering only when he stands open changed nothing (vJ gave numbers identical to vI).
- The cause: on offence, a Q that lands while a mate's pass or shot is in the air (a hand's late press) became a steal
  reach at nobody, which locked him out for 33 frames.
- Fix (scripts/sim.gd): on offence, Q without the ball is always the call. Shift+Q is still a shove while the ball is
  loose.
- The call still costs: "without call" wins 6 of 6 against full's 2 of 6. The cause is not found yet. A guess, not
  measured: a late Q that lands after a turnover becomes a steal whiff on defence.

Figures (6 seeds; landed step 5 -> this round, vK):
  Matrix  full 17 -> 33 %;  without pass 67 -> 50;  without call 67 -> 100;  without dunk 17 (identical) -> 33 (it fires)
  PRO       idle/newcomer/regular/sharp/perfect  0/17/17/67/100  ->  0/17/33/50/100
  ALL-STAR                                       0/0/0/33/17     ->  0/0/0/17/17
Verdict by the Director's rule ("land only if the matrix improves without the ladder getting worse"):
- The matrix improved in part: full is up, the pass and the dunk are better, the call is worse.
- The sharp hand lost one win of 6 at both PRO and ALL-STAR. That is inside the noise, but it is not "no worse".
- So nothing from this round is landed. Main keeps step 5.
- The round's changes stay uncommitted in the tree (brain.gd, sim.gd, sim_ball.gd, pilot.gd) for the next session.
  The variants and their rows are in STANDUP.md and in .tl/court/runs/lad_{h,i,j,k}_*.txt.

For the owner (the Director's note): at ALL-STAR the rivals take 12-17 offensive rebounds a match on their own misses.
Fixing that is the next lever to make ALL-STAR winnable. It is a design call: is a rebounding edge a fair part of the
rivals' level?
