WP-01-02 evidence (lane robot, night of 2 Dec 2026). Read on worktree n1202-robot at 5ccd2118 (main) plus the
uncommitted instrument engine/cores/rink/lab/pack_cells.mjs. Every figure names its hand and its seeds; nothing here
is a person's hand.

Files
  acceptance.k8-idle-repro.txt      pack_cells.mjs on hokej's hockey.regular, rookie.regular.x-idle, seeds 1-200:
                                    60.5 +-3.5 %, K8's figure (docs/design/HOCKEY-BALANCE.md:392) to the match
  acceptance.parity.txt             rink.sh balance-thirdlife --parity: PASS, 600 of 600 matches hash-equal
  acceptance.selftest-rink.run1.txt selftest.sh rink, first run (57 PASS, 3 FAIL; see the lane report for why)
  robot_soccer.check-cartridge.main.txt
                                    rink.sh check-cartridge robot.soccer pair --defects --seeds 100 --plan-seeds 20
                                    on main (WP-01-02 step 2 and WP-01-04's red first)
  robot_soccer.main.txt / .json     pack_cells.mjs robot.soccer pair, --set ladder,matrix,+ the playtester's
                                    pro.regular.x-shoot/x-poke/x-lift/x-check/x-lift+check+poke, seeds 1-100

Commands (all through docs/shifts/2026-12-02-night/tools/slot.sh with k = lab processes)
  node engine/cores/rink/lab/pack_cells.mjs engine/packs/hokej/data/hockey.regular.cartridge.json --set rookie.regular.x-idle --seeds 1-200 --jobs 1
  bash engine/tools/rink.sh balance-thirdlife --parity --jobs 1
  bash engine/tools/rink.sh check-cartridge engine/packs/robot_soccer/data/robot.soccer.cartridge.json --rules engine/packs/robot_soccer/data/robot.soccer.rules.json --defects --seeds 100 --plan-seeds 20 --jobs 3
  node engine/cores/rink/lab/pack_cells.mjs engine/packs/robot_soccer/data/robot.soccer.cartridge.json --rules engine/packs/robot_soccer/data/robot.soccer.rules.json --set ladder,matrix,pro.regular.x-shoot,pro.regular.x-poke,pro.regular.x-lift,pro.regular.x-check,pro.regular.x-lift+check+poke --seeds 1-100 --jobs 3

Not run: Arsenal's ladder and --toys check (WP-01-02 step 3, second half). The brief puts the Arsenal packages below
the cut line, and the machine's lab budget went to robot soccer.

selftest rink, second read (acceptance.selftest-rink.run2-804.txt): rink.recipe.stale_lab and rink.recipe.concurrent
PASS when no lab of this lane is running. In the first run they failed because the robot lab run held
rinklab-thirdlife.exe open, so their rebuild could not link. rink.recipe.one_tree still fails in this worktree (no
godot-cpp or api dump: "bash engine/tools/rink.sh build"), which is environment, not code. Their restore rebuilt
rinklab-thirdlife.exe with new bytes; pro.regular at 100 seeds on the rebuilt exe matches the table's raw lines hash for
hash (100 of 100).

Instrument note: the planning hand's shots need `tap` or `charge` and its feint needs the shot verbs (lab_plan.cpp
Allowed), so -only=shoot and -only=deke play only-none match for match. pack_cells groups only-shoot as
shoot+tap+charge. only-deke+tap is still identical to only-none and is not read.
