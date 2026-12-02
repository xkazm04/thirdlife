LANDABLE: WP-06-01 + WP-06-04 (lane gate, night of 2 Dec, round 1)

Plan vs code: main had moved since the plan was written. selftest.sh already had --block, --failed, [block] lines and
TL_SELFTEST_BLOCKS, and the window lock now lives in lib/driver.sh tl_window_lock, not in world.sh or view.sh. Where they
disagreed I followed the code: --blocks= is an alias of --block=, I kept TL_SELFTEST_BLOCKS (the plan named it
TL_SELFTEST_BLOCKS_DIR), and the TL_WINDOW_LOG line went into tl_window_lock.

ACCEPTANCE
WP-06-01
- bash engine/tools/selftest.sh gate.manifest -> PASS gate.manifest_ok, _missing, _unlisted, _duplicate;
  "selftest: 4 passed, 0 failed". MET.
- bash engine/tools/selftest.sh gate.shard -> PASS gate.shard_union, PASS gate.shard_trailer. MET.
- --list --shard=1/4 -> four "shard i/4:" lines (777/777/776/776 s; 53/41/45/42 blocks), exit 0, no engine started. MET.
- --shard=i/4, i = 1..4 (pass 2, the proof run without --write-manifest; 3 shards at once, each through slot.sh k=1):
  "selftest: 213 / 192 / 212 / 261 passed, 0 failed (shard i/4;", each with PASS selftest.manifest.
  213 + 192 + 212 + 261 = 878 = 874 list rows + 4. MET. FIGURE: 874 cases in 181 blocks.
  Wall time per shard on a shared machine: about 14 to 15 minutes; the whole suite took 29 minutes (23:52 to 00:21).
- Red first: with the old runner, block 355 printed "FAIL gate.manifest_missing: ... no 'FAIL selftest.manifest.missing'
  naming fx.gone". That same run also showed a PIPESTATUS bug in my block (the nested run's exit code read 0). I fixed it
  before the green runs.
- Pass 1 (writes the list): the only red was rink.recipe.one_tree, because .tl/godot-cpp and .tl/rink-api were missing.
  The main checkout lacks them too, so it is red there as well. I copied both by content from the d01-challenge tree
  (pinned commit 7fd5c4bc). In pass 2 the case is green.
- Windowed blocks: the window log found 6 that the static floor missed (120, 260, 512, 513, 521, 527). With the floor's
  10 that makes 16 tagged blocks, all in shard 1. In pass 2 the log named only tagged blocks.

WP-06-04
- node --test flaky.test.mjs check.test.mjs p1_limits.test.mjs -> tests 22, pass 22, fail 0. MET. The tests cover: only
  many_budget failed (clock-only); determinism + frame_budget (not); tick_timeout with cpu_ms (not); starved (clock-only).
- Red first: the old classify returned false for only-many_budget and true for determinism+frame_budget.

GATES: node devx/bin/tl.mjs check --tier fast exit 0 (devx.test 284/284, 23 files; foreman.typecheck clean).
node devx/bin/tl.mjs arch exit 0 (12/12). I did not run the full tier: WP-06-05 is its instrument. The full kernel suite
ran as the 4 shards above.

CHANGED FILES
engine/tools/selftest.sh, selftest.plan.mjs (new), selftest.manifest.tsv (new), selftest.weights.tsv (new),
selftest.d/355-gate-manifest.sh (new), selftest.d/_fixture_manifest/ (new), selftest.d/README.md, lib/driver.sh
(1 line), header tag "# window: yes" in 16 blocks; devx/lib/gate/flaky.mjs (CRLF kept), steps/selftests.mjs (1 regex),
devx/test/flaky.test.mjs (new), check.test.mjs, p1_limits.test.mjs, selftest-runner.test.mjs plus its fixture manifest;
docs/GATE-HONESTY.md (one bullet under "The law").

BEHAVIOUR CHANGES
- A run without a name filter (whole, --block or --shard) prints one more verdict, selftest.manifest. Trailers count it,
  so the gate's kernel.selftest count rises by 1, which is not a drop. selftest-runner.test expectations moved by +1 for
  this reason.
- A tick_timeout that carries cpu_ms is no longer clock-only (RUNNER.md:122), so its test in p1_limits now expects false.
- A clock check next to any other failure is now real and is not retried.
- A --shard run updates the last-run record as a partial run does.
- check.test fixture b gained outcome and errors, because a real report has both.

QUESTIONS
1. .claude/sessions.json: I made no claim, because the worktree copy is empty. Should I claim scopes there?
2. rink.recipe.one_tree needs .tl/godot-cpp and .tl/rink-api: should they be added to WP-06-02 PREP_INPUTS?

NEXT: WP-06-05 (drafted under .tl/gate-lane/draft; its 11 tests pass in a scratch copy), then WP-06-06.
