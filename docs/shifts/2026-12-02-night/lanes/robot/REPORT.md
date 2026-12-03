Lane robot, night of 2 Dec 2026. Round 2: WP-01-04 (R1, the kick is the only way to score). Verdict: KEPT.
Tree n1202-robot on main 8395feb0.

ACCEPTANCE
- check-cartridge (100 seeds, plan-seeds 20, --defects): "ok":true, and no level prints "goals walked in". Walked goals
  went from 108/72/47 to 0/0/0 (evidence/r1/r1.check-cartridge.txt). MET.
- Matrix pair, planning hand (regular) at pro, without the kick against the full hand: -80.0* (+-4.0) pp, was -31.0*.
  Thirdjam's regular: -64.0* (+-4.8) pp, was +0.0. 100 seeds, paired (evidence/r1/r1.lab.txt, .json). MET for both hands.
- T4: thirdjam novice at rookie 100 %; idle 6/0/0 %: both hold. Knockdowns of the human at pro: 3.08 (planning regular)
  and 4.36 (thirdjam regular). That is over 3, but it was already over 3 on main (3.22 / 4.67). A finding for the owner,
  not fixed here (as the Director ruled).
- bot_first30 seeds 1-4: bot.ok true on all four (evidence/r1/first30.r1.txt).
- One-pack gate: PASS packs [1/1], verb runs 14 of 14. Fast tier: 6/6 PASS (devx.test 309 pass, 1 skipped).

BEHAVIOUR CHANGES
- A carried ball stops on the goal line. Goals per match drop 0.3-1.3 for the hand's side, and full-hand wins stay within
  one standard error. Largest drops, none starred: pro novice -6, pro plan-novice -6, all_star plan-regular -7 pp.
- The hint "KICK IT IN: LEFT BUTTON" shows after 20 frames at the line, for at least 90 frames, at most 3 times a match.
  The 90-frame hold is my addition to the plan's "until he kicks or leaves": without it the hint flashed for 9-12 frames
  in whole matches, because a robot is stripped at the line almost at once.
- bot_first30 holds only what main met: first touch within 600 frames, and the hint at most 3 times. On main and with R1
  alike, the newcomer kicks within 1,800 frames on seeds 1 and 3 only, so the first kick is reported, not held.
  The newcomer never reaches the line in his first 30 s, so the hint is checked by whole-match evidence runs: shown
  2 and 1 times, 90 frames each (evidence/r1/hint.wholematch.hold90.txt).

CHANGED FILES
engine/packs/robot_soccer/data/robot.soccer.rules.json (net_carry_wall), data/kick_hint.json (new),
scripts/main.gd (_kick_hint), tests/bot_first30.gd (new), pack.json (0.2.0, the test), README.md;
engine/packs/lineage.json (the fork's why); engine/cores/rink/lab/pack_cells.mjs (--against-out);
docs/design/ROBOT-SOCCER.md (R1 ledger); docs/plans/week-2026-12-01/evidence/r1/*; lane STANDUP and REPORT.

QUESTIONS
1. The before side was read on a lab exe that selftest 804 rebuilt later. The rebuilt exe is verified hash-equal on
   pro.regular, 100 of 100. Accept that, or re-read the before side (about 30 min of lab)?
2. Keep the 90-frame hint hold? The owner's hand should judge it.

NEXT: WP-01-05 (R2, carry_holds_body), then WP-01-06 (the hammer).
