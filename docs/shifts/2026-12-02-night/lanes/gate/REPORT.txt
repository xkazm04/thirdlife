LANDABLE: WP-06-06 (lane gate, night of 2 Dec, round 3, on main acddb5bd)

WHAT IT DOES
- The packs step counts verb runs. found = units: lint, smoke, every manifest bot and invariants of each game (257 today).
  completed = the runs that passed. The detail keeps the game count. A bot dropped from a manifest is now a count drop.
- gatePacks is async and takes {machine, unitsFor}. A unit whose verify line is clock-only (clockOnlyReport) runs once
  more, and both outputs are kept (<pack>.<verb>.log and .retry.log). Outcomes:
  - green on the second run: done, and the PASS detail starts "flaky-retry-passed:";
  - clock-only again on a busy machine: the unit is not judged and the step reads NOT RUN;
  - clock-only again on a quiet machine: FAIL.
  - Any other failure is never rerun.
- The verdict words and the machine figure now come first in the detail. check.mjs shows only the start of a detail, and
  the first live run lost its figure that way (see below).
- tl pack check <dir|name> [--verbs ...] [--test tests/x.gd] (devx/lib/commands/pack.mjs) runs the same units through
  the same core for one game. It prints one PASS / FAIL / NOT RUN line per unit and the tl.devx/1 line last, keeps its
  outputs under .tl/pack-check/<pack>/, and writes no gate history row. A bare name resolves to engine/packs, then
  engine/seeds.

ACCEPTANCE
- node --test devx/test/packs.test.mjs devx/test/pack-cmd.test.mjs -> tests 20, pass 20, fail 0. MET.
- Red first: the test "a unit that fails only invariants.many_budget is run once more and, still over on a busy machine,
  is not judged" failed on the old gatePacks (9 of the 14 packs tests failed there).
- slot.sh 1 -- tl pack check parkour -> 21 PASS lines (lint, smoke, 18 bots, invariants), last line
  {"cmd":"pack","ok":true,"exit":0,"found":21,"completed":21,...}. MET.
- slot.sh 1 -- tl check --tier full --only packs (01:16 to 01:50, 2,056 s):
  "FAIL packs [256/257] ... 10 games, 256 of 257 verb runs done; FAILED hockey: invariants".
  invariants.many_budget read 1.034 ms on the first run and 1.003 ms on the retry, against a 1.0 ms budget.
  The machine check judged the machine quiet, so the result is FAIL; the plan accepts "PASS or FAIL on a quiet one".
  The use and probe figures were cut off by the detail's length. I fixed that, and a test now covers the order.
  Run alone afterwards, slot.sh 1 -- tl pack check hockey --verbs invariants -> PASS (d3398e69321487bc@3600).
  Hockey sits right on its 1.0 ms budget, as the plan says (question 3 for the owner).
- The count reads 257, a rise from 10. No reader of the old [10/10] figure exists in devx, foreman or the shift tools.

GATES: slot.sh 1 -- tl check --tier fast exit 0 (arch 13/13, devx.test 333/333 with 1 skipped, foreman.typecheck clean).
tl arch exit 0, 13 PASS.

CHANGED FILES
devx/lib/gate/steps/packs.mjs, devx/lib/commands/pack.mjs (new), devx/test/packs.test.mjs, devx/test/pack-cmd.test.mjs
(new), devx/test/protocol.test.mjs (a row for the new command: derived coverage asks for one), docs/GATE-HONESTY.md
(packs row), engine/packs/README.md, CLAUDE.md (one line each), STANDUP.md and REPORT.txt.

BEHAVIOUR CHANGES
- The packs line reads [257/257] where it read [10/10]. The packs tests' expectations moved for this reason.
- A clock-only verb run gets one rerun, and a clock check twice over on a busy machine is NOT RUN instead of FAIL.

MACHINE (the Director's 01:45 question)
The packs step has no parallelism: it runs one tl.sh verb at a time. Each verb shows as 3 Godot processes: the console
exe as a stub, the supervisor host, and the worker. Only the worker does the work. The ladder lane's runs have the same
shape, so k=1 matches one verb at a time. The 00:01 overrun: my lane started no balance run itself. Block 804
(rink.recipe.parity) runs rink.sh balance inside a selftest shard, and I will keep it out of parallel shard runs.

NEXT: WP-06-08. The applier and files are ready in .tl/gate-lane/d08: the fence row, the unseeded-generator check, the
lint table split, the kernel fallbacks, StateHash.unreadable, the bad_state_types example and block 022. Its proof needs
selftest blocks 020 and 022, tl pack check on 4 games, and the full tier.
