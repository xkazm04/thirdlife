Lane robot, night of 2 Dec 2026. Round 1: WP-01-03 + WP-01-02 (landable). Worktree n1202-robot on 5ccd2118.

ACCEPTANCE
WP-01-02 (the lab reads a pack's cartridge)
- pack_cells.mjs on hokej hockey.regular, rookie.regular.x-idle, seeds 1-200: 60.5 +-3.5 %. That is K8's 60.5 %
  (HOCKEY-BALANCE.md:392) to the match: MET (evidence/lab/acceptance.k8-idle-repro.txt).
- rink.sh balance-thirdlife --parity: PASS, 12 cells, 600 of 600 matches and 43 gym probes hash-equal: MET.
- selftest.sh rink: 57 PASS, 3 FAIL on the first run. stale_lab and concurrent failed because my own lab run held
  rinklab-thirdlife.exe open; both PASS re-run with the lab idle. rink.recipe.one_tree FAILS here: the worktree has no
  godot-cpp or api dump. That is environment, not this change. NOT fully met in this tree.
- check-cartridge robot pair --defects, 100 seeds: the planning hand is valid (clone_mismatch 0 of 189,854).
- Baselines, 100 seeds a cell, 46 cells: the ladder (7 hands x 3 levels), the matrix at pro, and 5 playtester cells
  (evidence/lab/robot_soccer.main.txt and .json).
- Does the lab reproduce F4? Only in part. Walked-in goals: yes (about 1 goal in 10, both hands). The dead kick:
  through thirdjam's regular playtester, yes (x-shoot +0.0 +-4.0 pp, -1.12* goals). Through the planning hand, no:
  x-shoot costs -31.0* +-4.9 pp, so T2's matrix bar is already met on main. The dead tackle: yes in both hands.
  The plan says the Director re-decides WP-01-04 before it runs.
- Not run: Arsenal's ladder and --toys check (Arsenal is below the cut line; the lab budget went to robot soccer).
WP-01-03 (the design page)
- docs/design/ROBOT-SOCCER.md: the method lines, pillars, loop, the verb table with today's status, the measured
  section, targets and ledger. Every figure names its hand, seeds and path. git grep --no-index "KILL IF": 4 lines. MET.

GATES
- tl check --tier fast: 6/6 PASS (devx.test 276/276), run twice.
- No pack file changed, so the one-pack gate was not run.

CHANGED FILES (all new)
engine/cores/rink/lab/pack_cells.mjs; docs/design/ROBOT-SOCCER.md; docs/plans/week-2026-12-01/evidence/lab/*;
lane STANDUP.md and REPORT.txt. No behaviour change to any game.

FINDINGS FOR THE DIRECTOR
1. WP-01-04's premise holds for thirdjam's scripted hand but not the planning hand. Run R1 anyway (it closes the
   walk-in, T2's first half), or re-decide?
2. T4's knockdown row already fails on main: 3.22 (planning regular), 4.67 (thirdjam regular) at pro.
3. The lab's hands are much stronger than TLHand through Godot: the planning hand wins 96-99 % at pro.
4. Instrument: only-deke cannot be read (the planning hand's feint needs the shot verbs).
5. selftest 804 rebuilds rinklab-thirdlife.exe, so it collides with any running lab on Windows. The rebuilt exe
   plays pro.regular hash for hash (100 of 100).
6. The CPU overrun at 00:01: my run used 2 lab processes. The other 6 were n1202-gate's balance.mjs (default --jobs 6,
   probably the rink.recipe.parity selftest case).
7. R1 prep is kept out of the tree, under .tl/robot/r1/. bot_first30 baseline on main's pack (newcomer, rookie):
   seeds 1 and 3 kick within 1,800 frames; seeds 2 and 4 do not.

NEXT: WP-01-04 (R1) after the Director's ruling; WP-01-05 (R2); the hammer (R3).
