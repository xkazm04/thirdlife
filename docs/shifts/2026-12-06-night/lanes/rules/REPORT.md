LANDABLE: R3 (lane rules, night of 6 Dec): the seeds say their keys and their level; fake runner left as is

(1) Seeds
- seed_paddle already had set_controls; it now also declares a key-less level_normal and offers it as its one level.
- seed_drive: set_controls with its 6 actions (steer, gas, reverse, brake, nitro); one level.
- seed_wall: set_controls (walk WASD, run, throw); one level.
- Lint: all three PASS. Seeds step: PASS 39/39 (through slot.sh). World: PASS 16/16, world = alone.
- Blocks (TL_QUIET=1): 110 p7, 640 dungeon (incl. dungeon.hash_alone seed_paddle), 894 and 950 all PASS. Fast tier: PASS (devx.test 356/356).

Hashes that moved: the state_hash of all three seeds. Why: the state hash covers every declared input action by name (kernel/host/statehash.gd, input part), and each seed now declares level_normal. Nothing played changed. Proof in r3-hash-parts.txt: 1800 headless played frames each, main vs tree, the hash part bodies_and_state is identical (paddle bc93a9a4c892f2ab, drive 742033372490e30a, wall 8fa55140a0454456; the wall's rng_state is equal too); only the full hash differs.
- seed_paddle bot_win_regular seed 1: 1dbba8e4... -> 64a0f9da... (re-pinned in 950 with this reason).
- seed_drive 1 a2940a17... -> 81095bcc...; seed_wall 1 5896844e... -> afdaffe0... (not pinned anywhere live; no devx/hashes ledger for seeds).
- 894 expectation: seed_paddle levels 0 -> 1.

(2) Fake runner: not done. fake-runner-core.ts is at 600/600, and the check would also fail every fake game.* fixture in Foreman's tests (game.t, game.x, game.paddle_court...), none of which call the two functions. Split I would make:
- move the WP3b header comment (~30 lines) to foreman/src/testing/FAKE-RUNNER.md;
- add fake-lint-game.ts (the check plus the grandfather ids, reading a FAKE_SAYS marker or the real calls);
- give the fixture builders (wp3b goodPack, the helpers' scripted builders) the calls or the marker in one change.

Changed: engine/seeds/{seed_paddle,seed_drive,seed_wall}/scripts/main.gd, selftest 894 and 950, lane STANDUP, r3-hash-parts.txt, REPORT.txt.
