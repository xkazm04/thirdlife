LANDABLE: WP-06-08 + block 804 --jobs 2 (lane gate, night of 2 Dec, round 4, on main c4b26966)

WHAT IT DOES
- Split. lint.gd's tables (FENCE, BYPASS*, CAPABILITY_USE, GEOMETRY_RE, NODE_PATH_CALLS) moved unchanged to the new
  kernel/runner/lint_tables.gd and are read as Tables.X. There is no global class name. lint.gd is now 433 lines (was
  600) and lint_tables.gd 179. Its .uid was written by tl.sh import.
- Fence row `\.\s*randomize\s*\(` (".randomize(").
- File-level check: a RandomNumberGenerator.new( in a file that never assigns .seed or .state is a fence error at the
  .new( line. All 13 house sites seed theirs, so none trips it.
- TLSpawner and TLFracture without a pack context now use a fixed seed (1) and push_warning once ("... without a pack
  context: fixed seed"). Before, the fallback was an unseeded generator.
- StateHash.unreadable(value, path) lists the key paths that canon() reads only by their type name. pack_life warns once
  per path at the first state_hash, as "_pack_state().cell holds a Vector2i: the state hash reads only its type; ...".
  A warning fails nothing and moves no hash.
- New example kernel/examples/bad_state_types (a Vector2i and a Color in _pack_state). New block 022-fence-rng.sh
  (state.types_warned, fence.kernel_fallback) with its 2 rows in the case list (906 rows). API.md (the fence's kernel
  extensions and section 22) and engine/JOURNAL.md are updated. KERNEL_API is not bumped: no member changed.
- Block 804 (the Director's word, 03:03): both balance calls take --jobs 2.

ACCEPTANCE
- Red first: with only the two example lines added, "FAIL bad.fence_each_line: fence lines reported [... 45] expected
  [... 45 46 47]".
- selftest.sh bad.fence -> PASS bad.fence, PASS bad.fence_each_line (40 fenced patterns, was 38). MET.
- selftest.sh state.types -> PASS state.types_warned. selftest.sh fence.kernel -> PASS fence.kernel_fallback. MET.
- tl arch -> PASS size-ratchet, PASS uid-orphans (13/13). MET.
- tl pack check hokej / half_court / robot_soccer / arsenal_hockey -> 17 / 9 / 13 / 20 PASS, exit 0 each. MET.
- Hashes: there is no ledger yet (WP-06-07), so I compared by hand. Every verb run's state_hash@frames was compared with
  the packs gate run of 01:16, which ran before this change. The 4 pack checks: 59 of 59 the same. The full tier's packs
  step: 257 of 257 the same.

GATES
- slot.sh 1 -- tl check --tier full, TL_SELFTEST_PAR=1 (02:19 to 04:03), exit 2 only for perf:
  - arch 13/13, assets, cards, devx.test 333/333, foreman.typecheck, foreman.test 591/591;
  - kernel.selftest [910/910] "910 cases passed in 4 shards (853 s, 767 s, 706 s, 739 s)";
  - kit 122/122, lineage, packs [257/257] (hockey invariants passed), seeds 39/39, item 91/91, ui 234/234, world 15/15;
  - perf NOT RUN (busy: use 49 %, probe 0.989).
  This is the first full tier with every judged step PASS: kernel.selftest and packs both reached a verdict.
- perf alone afterwards: PASS [2/2] "within tolerance of the last quiet baseline (machine quiet: use 20%, probe 0.989)".
- 804 alone after the --jobs 2 edit, slot.sh k=2: 10 passed, 0 failed, including rink.recipe.parity (600 of 600 matches,
  43 gym probes equal the baseline). About 13 minutes. The full tier ran 804 before that edit, at the old 6 jobs: that
  was the 02:52 spike.
- tl check --tier fast exit 0 (devx.test 333/333); tl arch exit 0.

CHANGED FILES
engine/kernel/runner/lint.gd (CRLF kept), runner/lint_tables.gd (+ .uid, new), runner/pack_life.gd, host/statehash.gd,
api/tl_fracture.gd, api/tl_spawner.gd, examples/bad_fence/scripts/fence.gd (2 lines), examples/bad_state_types/ (new),
kernel/API.md; engine/JOURNAL.md; engine/tools/selftest.d/022-fence-rng.sh (new), 804-rink-recipe.sh (--jobs 2 and its
header line), selftest.manifest.tsv and selftest.weights.tsv; STANDUP.md and REPORT.txt.

BEHAVIOUR CHANGES
- A pack with x.randomize(), or with an unseeded RandomNumberGenerator, now fails lint. This includes Foreman games
  under site/ (planner 09 should know).
- A _pack_state() with a Vector2i, Color or object now produces warnings.
- No hash moved.

PROPOSED PACK.md WORDING (contract, Director-only), for its fence list:
"`.randomize(` on any generator, and `RandomNumberGenerator.new()` in a file that never sets its `.seed` or `.state`
(seed it from ctx.seed, or use ctx.rng)."

NEXT: WP-06-07 (the hash ledger, which would replace tonight's by-hand comparison) or WP-06-11, as the Director picks.
