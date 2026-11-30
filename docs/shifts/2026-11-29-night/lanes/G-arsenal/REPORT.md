G-arsenal REPORT: Arsenal hockey to hockey parity (night of 29-30 Nov 2026)
Tree .claude/worktrees/d29-arsenal (branch d29-arsenal). House game engine/packs/arsenal_hockey/. Evidence: PROOF-G-arsenal.md.

STEP REACHED: 4 (landed on main: steps 0-3 a1df8ac4, step 4 bbc93dc8). Step 5 run, its exit NOT met.

WHAT THE GAME IS
hokej's code (the rink template, byte for byte) running thirdjam's own Arsenal mode verbatim (data/arsenal.cartridge.json):
5 v 5 on 90 x 45, first to three, boosts in the middle lane that hand the human a trick on F (shotgun, hip check, shield,
slow puck). The old Arsenal (v0.1.32: 3 v 3, slush, MEGA, meteor) is off by absence; it stays in .tl/proof-games.

KEYS
WASD skate (W away from the lens), Shift sprint, Ctrl brake. With the puck: LMB shoot (hold to charge), RMB pass, wheel
deke, E spin. Without: LMB cross-check / stick lift, RMB body check, Space poke. F the trick from a boost. At a faceoff:
LMB tap at the drop. The controls panel on screen switches between WITH and WITHOUT THE PUCK.

PARITY TABLE
Tempo (the gym through the keys; arsenal / hokej / thirdjam PLAY.md):
  top speed free 12.96 / 12.96 / 12.65 m/s; rest to 95 % 36 / 36 / 36 f; 10 m and 30 m from rest 63+158 / 63+158 / 64+159 f;
  reverse stop 29 f 2.97 m / same / 29 f 3.0 m; sprint top 14.59 / 14.59 / 14.55 m/s, bar 180 f all three;
  every key answers in 1 frame (Space too, which is 99 in hokej at open ice); the lab prints thirdjam's 43 tempo probes
  byte for byte for this cartridge.
Ladder (the hand-limited player through the keys, seeds 1-6 a cell, 90 of 90 runs; wins, GF:GA):
  level     idle        newcomer     regular      sharp        perfect
  rookie    4/6 2.5:1.8  6/6 3.0:0.8  6/6 3.0:0.8  6/6 3.0:0.7  6/6 3.0:0.0
  pro       2/6 1.5:2.3  2/6 1.7:2.7  1/6 1.2:2.7  4/6 2.2:1.8  6/6 3.0:0.3
  all_star  2/6 1.3:2.5  0/6 0.2:3.0  1/6 1.0:2.8  1/6 1.8:2.8  4/6 2.7:2.0
  thirdjam's own playtester on the same cartridge (lab, 100 seeds; idle/novice/regular/good):
  rookie 60/99/100/100 %, pro 15/34/73/83 %, all_star 16/29/66/70 %.
Ablation (regular hand at pro, 4 seeds a cell, 64 of 64 runs): skating alone 0/4 (1.3:3.0); every verb 1/4 (1.3:2.5);
  without the sprint 3/4 (2.5:1.8); alone the lift 2/4, the poke 1/4 (2.0:2.5), sprint/pass/check/trick alone 0/4.
  The tricks with thirdjam's hands, 100 seeds at pro (regular): all four 73 %, no shotgun 72 %, no tricks 58 %, the trick
  as the only verb 40 % (no verb wins alone).
Playtester's worst three (newcomer, as landed):
  1. His shots do not leave: rookie 46 wind-ups a match, 4.2 leave; first 30 s at rookie (bot_first30, seed 1): no shot of
     his own (FAIL). NOT small.
  2. Space silent one press in four (rookie 140 of 501): presses inside thirdjam's poke cooldown get no sign. NOT small.
  3. Shift answers up to 2 s late on an empty bar (195 presses in six matches; the bar is on the HUD). Small.

ACCEPTANCE
- Step 0 teardown: met. Step 1 gym: met. Step 2 object scenes: met. Step 3 contact timelines: met (landed a1df8ac4).
- Step 4 bots and ladder: met for spread (perfect 100/100/67 vs idle 67/33/33); newcomer >= idle met at rookie and pro,
  NOT met at all_star (0/6 vs 2/6; counted: 7.3 of 14.8 carries a match taken, 1.3 of 10.3 passes reach, 3 of 89 carries
  end in a shot). thirdjam's novice shot tried (N2): pro fell to 0/6, all_star 1/6; not kept. OPEN.
- Step 5: ablation run; first 30 s FAIL; worst three not all small; 60 s clip filmed. NOT met.

