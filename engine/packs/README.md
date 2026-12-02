# House games (`engine/packs/`)

A house game is a finished game the repository keeps and gates: one folder per game, a pack exactly as `contracts/PACK.md`
defines it (`pack.json`, `scripts/`, `data/`, `tests/bot_*.gd`), loaded as `res://packs/<folder>`.
It is not a seed: a seed (`engine/seeds/`) is a small example a builder copies; a house game is played, mounted in the
village (`engine/boot/games.json`) and improved in place. Copy from a seed, not from here.
The gate step `packs` (`tl check --tier full --only packs`, `devx/lib/gate/steps/packs.mjs`) runs lint, smoke, every bot
of the manifest and invariants on every folder here with a `pack.json`; it prints found and completed and fails when they
differ. `tl play` lists the house games; `tl play hockey` plays one.
A difficulty ladder (`tests/bot_ladder_<level>_<hand>.gd`) runs with `tl ladder --pack engine/packs/<game> --seeds N`. Most house
manifests leave the cells out (the `packs` step would play each as a whole match); tl ladder finds them on disk and runs them
in a copy staged at `.tl/ladder/<game>/<game>` whose manifest names them; the house pack is never changed. It prints the
level x hand grid, the ablation cells apart, every INVERSION (a weaker hand beating a stronger one at a level, 95 % Wilson
intervals disjoint) and, with `--against last|<file>`, each cell before -> after; every run writes `.tl/ladder/<game>/last.json`.
Each seed is one Godot: launch it through the governor with k = `--par` (`bash docs/shifts/2026-11-29-night/tools/slot.sh <k> <who> -- node devx/bin/tl.mjs ladder ...`).
Today: `hockey/` (`game.ice_hockey_three_against` 0.1.1, built by the Foreman on 11 Nov, record `docs/reports/JOB3-HOCKEY.md`;
since 16 Nov: possession and passing, hits, modes as data in `data/modes/` chosen by the param `mode`, a rule dial once a period).
How to play it, what it is and how it is tested: `hockey/README.md`.

[Timber Run](parkour/README.md) (`game.parkour`): a timed scaffold course with two running jumps, a low slide gate and a steep chute. Play with `tl play parkour`.

[Bumper-kart football](bumper_kart_football/README.md) (`game.bumper_kart_football`): Rocket League's Soccar (3 v 3, five minutes) in bumper karts on the pier, on RL's own car, ball and arena numbers (lane G-kart, 29-30 Nov). Play with `tl play bumper_kart_football`.

[Shield wall](shield_wall/README.md) (`game.shield_wall`): two against two with shields in a walled ring (For Honor's Brawl), on the house duel's melee core; hand-built on the night of 29-30 Nov (lane G-shield). Play with `tl play shield_wall`.

## Copies and their sources (lineage)

The pack fence forbids a pack from loading another pack's scripts, so a house game reuses a base by copying it. `engine/packs/lineage.json`
(`tl.lineage/1`) names each family: a source (`engine/templates/rink_game`: hokej, arsenal_hockey, robot_soccer;
`engine/packs/duel`: shield_wall) and, per pack, its forks (a shared file it changed: a why and the source file's sha256,
CRLF read as LF, when the fork was reviewed) and absences. The fast-tier gate step `lineage` (`devx/lib/gate/steps/lineage.mjs`,
no Godot) fails when a shared file (`scripts/**`, `gen/**`, `assets/**`, the tests both have) differs undeclared, a fork
equals its source (stale) or its source moved (review and re-pin), a pack declares `"base"` outside its family, or a pack
dir not in the ledger carries half or more of a source's `.gd` files equal (an undeclared copy). Starting a house game by
copying one: add it to the ledger. Every fork's +/- lines: `.tl/last/lineage.json` after a run.
