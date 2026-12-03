LANDABLE: WP-06-05 (lane gate, night of 2 Dec, round 2, on main 4bb7b6cd)

WHAT IT DOES
devx/lib/gate/steps/kernel.mjs: one step id, kernel.selftest, so history and --only stay valid. It runs:
- tl.sh import once; a failed import is NOT RUN ("the class cache could not be built");
- selftest.sh --list --shard=1/n for each shard's recorded seconds;
- TL_SELFTEST_SHARDS shards (default 4), TL_SELFTEST_PAR at once (default 1, at most 3, under slot.sh with as many slots).
Each shard has its own TL_SELFTEST_DIR and last-run record. Its cap is the larger of 30 minutes and 8 times its
recorded seconds, and it is judged by judgeScript. found and completed are the sums.
- A shard without its trailer, or past its cap, FAILs and is named. A shard killed from outside is NOT RUN.
- When every failed case is clock-only (clockOnlyReport on the case's report), each is rerun alone
  (--block=<its block> <case>). Green: flaky-retry-passed. Clock-only again: two quiet.mjs samples decide; a busy
  machine is NOT RUN, a quiet one is FAIL.
- Any other failure is FAIL with no rerun, and the detail names the case, its shard and block, a concrete rerun command
  and each shard's seconds.
- The step never returns clockOnly, so the engine never reruns the whole suite.
- Each shard's output is kept in .tl/gate-kernel/shard-<i>.log.

ACCEPTANCE
- node --test devx/test/kernel-shards.test.mjs -> tests 11, pass 11, fail 0. MET. The tests cover:
  - four shards pass and the counts add;
  - par 3 runs each shard once;
  - a shard with no trailer, or past its cap, fails and is named;
  - a killed shard is NOT RUN;
  - a clock-only case green on the reread passes with the flaky text;
  - clock-only twice is NOT RUN on a busy machine and FAIL on a quiet one;
  - a real failure beside a clock one is FAIL with no reread;
  - a failed import is NOT RUN.
- TL_SELFTEST_PAR=2 slot.sh 2 gate -- node devx/bin/tl.mjs check --tier full --only kernel.selftest (00:39 to 01:09):
  "FAIL  kernel.selftest  1637584 ms  [898/898] 1 failed: ladder.stage_same_hash (shard 2/4, 870-ladder-stage.sh)", exit 1.
  This is the accepted form "exit 1 must name real red cases, each rerun alone". The full kernel suite now reaches a
  verdict inside the gate: 898 = 894 list rows + 4, and every shard has PASS selftest.manifest.
  The shards were 229/0, 178/1, 227/0 and 263/0 (passed/failed).
  I started with k=3. It waited for 3 free slots, because other lanes held 4 of 6 from 00:07, so I stopped my own
  waiting launcher and ran at k=2.
- The red, rerun alone: slot.sh 1 gate -- bash engine/tools/selftest.sh --block=870 ladder.stage_same_hash
  -> "FAIL ladder.stage_same_hash: state_hash undefined in place, undefined staged", exit 1.
  Cause: c3c27351 (lane ladder, 23:49, WP-05-01) removed cells[].hashes from tl ladder's JSON line, and moved the staged
  folder to run-<pid>. Block 870's GUARD reads cells[0].hashes[0]. So it is red on main as well, and it belongs to the
  ladder lane. It was green in my pass 2 (00:00), which ran before that merge.
- After the run I made the failure detail concrete. It now says "rerun one alone: bash engine/tools/selftest.sh
  --block=870-ladder-stage.sh ladder.stage_same_hash; shards ... s". A test covers this; the real run printed the older
  "--block=<block> <case>" text.
- Red first: NOT RUN tonight, because it would cost 30 minutes of a slot. The evidence instead: the serial suite needs
  3106 s of recorded block time (selftest.weights.tsv), more than the old single 1,800 s cap. In the history every
  full-tier kernel.selftest from 20 Nov on was cut at 1,800 s or failed.

GATES
- slot.sh 1 -- tl check --tier fast -> exit 0: arch [13/13], assets 4/4, cards 3/3, devx.test [321/321] (320 pass,
  1 skipped, 25 files), foreman.typecheck clean, lineage 4/4.
- tl arch -> exit 0, 13 PASS.

CHANGED FILES
devx/lib/gate/steps/kernel.mjs (from 6 lines to the sharded step; its paths gain selftest.plan.mjs and
selftest.manifest.tsv), devx/test/kernel-shards.test.mjs (new), docs/GATE-HONESTY.md (the kernel.selftest row and the
first bullet of "What this does not catch"), STANDUP.md and REPORT.txt.

BEHAVIOUR CHANGES
kernel.selftest now runs in 4 shards and its count includes the 4 PASS selftest.manifest lines (898). A clock-only
failure is reread inside the step instead of the engine rerunning the whole suite.

QUESTIONS FOR THE DIRECTOR
1. ladder.stage_same_hash is red on main since c3c27351. Should the ladder lane fix block 870, or tl ladder's JSON?

NEXT: WP-06-06 is built and tested in a scratch copy (.tl/gate-lane/d06: packs.test 14/14, pack-cmd.test 6/6), ready to
port. Its live acceptance (tl pack check parkour; check --only packs) still needs Godot time.
