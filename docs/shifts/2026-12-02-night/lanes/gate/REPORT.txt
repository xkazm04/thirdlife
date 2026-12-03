LANDABLE: WP-06-11 (lane gate, night of 2 Dec, round 5, on main e709a997)

WHAT IT DOES
devx/lib/arch/determinism.mjs adds two checkers, registered in checkers.mjs, with two rule lines in devx/arch.rules.json.
- determinism-sources, over engine/kernel (except examples/), cores, templates, kits, rigs, style, ui and boot.
  It reads GDScript through stripGd. It finds:
  (a) global-generator calls: randf( randi( randf_range( randi_range( randfn( randomize( without a receiver,
      .shuffle( .pick_random(;
  (b) get_world_3d().direct_space_state or .space in production files of kernel/api, world, feel, standin and dungeon.
      tl_context.gd and test cases are exempt;
  (c) a RandomNumberGenerator.new( in a file that never assigns .seed or .state.
- case-wall: production .gd under kernel, boot, ui, cores, kits, rigs and style may not load or preload a case.
  A case is *_case.gd, *_probe.gd, *_oracle.gd, *_test.gd (also with a _<part> suffix), bugfix_*.gd, selftest*.gd, or
  anything under fixtures/. A case may load anything.
- No baseline entries.

ACCEPTANCE
- node --test devx/test/arch.test.mjs -> tests 27, pass 27, fail 0. MET. There is one positive and one negative fixture
  per sub-rule: (a), (b), (c) and case-wall. The rule count assertion moved from 13 to 15.
- Red first: the 4 new tests failed with "rule 'case-wall' names unknown checker 'caseWall'" (same for
  determinismSources) before the checkers were registered.
- node devx/bin/tl.mjs arch -> "PASS  determinism-sources  ... 543 kernel-side GDScript files read" and
  "PASS  case-wall  ... 482 production GDScript files read", exit 0. MET.
- Run on the real tree before landing: my tree is main plus these devx files, and it has 0 findings.
  One narrowing was needed. walk_case_b.gd, walk_case_c.gd and walk_case_d.gd preload walk_case.gd. They are parts of a
  case, but the plan's *_case.gd pattern did not see them as cases. A name with _case_<part> now counts as a case.
  (c) finds nothing: engine/ui/editor/map_landscape.gd seeds its generator.

GATES: slot.sh 1 -- tl check --tier fast exit 0 (arch [15/15], devx.test 337/337 with 1 skipped); tl arch exit 0.

CHANGED FILES
devx/lib/arch/determinism.mjs (new), devx/lib/arch/checkers.mjs, devx/arch.rules.json, devx/test/arch.test.mjs;
STANDUP.md and REPORT.txt.

BEHAVIOUR CHANGES
The fast tier now fails on a new global-RNG call, a viewport-space query, or an unseeded generator in kernel-side code,
and on production code that loads a test case.

HAND-OFF NOTES (the night closes here)
1. WP-06-07, the hash ledger, is the next package. Tonight I compared hashes by hand
   (.tl/gate-lane/packs-before08 in this tree: 257 verb runs as of 01:16). It needs two full packs recordings,
   about 35 minutes each at k=1.
2. The case list must be kept current. A lane that adds a block runs:
   bash engine/tools/selftest.sh --blocks=<its blocks> --write-manifest
   It then commits the two .tsv files with the block. The unlisted and missing failures print this command.
3. Parallel shards: TL_SELFTEST_PAR=k under slot.sh k. Block 804 now runs balance at --jobs 2.
   Hockey invariants.many_budget read 1.034 / 1.003 ms (FAIL on a quiet machine, 01:50) and PASS twice later
   (02:15 alone, and in the 03:20 full tier). This is the owner's question 3.
