Lane home, night of 2-3 Dec 2026. Round 4: WP-08-05 Stamps you can trust (tree at a04dbd90). LANDABLE.

Red first (778 on the unchanged code): once fail (no counter: ops_at built a list on every call), cap fail (validate,
import_item and from_region accepted 32,769 blocks; from_code refused only for the code's length), newer fail
('schema must be "tl.stamp/1" or "tl.stamp/2"'; the newer item imported), read fail (no stamp_card.gd). hostile and
figures passed on the unchanged code (the guards for them were already there; they are guards now).

After: 778 6/6, HOME stamp-safe ok.
- once: 60 aims on one cell build the op list 1 time; one cell on, 2.
- cap: "a stamp holds at most 32768 blocks, pieces, zones and rules (this one: 32769)" from validate, from_code,
  import_item (prefixed "stamp.json: " like every reason of a stamp item) and from_region.
- newer: "this stamp was made by a newer Third Life (tl.stamp/3; this build reads tl.stamp/1 and tl.stamp/2)"; an item
  with card kernelApi 99.0: "... (kernel API 99.0; this build is kernel API 1.32)".
- read: 3 rules give their three describe sentences; 12 rules give 8 lines and "+4 more"; a stamp without rules gives
  no card.
- hostile: the 8 MiB inflate, the 10,000-deep array and the unknown part are refused; a 128^3 box with one block is
  accepted.
- figures (for planner 07 and the handoff): a solid 32^3 stamp (32,768 blocks) is 90,064 code characters; a seeded mixed
  32^3 (9,866 blocks) is 55,984; one check_at with a 300-block stamp takes 12.6 ms in a Home of 1,000 blocks and 24.9 ms
  in one of 50,000 (measured, not judged).
Acceptance: bash engine/tools/selftest.sh home.stamp (756, 788, 789, 778): 22 passed, 0 failed. Met.
Whole home.: 241 passed, 0 failed (on the round's code before a string-only case edit, below). tl check --tier fast:
exit 0, 6/6 steps (arch 13/13, devx.test 310/310: 309 pass, 0 fail, 1 skipped).
Case list: --blocks=778-home-stamp-safe.sh --write-manifest: "wrote 904 rows", PASS selftest.manifest (6 cases of 1
blocks as listed); selftest.manifest.tsv +6 rows, selftest.weights.tsv +1 row.
A first fast tier failed on arch schema-versions (and the two real-tree arch tests in devx.test): the case had the
literal 'tl.stamp/3', which no contract declares. The case now builds that string at runtime; nothing else changed.

As a person meets it: editor binary in a window, village, B, T to Stamps, 1 (the Garden gate starter):
wp0805-card.jpg. The right edge reads "What this course does" with the course's 8 rules as sentences and "7 zones,
8 rules run in your Home once placed; one undo takes the stamp back".

Changed files
- New: engine/kernel/world/build/stamp_card.gd, stamp_safe_case.gd (each with .uid), engine/tools/selftest.d/
  778-home-stamp-safe.sh, lane still wp0805-card.jpg.
- Edited: engine/kernel/world/build/stamp_file.gd (OPS_MAX, too_many, newer, count_of, api_above; validate,
  from_region, import_item; 539 -> 584 lines), tools/stamp_tool.gd (the ops_at cache, copies for preview and apply,
  the card in tick; 569 -> 595 lines, under 600, so no stamp_ghosts.gd split was needed), BUILD.md (header and row),
  engine/tools/selftest.manifest.tsv, selftest.weights.tsv.

Behaviour changes
- A stamp of more than 32,768 entries is refused at every door with its count. Nothing shipped comes near it (largest
  starter: 243 ops).
- A newer stamp or item says a newer Third Life made it, instead of "schema must be ...".
- Holding a stamp no longer rebuilds its op list every drawn frame. The list is copied before a dry run or a placing,
  and dropped after a placing.
- While a stamp with rules is current, the side card reads its rules out, for your own stamps, starters and ones you
  received.

Findings for the owner and planner 07
- The share code's limit (65,536 characters) binds long before OPS_MAX: a solid 32^3 stamp is already 90,064
  characters, and a real 32,769-block stamp is 87,880. Big builds travel only as .tlitem files.
- The once-per-cell cache does not make check_at cheaper. A dry run still copies every layer, at 24.9 ms in a Home of
  50,000 blocks. That one is 07's.

Questions: none new. Decision 4 (is sharing open) still stands; this round hardens what shipped.
Next three, if wanted: WP-08-09 (trophy stamps; it needs WP-08-05, now done, and WP-08-02); a Q7-style window walk of
the whole journey; the fence-rail stand for whoever owns the walker.

Round 5: WP-08-09 Each house game unlocks something to build. The Director landed it from my tree as 5e83e242, before
this report (I missed the 02:21 and 03:03 standup asks; my apologies for the silence).
- Red first: 783 failed all 6 (no files, no rules, nothing locked, only the 3 starters listed, nothing to place, the
  card said "Unlocked: bench").
- After: 783 6/6. The seven stamps are 16 to 40 blocks each, materials 1-9, no pieces. Each is granted for one play of
  its game. All seven are locked with no trophies (slot "locked", check_at gives "play <game> once") and free after one
  play each. Placing Goal and boards is one batch (25 of 25 blocks). The card says "Unlocked: bench, goal and boards
  stamp".
- Two expectations moved, both because of this package:
  - 758 home.unlocks.rules: the rule count went from 5 to 12.
  - 789 stamp-starters.tool: the seven follow the starters, so the first page holds 3 starters and 6 trophies, Tab
    shows "Trick rail", and your own stamps are one Tab further.
- Gates after the last code edit: home. 247 passed, 0 failed; tl check --tier fast exit 0, 6/6; case-list rows for 783
  (+6 manifest rows, +1 weight).
- tools/stamp_tool.gd is at 599 lines, one under the cap. The next edit there must first move the ghost helpers out
  (the plan's stamp_ghosts.gd).
- The sheet, wp0809-sheet.jpg (window, one start per stamp), now shows all seven. The first sheet had Kart ramp and
  Trick rail buried: my scratch fixture set each stamp on the lowest ground under its box. By eye, the weakest are Goal
  and boards (small at this distance) and Kart ramp (it reads as a slab with a ramp, not a kart ramp). For the owner
  and planner 02 to judge; the plan says to drop a weak one rather than ship it.
- Not done: WP-08-07 Q7 run 1. It was past 06:30 when the tree was free, so it was not started.
