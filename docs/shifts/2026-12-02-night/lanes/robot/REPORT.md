Lane robot, night of 2 Dec 2026. Round 4: WP-01-06 (R3, the hammer). Verdict: REJECTED, no tuning round.
The table and the verdict land; the hammer does not. Tree on main dd810741.

READ: 23 cells, seeds 1-100, paired, both hands; before = the pack with R1. Plus check-cartridge --defects --toys at
100 seeds (toys: 80). Evidence: docs/plans/week-2026-12-01/evidence/r3/; the ledger is docs/design/ROBOT-SOCCER.md
section 7.

KEEP CRITERIA (the plan's)
- The toy pays its user at 2 SE: NOT MET. Toys 70 vs 68 wins of 80 (+3 pp, "not clear yet", F pressed 4.9 times a
  match). Matrix, thirdjam regular at pro without F: -3.0 (+-4.8) pp.
- The hand with only the hammer wins under 60 % of the full hand: met (0 % against 86 %).
- Human knockdowns at pro at most 3: NOT MET. Thirdjam regular 4.36 -> 9.70, planning regular 3.08 -> 6.88; all
  players 11.1 -> 23.1 a match.
- Thirdjam's novice wins at least 85 % at rookie: met (99 %).
Also: idle at rookie 6 -> 17 % (+11.0*); planning novice -15.0* (pro) and -19.0* (all-star); thirdjam good at
pro -5.0*.
No tuning round. The knockdown bar was already missed on main before any hammer, so no single number can pass it, and
the cooldown that would cut knockdowns would also make the toy pay less.

GATES: fast tier 6/6 PASS (devx.test 332 pass, 1 skipped). No pack file changed in the end, so no one-pack gate.
I restored the three trial files (cartridge, rules, skin) with `git checkout --`. That writes only to the working tree,
but name it in case the rule counts it.

CHANGED FILES: docs/design/ROBOT-SOCCER.md (the R3 entry); docs/plans/week-2026-12-01/evidence/r3/*; lane STANDUP and
REPORT. No behaviour change. The polish lane's files were not touched.

FOR THE OWNER
- The hammer as built (every robot, bots swing on share 0.3) is a knockdown flood whose holder gains nothing measurable.
- Next shape worth one experiment: bots swing rarely (share about 0.1) or only the rivals' strikers. First decide the
  T4 knockdown bar: main already misses it (4.4 a match for thirdjam's regular hand at pro).
- Still for his hand: R1's kick hint (90-frame hold), and the tackle as a cut.

NIGHT SUMMARY: WP-01-03 and WP-01-02 landed (8395feb0); R1 kept (699615f6); R2 rejected (dd810741); R3 rejected (this
round). Nothing in the six packages claims fun; no person has played robot soccer.
