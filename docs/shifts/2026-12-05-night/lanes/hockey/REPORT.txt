LANE hockey, night of 5 Dec: the old hockey's frame budget (invariants.many_budget, 1.0 ms)

WHERE THE TIME WENT (instrumented smoke, seed 1, 3600 frames, us per frame, busy machine; instrumentation removed)
  frame 1405; TLBiped physics 569, of which the rig pose (set_locomotion + tick) 303, move_and_slide 105, floor ray 71;
  brain.think 217; TLHud 35; every other pack part 35 or less. Plus the skeleton update the pose dirties each tick (not timed).

WHAT WAS TRIED AND SET ASIDE
  Value-identical rig hoists (bone index and rest rotations cached in TLRigNode, one skating stride built instead of two)
  and a reused floor ray in TLBiped: hashes identical, but the alternating A/B under load showed no clear gain
  (ab1 in AB.tsv: main 1.363/1.368/1.241/1.394, tree 1.349/1.322/1.348). Not in this diff; kept in the lane's .tl/hk/.

THE CHANGE (plan 07 WP-07-07 step 3: "skipping drawing-only work in a headless run with no bot")
  - engine/kernel/api/tl_biped.gd: `pose_rig: bool = true` (KERNEL_API 1.33); false skips _tick_rig (set_locomotion,
    clip clock, rig tick, grip fit). Default path unchanged.
  - engine/packs/hockey/scripts/main.gd: pose_rig = not ctx.headless or ctx.mode == "bot" (nothing hashed reads the
    pose: rink_api.pose_sticks already skips headless). pack.json kernelApi 1.13 -> 1.33.
  - engine/kernel/runner/manifest.gd 1.32 -> 1.33; engine/kernel/API.md (row in section 6); docs/generated/* by `tl arch --index`.
  Said plainly: this makes the headless idle run cheaper, not the windowed game (win.hockey in the ledger keeps that visible).

ACCEPTANCE
  A/B (ab2, one slot k=1, alternating, cpu % before/after beside each), frame p50 ms:
    main 1.335 (71/82)  1.303 (52/71)  1.357 (100/82)  1.140 (96/77)
    tree 0.937 (68/55)  1.089 (80/79)  0.952 (62/73)   0.971 (65/100)
  ab3 (23:31-23:36, same way):
    main 1.176 (87/59)  1.128 (100/90) 1.059 (80/73)   1.111 (72/76)
    tree 0.829 (67/100) 0.788 (71/65)  0.780 (83/97)   0.801 (94/90)
  ab3: tree under 1.0 in 4 of 4 (mean 0.800 against main 1.119, -28 %). ab2: tree under 1.0 in 3 of 4; the miss (1.089, p99 3.94) ran at 80 % cpu. Main read 1.30-1.36 in the same window against
  1.05-1.15 quiet: load adds about 20 %. Pack check run: tree 0.923 (gate tree, engine = main, 22:16: 1.137).
  Hashes: pack check hockey PASS found 59 completed 59; all 59 units (56 bots, smoke, invariants) identical in hash and
  frames to the gate tree's run of main's engine (hashes-main.tsv, hashes-tree.tsv). Idle d3398e69, bot_hockey bcc1f5dc in all 24 A/B runs.
  Fast tier PASS (arch 15/15, devx.test 336 pass 0 fail 1 skipped, foreman.typecheck, lineage).
  Kernel blocks (TL_SELFTEST_PAR=1): 280-walk 14/14, 300-rig 2/2, 330-bugfix-rig 7/7, 680-hockey-mechanics 21/21;
  PASS selftest.manifest (44 cases of 4 blocks as listed).
  World step (tl check --tier full --only world): PASS world [15/15] 15 games, world = alone; hockey bcc1f5dc@5256 (299 s).

PROCESS NOTES
  The first fast tier ran outside slot.sh (devx.test is a heavy node run); the second went through it.
  One `git checkout -- engine/rigs/tl_rig_biped.gd` reverted my own instrumentation edit (a write git command; no other).

QUESTIONS
  Is the headless-idle skip acceptable as the fix of decision 3, given it does not make the windowed game cheaper?
  KERNEL_API 1.33 may collide with other lanes tonight.

NEXT
  1. A quiet-window reading of main and tree (3 each). 2. The rig hoists as a windowed-cost package with rig./duel checks.
  3. brain.think (217 us) per-tick allocations.
