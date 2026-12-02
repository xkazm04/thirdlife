Lane ladder, round 3: WP-06-03 (tests-reachable half, plus tl ladder --list) and WP-05-14 (night of 2-3 Dec, tree at 494eb184).

WP-06-03 acceptance
- node --test devx/test/ladder.test.mjs devx/test/arch.test.mjs: 54 pass, 0 fail (this run also included ladderfile).
  New cases:
  - tests-reachable green on a fixture that reaches files in each way: listed, extends, preload, load_script, a template's
    byte-equal copy, a selftest block, a ladder cell.
  - The same rule red on an orphan, a hand 'expert', a missing extends target and a template copy that drifted.
  - --list starts no engine; 0 cells is a FAIL.
- tl ladder --pack engine/packs/<name> --list printed:
  arsenal_hockey 15, biplane_duel 35, bumper_kart_football 23, duel 16, half_court 15, hockey 15, parkour 6,
  robot_soccer 28, shield_wall 30; hokej exit 1 "found 0 cells". These are exactly the plan's counts.
- tl arch: PASS tests-reachable, with 0 findings and the note "183 ladder cells in 11 pack folders; 146 not listed in their
  manifest".
- Red first: not red any more. Packs-B (on main since 1 Dec) already finds cells on disk.
- arch.test's rule count moved from 12 to 13, because the rule is new.

WP-05-14 acceptance
- node --test devx/test/loop.test.mjs: 11/11. The new case covers: pilot plus one cell per pair; the manifest
  byte-identical; refusing to overwrite (nothing written); a kept pilot; hands checked; levels checked; the input
  capability required.
- Godot (k=1): I ran the scaffold on a scratch copy of seed_paddle and ran two cells. Both gave smoke.loads,
  no_script_errors, no_engine_errors and watchdog true. bot.completed was false, as expected: the skeleton has TODOs and
  no end. The copy is deleted.
- engine/packs/README.md: a new section "Ladders" covering where cells live, the one command, baselines as files, one plan
  for every hand with tap_at, quoting hand/seeds/interval/commit, and hokej read in the rink lab. The old paragraph is now
  a pointer, and the governor path is no longer dated.
- `git grep -n "lanes/G-" -- engine/packs` still prints 10 lines: NOT MET as the plan words it. Every line cites a PROOF
  file or a lane tool that exists on main (provenance, e.g. tuning.json `_about`, law.gd's source note, make_cart.py). The
  dead `tools/ladder.sh` commands were already gone from the READMEs (packs-B). I did not delete true citations. Director:
  say if you want them gone.
- Not done: robot_soccer/tests/support/ladder_hand.gd:218 (`ok` = won). The robot lane holds that pack tonight; I left it
  to them or to a later round.

Gates: node devx/bin/tl.mjs check --tier fast gives exit 0: arch 13/13, assets 4/4, cards 3/3, devx.test 302/302 (301 pass,
1 skipped by the environment), foreman.typecheck, lineage 4/4.

Changed:
- devx/arch.rules.json (rule tests-reachable)
- devx/lib/arch/checkers.mjs
- new devx/lib/arch/tests.mjs
- devx/lib/commands/ladder.mjs (--list)
- devx/lib/commands/new.mjs (tl new ladder)
- new devx/templates/bot/pilot.gd and devx/templates/bot/ladder_cell.gd
- devx/test/{arch,ladder,loop}.test.mjs
- engine/packs/README.md

Behaviour change: tl arch has 13 rules. A bot file that nothing runs is now an error.

Questions:
(1) tl.ladder/1 (the ladder file) is declared in no contracts/ doc. Rule schema-versions only did not fire because the
    schema is used in devx/ alone. Please declare it in a contract, so a README or a docs/ladders file can name it.
(2) The lanes/G- citations, above.

Next: WP-05-04a, the half_court pilot onto tap_at with one stream of draws. That is a pilot change, so it re-reads the band
cells: about 15 cells x 20 seeds at k=1 is 2-3 hours, which does not fit before 06:30. I would build it now with a 1-seed
smoke per cell, and leave the band re-read to the baselines (WP-05-05).