GATES (step 4 landing, seed 1, slot.sh 1 each): tl check --tier fast PASS (arch 12/12, assets 4/4, cards 3/3, devx.test
230/230, foreman.typecheck); pack lint PASS, smoke PASS, invariants PASS, 16/16 manifest bots PASS (19 of 19 jobs).
Director's own re-run: the same plus fast 5/5. Step 5 changes no tracked game file; bot_first30 (not in the manifest) FAIL.

CHANGED SINCE THE STEP 4 LANDING (lane folder only): PROOF step 5, STANDUP, REPORT.txt, tools/ablation/*.gd (16 cells),
tools/clipw.sh, clips/s5_round60_newcomer_rookie.mp4 (62 s, 8.8 MB: longer than the 30 s lane rule because the brief
asks for 60 s), stills/s5_round60_sheet_10s.jpg. tests/bot_first30.gd is on main (landed with step 4) but outside the manifest; it
FAILs now (seed 1: first touch 1.7 s, no shot in 30 s). It should not join the manifest until item 1 below is fixed.

LOOK AT
- clips/s5_round60_newcomer_rookie.mp4: the first minute of a newcomer's rookie match (NOT a whole round: those last
  about 4 minutes). A boost pickup is drawn tall and pink right in front of the lens at about 45 s and covers the play.
- Play it at rookie first (a newcomer wins it 6 of 6), then pro.

QUESTIONS FOR THE DIRECTOR
- Space's cooldown has no sign: a ready cue is presentation in the pack (match_view) or the shared rink view; which?
- The boost pickup's marker at the lens (cores/rink view or the pack's rink_toys.gd?).
- A window run's script error at quit: kernel/runner/worker.gd:387 (the watchdog's lock is null at shutdown). Kernel's.

NEXT THREE
1. The newcomer's shot: why 46 wind-ups give 4 shots (taken in the wind-up vs the facing rule), from the carries log, then
   a hint or a shorter tap shot the newcomer gets off; re-run first 30 s and the ladder at 10 seeds.
2. The poke's ready cue (and the lift/shot overload of the left button: 3.3 shots a match from a lift-only hand).
3. The sprint at 10 seeds on the ablation (without it the regular hand won 3 of 4) and a carrier-sprint rule in the player.

ADDENDUM (30 Nov, 04:05): STEP 5 ROUND 2, LANDED (the Director's run: lint, smoke, invariants, 17/17 manifest bots, fast 5/5)
The playtester's worst two, fixed in the game (scripts/main.gd, on the raw keys before the core; deterministic; core untouched):
- Space in the poke's cooldown is kept up to 8 frames and fired when the poke is ready (it was dropped with no sign,
  140 of 501 presses at rookie). Space now answers within 8-14 frames.
- A shot let go with the puck behind him (TryShoot's 60-degree rule) or inside the shot cooldown is held up to 12 frames
  while the puck comes round, then let go; a shot still refused says its reason on the hint line (puck behind you / too
  soon / off your stick / lost the puck). A press that built no charge (the draw's tap, a lift) says nothing: the old line
  said NO SHOT two seconds into every match.
- The "46 wind-ups, 4.2 shots" was mostly the test player holding the button down for seconds (it re-decided a shot the
  frame each hold ended); it now lets go between shots: 9-11 real wind-ups a match at rookie, 2-3 shots leave.
- The boost beacon drawn lower and smaller (rink_toys.gd, the pack's own: 0.8 / 0.5 / 0.6 m vs thirdjam 1.25 / 0.8 / 1.0).
- bot_first30 in the manifest and PASS (seed 1: first shot 17.4 s, 0 refused; its refusal count now the game's, from the keys).
Ladder after round 2 (6 seeds, 60 of 60 runs):
  rookie: idle 4/6, newcomer 4/6 (was 6/6), regular 6/6, sharp 6/6, perfect 6/6
  pro:    idle 2/6, newcomer 0/6 (was 2/6), regular 4/6, sharp 2/6, perfect 4/6
  all_star: not re-run (step 4 figures stand: newcomer 0/6 vs idle 2/6).
OPEN: the newcomer below idle at pro (0/6 vs 2/6) and at all_star (0/6 vs 2/6). Met only at rookie (level with idle).
Worst three now: 1 and 2 fixed as above; 3 (Shift late on an empty bar) small, unchanged.
Still open: the 60 s clip predates round 2 (it shows the old NO SHOT line and the tall beacon); not re-filmed.
STEP REACHED: 5 run and landed; its exit not met (newcomer >= idle only at rookie).
