# Robot Soccer: three robots a side on hockey's core (lane G-robot, night of 29-30 Nov 2026)

Robot soccer is the second cartridge on the rink core (docs/design/DIRECTIONS.md direction 10): thirdjam's simulation,
bots, camera and controls (the rink core, `engine/cores/rink`) carry the feel; this pack is the cartridge (a walled
football pitch, a ball for the puck, robots for skaters) and a skin. The reference game is Rocket League (3 v 3 soccar):
its tempo map and verbs are in `docs/shifts/2026-11-29-night/lanes/G-robot/PROOF-G-robot.md`.

Play it with `tl play robot_soccer` (the core must be built: `bash engine/tools/rink.sh build`).

| Key | Does |
|---|---|
| W A S D (or the arrows) | drive, camera-relative: W is away from the camera |
| the mouse | the kicking foot points at the cursor's spot on the grass (close in: held ahead) |
| left button | with the ball: kick (hold to charge: harder and higher, a chip); without: shove (hold: brace) |
| right button | with the ball: pass (hold: a lob); without: bump (a body check; fast enough, it knocks a robot over) |
| Space | jab the foot at the ball (a tackle) |
| Shift | boost (a 3 s tank that refills) |
| Ctrl | brake |
| wheel, E | dribble feint, spin |
| R | a new match |

| File | What |
|---|---|
| `data/robot.soccer.cartridge.json` | the game: `tj.cartridge/1` (made from hockey.regular by `docs/shifts/2026-11-29-night/lanes/G-robot/tools/make_cart.py` and the tuned rows file beside it) |
| `data/match.json`, `data/skin.json`, `data/view.json` | the cut and the bots' level, the words, `robots: true` (robots, ball, pitch) |
| `gen/pitch.gd` | the cartridge's rink drawn as a walled football pitch (grass, lines, walls, white goals) under the open sky |
| `gen/robot_build.gd`, `scripts/robot_view.gd` | the robots on wheels (the sim's blade is the kicking foot: two fixed-length bones) and the ball, posed from the snapshot |
| everything else | the rink_game base (`engine/templates/rink_game`), unchanged but for `scripts/main.gd`'s robot switch |
| `tests/` | the base's match, first match, skin and toys tests |
