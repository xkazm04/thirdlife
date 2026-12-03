Lane robot, night of 2 Dec 2026. Round 3: WP-01-05 (R2, carry_holds_body). Verdict: REJECTED.
The table and the verdict land; the rule does not. Tree on main 699615f6.

READ: 29 cells, seeds 1-100, paired, both hands. Before = the pack with R1; after = R1 + R2.
Evidence: docs/plans/week-2026-12-01/evidence/r2/r2.lab.txt and .json; the ledger is docs/design/ROBOT-SOCCER.md
section 7.

ACCEPTANCE (the plan's lines)
- Group cell (no shove, bump or tackle) at two standard errors or more: planning -62.0* pp, thirdjam -22.0* pp. Met,
  but it was met before R2 too (-56.0*, -22.0*).
- One single verb starred in one hand with the same sign in the other: the shove (thirdjam -16.0*, planning -0.44
  goals). Met, but also before R2 (-15.0*, -1.29*).
- T4 rows: novice at rookie 99 %; idle 10/0/0 %; human knockdowns at pro 3.00 / 4.65 (was 3.08 / 4.36; over 3 before
  and after).
- K8's rule (kept only when the target moved, with no new cost): the target did not move. No take verb's paired change
  is beyond its standard error, and takes without a key barely fell (planning 4.92 -> 4.15 a minute, thirdjam
  0.48 -> 0.47). It costs all_star novice -6.0* pp (the only starred change), plus unstarred drops for the weaker hands
  (pro and all-star planning novice -7 and -10, all-star planning regular -9). Rejected; the rules file is restored.
- By the plan's own decision, the tackle (the core's poke) costs neither hand alone, so it is written down as a cut for
  the owner, not repaired this week.
- Gates: fast tier 6/6 PASS (devx.test 332 pass, 1 skipped). No pack file changed, so no one-pack gate.

CHANGED FILES: docs/design/ROBOT-SOCCER.md (R2 ledger entry, the tackle as a cut for the owner, the R1 notes the
Director asked for); docs/plans/week-2026-12-01/evidence/r2/*; lane STANDUP and REPORT. No behaviour change.

FINDINGS
- The robots seldom take the ball by body alone (0.48 a minute for thirdjam's hand), so the hockey rule has little to
  bite on here.
- R1 already moved the take verbs for the planning hand (no shove: -0.67 -> -1.29* goals; no bump: -0.72 -> -2.07*),
  comparing main's matrix with R1's on the same seeds.
- The bump has opposite signs in the two hands (costs the planning hand goals, helps thirdjam's wins +5.0*): not settled.

NEXT: WP-01-06 (the hammer): cartridge prepared and validated at .tl/robot/r3 (hip_check, mode, cooldown 600, magnitude
0.5). Lab plus gates about 1.5 h, so landable well before 06:30 if started now.
