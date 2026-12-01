# Arsenal hockey: grab a boost, get a trick on F

A house game on the rink core: **thirdjam's own Arsenal mode**, ported whole (night of 29-30 Nov 2026, lane G-arsenal;
`docs/shifts/2026-11-29-night/lanes/G-arsenal/PROOF-G-arsenal.md`). It is hokej (thirdjam's match, five against five on
90 x 45 m, first to three) with boosts lying in a lane at mid-ice; the human who skates over one gets a trick on F.
Play it with `tl play arsenal_hockey` (the core must be built: `bash engine/tools/rink.sh build`).

The code is the rink template's (`engine/templates/rink_game`, = hokej's), byte for byte, but for three small additions
named below. The game is its data: `data/arsenal.cartridge.json` is thirdjam's
`Game/Content/Cartridges/modes/hockey.mode.arsenal.cartridge.json`, verbatim.

## Lineage (held by the gate, not by this page)

The "byte for byte" above is held by `engine/packs/lineage.json`: arsenal_hockey is in the family of `engine/templates/rink_game` with hokej and
robot_soccer. Every shared file (`scripts/**`, `gen/**`, `assets/**`, the tests both have) equals the template's, or is a
declared fork with a why and the template file's sha256 at review (today `scripts/main.gd`, `scripts/match_view.gd`,
`scripts/rink_toys.gd`). `tl check --tier fast --only lineage` fails on any other difference, on a fork the template moved
under (review and re-pin), and on a stale fork; its report (every fork's +/- lines) is `.tl/last/lineage.json`.
`pack.json` declares `"base": "rink_game"`, so lint counts only this pack's own game lines, not the template's.

## How to play

| Key | Does |
|---|---|
| W A S D (or the arrows) | skate, camera-relative: W is away from the camera; while S is held its direction stays the camera's of the moment you pressed it |
| the mouse | the stick points at the cursor's spot on the ice |
| left button | with the puck: shoot (hold to charge, fires on release); without: cross-check (hold: brace) |
| right button | with the puck: pass (hold: saucer); without: body check |
| Q | pass. Middle button, mouse 4: cross-check |
| Space, wheel, E | poke, deke, spin |
| **F** | **the trick you hold** (the plate over the radar names it: SHOTGUN, HIP CHECK, SHIELD or SLOW PUCK; three uses, 3 s apart) |
| Shift, Ctrl | sprint, brake |
| R | a new match |
| 1-4 | team signals: defend, space, pass to me, praise |

**The boosts**: glowing pickups in the middle lane of the rink (70 x 14 m), up to four of each kind: speed (x1.5 for 5 s)
and precision (x2 for 8 s). The bots take them too. The human who takes one while he holds no trick gets one of four:

| Trick | Press F | What it does |
|---|---|---|
| Shotgun | with the puck | shoots at once, 1.5x faster; every standing skater within 1 m of the puck's path goes down |
| Hip check | near a man | your next check lands from a standstill, knocks him down longer and pushes him 3 m |
| Shield | any time | for 6 s checks and lifts on you fail (a poke still takes the puck) |
| Slow puck | then pass or shoot | the puck travels at half speed for 2 s, then wakes up |

## Files

| File | What |
|---|---|
| `data/arsenal.cartridge.json` | thirdjam's Arsenal mode, verbatim (the game) |
| `data/arsenal_gym.cartridge.json`, `data/gym.json` `cartridge` | the gym's ice: the same cut without boosts and tricks (one body, nothing else) |
| `data/match.json` | the cartridge and the bots' level until HOME picks one (pro, as thirdjam's mode) |
| `data/skin.json` | the title, the HOME lines, the team names, the level words |
| `scripts/**`, `gen/**`, `assets/**` | the rink template's, byte for byte, but: `main.gd` puts the frame's snapshot and the figures in `ctx.root` metas `rink_snap` / `rink_view` for the pack's tests, and opens `gym.json`'s own cartridge in the gym; `match_view.gd` draws a poke at open ice (`_open_poke`: thirdjam draws the poke only when it meets a carrier, so Space on open ice showed nothing); `main.gd` `_assist` (step 5) keeps a Space pressed in the poke's cooldown up to 8 frames and fires it when the poke is ready, holds a shot let go with the puck behind him or in the shot's cooldown up to 12 frames, and `_shot_answer` says a refused shot's reason on the hint line; `rink_toys.gd` draws the boost beacon lower and smaller than thirdjam's (0.8 / 0.5 / 0.6 m against 1.25 / 0.8 / 1.0) |
| `tests/bot_gym.gd` | stair step 1: one skater, the game's camera, every key's answer in frames, the tempo rows against thirdjam's, the figure's defects every frame against hokej's on the same drill |
| `tests/support/player.gd`, `tests/bot_ladder_<level>_<hand>.gd` | the hand-limited player (TLHand: idle, newcomer, regular, sharp, perfect) through the keys, at rookie, pro and all_star; `tl ladder --pack engine/packs/arsenal_hockey` (not in the manifest: tl ladder finds them on disk and stages a copy at `.tl/ladder/arsenal_hockey/`; `--against last` gives before -> after) |
| `tests/bot_match_hand.gd`, `bot_first_match.gd`, `bot_skin.gd`, `bot_toys.gd`, `bot_header.gd`, `bot_hint.gd` | the template's carried tests |
