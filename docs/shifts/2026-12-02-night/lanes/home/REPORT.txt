Lane home, night of 2 Dec 2026. Round 3: WP-08-04 Arrive where you left, on your feet. LANDABLE (manifest rows to follow
after the Director merges main: selftest.sh --blocks=772-home-place.sh --write-manifest).

Red first (tree at a8cd92dd): 772 0/4.
- keeps: came back at the road start (-60, 0.47, 2), 40.25 m from where he left, yaw off by 147 deg.
- floor: second visit at the road start, not on the floor.
- lump: 12 cells of the lump overlapped by his capsule. Note: 60 frames of W still moved him 1.65 m on main (the
  physics pushed him out), so in this case the overlap, not the walk, is what is red.
- replay: no boot/arrive.gd.

After: PASS home.place.keeps (back at (-100.00, 3.78, 5.00), 0.00 m, yaw off 0.0 deg), .floor (feet on the floor top
y 5.00 both visits; step_near built 1 of 2 pending sections), .lump (arrived at y 4.00, lifted 3.53 m, 0 cells
overlapped, W moved 4.24 m), .replay; HOME place ok. Met.
Acceptance: home.mode (in home.) 5/5; walk. 24 passed 0 failed; world PASS 15/15 (world = alone). Met.
Whole filter home.: 235 passed, 0 failed (231 + this block's 4). tl check --tier fast: exit 0, 6/6 steps, devx.test 299/299.
(A first home. run showed 12 FAILs that were my own report folder named "r4-home." with a trailing dot, which Windows
will not create; the rerun with a proper name is the 235/0 above.)

As a person meets it (editor binary, a window, TL_EXE_MENU=1, a scratch TL_HOME_BUILD_DIR, keys: Enter on World, W, D):
run 1 started on the road (-60, 0.47, 2) and ended at (-33.05, 1.43, 3.84) facing -90 deg; run 2 started at
(-33.05, 1.43, 3.84) facing -90 deg (TL_EXE_TRACE). Stills: wp0804-run1.jpg (end of run 1), wp0804-run2.jpg (start of
run 2): the same view. Seen in them: the scripted D sidestep left him standing ON the road's fence rail (feet y 1.43);
not new, and the second start faithfully puts him back on it. Worth a look by whoever owns the walker.

Changed files
- New: engine/kernel/world/home/home_place.gd, engine/boot/arrive.gd, engine/kernel/world/home/place_case.gd (each
  with .uid), engine/tools/selftest.d/772-home-place.sh, lane stills wp0804-run1.jpg, wp0804-run2.jpg.
- Edited: engine/boot/boot.gd (the TL_EXE_START block becomes one call to arrive.gd; 597 -> 596 lines),
  engine/kernel/world/home/hook.gd (mount after the day cycle), engine/kernel/world/build/block_mesh.gd (step_near),
  engine/kernel/world/build/BUILD.md (header and file row), docs/EXE.md (one paragraph line).

Behaviour changes
- A person's World from the menu starts where the last visit ended (<home>/place.json, tl.home-place/1), never inside a
  block; with no file a road start inside blocks is lifted onto them. Written on leaving, on close, and every 3,600
  frames after a move of more than 1 m. Kept only on the ground and off stage, so leaving in flight returns you to
  where you took off.
- Off for: TL_EXE_START (wins as before), --record, --input, TL_EXE_WARM (export's warm tour), unattended starts that
  skip the menu, and anything not started by boot (the kernel's own tools). Delete place.json to start on the road.

Deviations from the plan (code wins; reasons)
- home_place is gated by a static flag set by arrive.gd (not only "build mode has a folder"): a --record visit opens
  build mode (it reads devices) but its replay does not, so without the gate a record would start elsewhere than its
  replay.
- The road start is put with from_sky false at the lifted height (the plan said true): his feet are already on the
  ground by then, and from_sky true would put a road start onto a roof built over it.
- TL_EXE_WARM added to the not-a-person conditions, so export's warmed cache never depends on a developer's place.json.
- Cases use their own visitor in the village landscape (CaseUtil.landscape), as the plan's play_fixture setup suggests.

Questions for the Director
- Contract words for tl.home-place/1 are decision 3 (contracts/BUILD.md). F13: tl arch cannot see hyphenated schemas.
- engine/kernel/world/WORLD.md:426 ("a world file does not yet keep visitor state") stays true: the place is the
  Home's, not a world file's. Left as is.
- JOURNAL line for you to add at the verdict: "WP-08-04 (home lane, 2-3 Dec): a person's visit starts where the last
  ended, never inside a block (772)".

Next three: the manifest rows for 772 after your merge; then WP-08-05 (stamps you can trust, 778) if the time box
allows; else a Q7-style second window walk of the Home's journey.

Round 3b (tree 317b9acd, main merged in): block 772's rows in the committed case list.
- bash engine/tools/selftest.sh --blocks=772-home-place.sh --write-manifest (slot.sh k=1): 4 PASS home.place.*, then
  "wrote 898 rows to selftest.manifest.tsv (1 blocks rewritten) and their weights", PASS selftest.manifest (4 cases of
  1 blocks as listed); 5 passed, 0 failed.
- Diff: selftest.manifest.tsv +4 rows (772-home-place.sh home.place.keeps/floor/lump/replay), selftest.weights.tsv +1
  row (772-home-place.sh 14). Nothing else changed.
- bash engine/tools/selftest.sh home.place: 4 passed, 0 failed.
- tl check --tier fast: exit 0, 6/6 steps (arch 13/13, devx.test 310/310: 309 pass, 0 fail, 1 skipped).
