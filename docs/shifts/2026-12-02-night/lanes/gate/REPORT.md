LANDABLE: WP-06-01+04 (manifest refresh), lane gate, night of 2 Dec, round 1b (on top of a56aafc0 + merge 77d725d4)

REFRESH
- Main added three blocks: 769-home-settings, 777-home-trophies and 950-hand-timed. None of them has a "# needs:" line,
  and none opened a window (the TL_WINDOW_LOG stayed empty). They are the only selftest.d changes between a56aafc0 and
  77d725d4.
- slot.sh 1 gate -- bash engine/tools/selftest.sh --blocks=769-home-settings.sh,777-home-trophies.sh,950-hand-timed.sh --write-manifest
  -> "selftest: wrote 894 rows to selftest.manifest.tsv (3 blocks rewritten) and their weights",
     "PASS selftest.manifest  (20 cases of 3 blocks as listed)", "selftest: 21 passed, 0 failed". Exit 0.
  The list now has 894 rows (874 + 4 + 3 + 13), and selftest.weights.tsv gained 3 rows.
- The proof run's four shard records (p2-s1..4), judged again against the new list: PASS (212/191/211/260 cases as listed).

THE DIRECTOR'S NOTE: THE CHECK NOW NAMES THE COMMAND
- FAIL selftest.manifest.unlisted now ends with the exact command, block names filled in. Seen on a list missing one row:
  "1 case(s) ran and are not in m-test.tsv: home.settings.cap (769-home-settings.sh); to add them, run their blocks
  alone: bash engine/tools/selftest.sh --blocks=769-home-settings.sh --write-manifest"
- FAIL selftest.manifest.missing names the same command for the blocks involved.
- --write-manifest now also drops the rows and weights of blocks that no longer exist, so a renamed or removed block
  is fixed by one run.
- selftest.d/README.md has a short "Adding a block or a case" paragraph: run your blocks with --write-manifest and commit
  the two .tsv files with the block.

GATES
- slot.sh 1 gate -- bash engine/tools/selftest.sh gate. -> 13 passed, 0 failed (the 7 existing gate.* cases of 350, plus
  gate.manifest_ok/_missing/_unlisted/_duplicate and gate.shard_union/_trailer). Exit 0.
- slot.sh 1 gate -- node devx/bin/tl.mjs check --tier fast -> exit 0: arch [13/13], assets 4/4, cards 3/3,
  devx.test [310/310] (309 pass, 1 skipped, 24 files), foreman.typecheck clean, lineage 4/4.
- node devx/bin/tl.mjs arch -> exit 0, 13 PASS.

CHANGED FILES (since 77d725d4)
engine/tools/selftest.manifest.tsv (+20), selftest.weights.tsv (+3), selftest.plan.mjs (writeCommand, rewrite drops gone
blocks, the CLI write takes the blocks dir), selftest.sh (1 line: it passes the blocks dir to write), selftest.d/README.md
(1 paragraph); docs/shifts/2026-12-02-night/lanes/gate/STANDUP.md and REPORT.txt.

BEHAVIOUR CHANGES: only the failure text and the dropping of rows for gone blocks. No verdict and no count changes.

ROUND 1 (already committed as a56aafc0): WP-06-01 has 4 shards at 213/192/212/261 passed, 0 failed, each with
PASS selftest.manifest. WP-06-04 has flaky + check + p1_limits at 22/22.

NEXT: WP-06-05 from .tl/gate-lane/draft (kernel.mjs and kernel-shards.test.mjs, 11 tests), then WP-06-06.
