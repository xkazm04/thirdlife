# Ladders: how hard each game is, per level and per hand

One file per game, written only by `tl ladder --save` / `--merge` (WP-05-01, WP-05-02), never by hand. Baselines of
WP-05-05, read on 6 Dec 2026 at main `63c87f95` (clean tree, `dirty: false`) on a machine the owner confirmed quiet, par 2.

| File | Cells | Seeds a cell |
|---|---|---|
| `half_court.json` | 15 (rookie, pro, allstar x idle, newcomer, regular, sharp, perfect) | 20; the six band cells 40 |
| `bumper_kart_football.json` | 15 level cells + 8 ablation cells (regular hand, one mechanic off or alone) | 20; band cells 40; ablation 12 |
| `shield_wall.json` | 20 (levels 0-3 x five hands) | levels 0-1: 20, levels 2-3: 12; band cells 40 (level 3: 32) |

## Reading a file
- Each cell: wins of n with a Wilson 95 % interval, every seed's hash and result. `head` and `pack_tree` say what was
  measured: a later rule change in the pack makes the file a "before".
- Print it: `tl ladder --pack engine/packs/<pack> --print docs/ladders/<pack>.json` (the tables in each pack's README).
- Check it still holds: `tl ladder --pack <dir> --seeds 2 --cells <cell> --compare docs/ladders/<pack>.json` prints
  `unchanged frame for frame` when the game plays as it did (half-court rookie_idle did, 6 Dec).
- Extend it: `--from 21 --seeds 20 --cells <a,b> --merge <file>` adds seeds 21-40.
- A figure is the hand's, not a person's: the pilot knows the game; the newcomer row is an upper bound on a real newcomer.

## Against the working bands (plan 05 section 3; whether they are the house bands is the owner's decision 1)
Per 20 seeds. Easy, middle, top = rookie, pro, allstar (kart, court) and levels 0, 1, 3 (shield wall).

| Band cell | Working band | half_court | bumper_kart_football | shield_wall |
|---|---|---|---|---|
| easy x newcomer | at least 10, aim 14-18 | 15 (in) | 14.5 (in) | 20 (above the aim) |
| middle x regular | 8-12 | 10 (in) | 15 (above) | 18.5 (above) |
| top x sharp | 3-7 | 1 (below) | 14.5 (above) | 19.4 (above) |
| idle, easy level | at most 5 | 0 (in) | 7.5 (above) | 0 (in) |
| idle, levels above | at most 2 | 0, 0 (in) | 8 and 10.5 (above) | 0, 0 (in) |
| order within a level (no fall of 4 or more) | | holds (largest fall 3: pro sharp 17 to perfect 14) | holds | holds |

What it says, without tuning (this package tunes nothing):
- **Half-court** is in band except its top: ALL-STAR beats every hand, 1 of 20 for the sharp hand.
- **The kart's rivals barely play**: a car that does nothing wins 8 of 20 at pro and 10.5 of 20 at allstar, and the
  sharp hand wins 14.5 of 20 at allstar. Its levels do not climb. Ablation: without boost 2 of 12, boost alone 10 of 12.
- **Shield wall is easy for any hand that acts**: the regular hand wins 18.5 of 20 at level 1, sharp 31 of 32 at level 3;
  only the newcomer finds level 3 hard (6 of 12). An idle hand never wins.
