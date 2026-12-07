LANDABLE: R2 (lane rules, night of 6 Dec): a new game says its keys and its levels (PACK.md amendment of 2026-12-07)

Acceptance
- Block 960 (TL_QUIET=1, as the gate runs it): 9/9 PASS. none / keys_only / decoys (TLVehicle.set_controls(steer, throttle) and calls in tests/ do not count) FAIL lint.game naming the missing call; both PASS + smoke clean; game.duel grandfathered = reported; a Create copy of the rink base (new game id) passes lint.game; the base run as a counted dungeon: "8 rookie,pro,all-star 0 pro" (8 controls, 3 levels, 0 script errors, pro in force).
- Lint over all 68 tracked packs: no game pack newly fails. Failures are the bad_* examples (by design), plus probe/inner and w_pile_x, which fail the same way on main.
- foreman npm test: 594 pass, 0 fail, 6 skipped. Rink blocks 803, 851, 853: PASS. tl pack check hokej: PASS, hashes 17/17 as recorded. Fast tier: PASS (devx.test 356/356, lineage 4/4).

Static vs runtime: static. Lint never runs the pack. The play verb and the dungeon refuse a pack lint fails, so the rule holds wherever a game opens, at the cost of one text scan. Its limit: it proves the call is in the code, not that the call runs by frame 1. Block 960 checks frame 1 at run time for the base (counted dungeon result line).

Built
- lint.gd: check lint.game, only for ids game.*. Errors use the existing kind "layout" (RUNNER.md lists the kinds).
- lint_tables.gd: GAME_GRANDFATHER, 83 ids from a census of every pack.json on the machine (r2-game-census.tsv). Excluded because they already make both calls: half_court, biplane_duel, bumper_kart_football, shield_wall, hokej.
- Rink base main.gd: on frame 1, set_controls and offer_levels, rows in data/keys.json. Frame 1 because levels offered before frame 0 make the exe tap the easiest level on top of HOME's pick.
- Hokej takes the base change (no fork, so 851 stays green); arsenal_hockey and robot_soccer forks re-pinned in lineage.json.
- Base stays at 5,700 lines, the e3g budget: a comment moved to README §10, new §11.
- tl new pack scaffold (devx/templates/pack) makes both calls (+ui). builder.md gets the rule.

Moved test expectation: 853 base line counts 5697->5700, 6197->6200 (the base grew 3 lines).

Other areas' files: engine/packs/hokej, engine/templates/rink_game, foreman/prompts/builder.md, devx/templates/pack, selftest 853.

Questions / next
- Seeds (seed_paddle lacks offer_levels; seed_drive, seed_wall lack both): a Foreman job from a seed fails lint until its builder adds the calls. Make the seeds call both?
- fake-runner-core.ts (600 lines, at the cap) does not mirror lint.game.
- RUNNER.md: add lint.game to the check id list.
