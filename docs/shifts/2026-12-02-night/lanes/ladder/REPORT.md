Lane ladder, round 5: the block 870 fix (night of 2-3 Dec, tree at f9962114 plus this edit).

Cause: my WP-05-01 (c3c27351) took `hashes` out of tl ladder's cell JSON and put each run's hash in `runs[].hash`. Block
870 (ladder.stage_same_hash) still read cells[0].hashes[0]. The staged path changed too, to .tl/ladder/hockey/run-<pid>/hockey,
but the block's test `^\.tl\/ladder\/hockey\/` still matches it. I missed it: I did not run block 870 in round 1.

Fix: engine/tools/selftest.d/870-ladder-stage.sh reads cells[0].runs[0].hash (the first 16 of state_hash). The header
comment names the new staging path. The case name is unchanged, so the case list rows are unchanged:
selftest.manifest.tsv:881 and weights.tsv:182 still apply.
Other readers of the old field: `git grep "hashes"` over devx and engine/tools finds none. The only reader of tl ladder's
output outside devx is this block.

Red first (unchanged block, slot.sh k=1): `bash engine/tools/selftest.sh --block=870-ladder-stage.sh` gave
"FAIL ladder.stage_same_hash: state_hash undefined in place, undefined staged", exit 1.
Green after: "PASS ladder.stage_same_hash (hash dca0a6bfa2505fa4,0:1)", "PASS selftest.manifest (1 cases of 1 blocks as
listed)", exit 0. .tl/ladder/hockey keeps no last.json (the block restores it as it found it).
Fast tier (slot.sh k=1): exit 0. arch 13/13, assets 4/4, cards 3/3, devx.test 310/310 (309 pass, 1 skipped by the
environment), foreman.typecheck, lineage 4/4.

Changed: engine/tools/selftest.d/870-ladder-stage.sh only.

WP-05-04b state: paused before any pack edit. Its before files are taken:
- .tl/lane/sw_before_perfect.json, l0-l3 perfect, 2 seeds.
- The 30-cell 1-seed save was refused because 1 cell, ablnoheavy_regular, hit the tick watchdog. That was BEFORE any
  change of mine, which supports the reading that the tick_timeout trips are machine load. The verdict line in
  .tl/lane/sw_before_all.txt keeps the other 29 cells' runs and hashes.
