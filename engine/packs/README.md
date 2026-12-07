# House games (`engine/packs/`)

A house game is a finished game the repository keeps and gates: one folder per game, a pack exactly as `contracts/PACK.md`
defines it (`pack.json`, `scripts/`, `data/`, `tests/bot_*.gd`), loaded as `res://packs/<folder>`.
It is not a seed: a seed (`engine/seeds/`) is a small example a builder copies; a house game is played, mounted in the
village (`engine/boot/games.json`) and improved in place. Copy from a seed, not from here.
The gate step `packs` (`tl check --tier full --only packs`, `devx/lib/gate/steps/packs.mjs`) runs lint, smoke, every bot
of the manifest and invariants on every folder here with a `pack.json`; it prints found and completed and fails when they
differ. It counts verb runs, so a bot dropped from a manifest is a count drop (`tl check --tier full --expect-drop packs` says
it was meant). One game alone: `node devx/bin/tl.mjs pack check <name> [--verbs lint,smoke,bot,invariants] [--test tests/x.gd]`
(the same units, outputs in `.tl/pack-check/<name>/`). `tl play` lists the house games; `tl play hockey` plays one.
A game's difficulty ladder: section "Ladders" below.
Today: `hockey/` (`game.ice_hockey_three_against` 0.1.1, built by the Foreman on 11 Nov, record `docs/reports/JOB3-HOCKEY.md`;
since 16 Nov: possession and passing, hits, modes as data in `data/modes/` chosen by the param `mode`, a rule dial once a period).
How to play it, what it is and how it is tested: `hockey/README.md`.

[Timber Run](parkour/README.md) (`game.parkour`): a timed scaffold course with two running jumps, a low slide gate and a steep chute. Play with `tl play parkour`.

[Bumper-kart football](bumper_kart_football/README.md) (`game.bumper_kart_football`): Rocket League's Soccar (3 v 3, five minutes) in bumper karts on the pier, on RL's own car, ball and arena numbers (lane G-kart, 29-30 Nov). Play with `tl play bumper_kart_football`.

[Shield wall](shield_wall/README.md) (`game.shield_wall`): two against two with shields in a walled ring (For Honor's Brawl), on the house duel's melee core; hand-built on the night of 29-30 Nov (lane G-shield). Play with `tl play shield_wall`.

[Robot soccer](robot_soccer/README.md) (`game.robot_soccer` 0.2.0): three robots a side on hockey's rink core (a cartridge and a skin; Rocket League the reference), 3:00 and a golden goal. A fresh start plays ROOKIE; a goal must be kicked (R1, 2 Dec). Its ladder and verb matrix are read in the native lab at 100 seeds (`node engine/cores/rink/lab/pack_cells.mjs engine/packs/robot_soccer/data/robot.soccer.cartridge.json --rules engine/packs/robot_soccer/data/robot.soccer.rules.json --set ladder,matrix`); its design page is `docs/design/ROBOT-SOCCER.md`, its card `docs/design/PLAYTEST-CARDS.md`. A person's hand: unplayed. Play with `tl play robot_soccer`.

## Sound and feedback (plan 04, WP-04-05 / 11)

A game's sound is a feel sheet, `data/feel.json`: per event a class (press, light, big, whiff, win, ...) and the cues
of the kernel's sound bank it plays (`TLAudio.cues()`, heard on the sound board in the Dungeons menu), plus its loops
(a crowd bed, an engine) and its shake shares (`ctx.cameras.shake_share`). One small `scripts/sound.gd` reads it; the
game's own scripts hand it their events. `tests/bot_feel.gd` holds the sheet through the feedback ledger (`TLFeel`):
every event answered by a sound within 2 frames, a light contact without shake, a whiff with its own sound and no
burst, one cue per contact outcome. Its mix is read with `engine/tools/audio/record.sh` and `mix.py` against the table
in `docs/reports/FEEL-AUDIO-BASELINE.md`. Shield wall and biplane duel have one; half-court and bumper-kart football
are next.

## Ladders

A ladder is a game's difficulty read through a person's hand: one cell per level and hand,
`tests/bot_ladder_<level>_<hand>.gd` (hands: `idle`, then `TLHand`'s `newcomer`, `regular`, `sharp`, `perfect`; a cell
of one hand at a made-up level, as `ablnobash_regular`, is an ablation cell). Each cell is one whole match; each seed is
one run.
- **Where cells live.** In `tests/`, found by file name. Most house manifests leave them out (the `packs` step would play
  each as a whole match); `tl ladder` finds them on disk and runs them in a copy it stages under `.tl/ladder/<game>/` and
  removes after the run; the house pack is never changed. Rule `tests-reachable` (`tl arch`) fails on a bot file that
  nothing runs and on a cell whose hand is not one of the five.
- **One command.** `node devx/bin/tl.mjs ladder --pack engine/packs/<game> --list` prints the cells (no engine);
  `... --seeds N [--from N] [--cells a,b] [--par 1-3]` plays them and prints wins with a Wilson 95 % interval, the level x hand
  grid, every INVERSION (a weaker hand beating a stronger one, intervals apart) and each ORDER break (wins that fall from
  one hand to the next, intervals overlapping or apart). Each seed is one Godot: run it through the night's governor with
  k = `--par` (`bash docs/shifts/<night>/tools/slot.sh <k> <who> -- node devx/bin/tl.mjs ladder ...`).
- **Baselines are files.** `--save docs/ladders/<game>.json` writes a ladder file (`devx/lib/ladderfile.mjs`: every run's seed, result and
  hash; the commit and the pack's tree); `--merge <file> --from N` adds seeds once a stored seed still hashes as stored;
  `--compare <file>` reads a change against it ("unchanged frame for frame", "same results, state differs", or which cells
  moved); `--print <file>` is the markdown table a README pastes. Never hand-type a figure.
- **One plan for every hand.** The pilot (`tests/support/pilot.gd`) decides the same way under every hand and draws its
  own choices from a generator seeded without the hand's name; the hand changes only the fingers. A moment the pilot can
  see coming goes through `hand.tap_at(action, frame)` / `hand.release_at` (`engine/kernel/API.md`, `TLHand`), never a
  `hand.tap` on that frame (a whole reaction late) nor an early press by a guess of its own. A new ladder starts from
  `node devx/bin/tl.mjs new ladder --pack <dir> --levels a,b,c` (the house pilot's rules and one cell a pair, listed nowhere).
- **Quote hand, seeds, interval and commit** with every figure (`<wins> of <n> (<lo>..<hi>) through the <hand> hand at <level>,
  seeds <first>-<last>, <commit>`). A bot figure can fail a game or guard a regression; only a person's hand passes it.
- **hokej is read elsewhere.** Its rivals are thirdjam's native brain; a hokej figure is read in the rink lab
  (`engine/cores/rink/lab/`) with thirdjam's own hands, not through `TLHand`; `tl ladder --pack engine/packs/hokej` finds 0
  cells and says so.

## Copies and their sources (lineage)

The pack fence forbids a pack from loading another pack's scripts, so a house game reuses a base by copying it. `engine/packs/lineage.json`
(`tl.lineage/1`) names each family: a source (`engine/templates/rink_game`: hokej, arsenal_hockey, robot_soccer;
`engine/packs/duel`: shield_wall) and, per pack, its forks (a shared file it changed: a why and the source file's sha256,
CRLF read as LF, when the fork was reviewed) and absences. The fast-tier gate step `lineage` (`devx/lib/gate/steps/lineage.mjs`,
no Godot) fails when a shared file (`scripts/**`, `gen/**`, `assets/**`, the tests both have) differs undeclared, a fork
equals its source (stale) or its source moved (review and re-pin), a pack declares `"base"` outside its family, or a pack
dir not in the ledger carries half or more of a source's `.gd` files equal (an undeclared copy). Starting a house game by
copying one: add it to the ledger. Every fork's +/- lines: `.tl/last/lineage.json` after a run.
