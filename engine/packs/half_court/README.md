# Half-court 3 v 3 (house game, `game.half_court`)

Street basketball under the viaduct arches. You (the green ring) play with Mags and Dex against Crane, Pip and Moss.

- **Rules:** FIBA 3x3, played to 11 (a street game) or until 4:00.
  - A basket inside the arc is 1 point, from beyond it 2.
  - The shot clock is 12 s.
  - After a basket the other side inbounds from under the rim.
  - After a steal or a defensive rebound the ball must go back past the arc before a shot. Until then Space is a pump
    fake, and the key strip says so.
- **Verbs:** NBA Jam's three buttons.

Rebuilt by hand on the night of 29-30 Nov 2026 (lane G-court), replacing the Create game `n_court_taught` v0.1.11. The
teardown, the reference rows and every figure are in
`docs/shifts/2026-11-29-night/lanes/G-court/PROOF-G-court.md`.

Play it with `tl play half_court`. The level of the rivals is the param `level` (0 ROOKIE, 1 PRO, 2 ALL-STAR), or keys
1 2 3 at 0:0 in the first ten seconds and after the end. 0.2.2 (WP-01-10, the first match): you start at ROOKIE; a win
offers the next level on Enter; hold R to start a match again (a tap does nothing); a tie at the horn says "NEXT BASKET
WINS"; drills stage their rivals at PRO (`drill_level`) whatever the match level.

| Key | Does (the key strip bottom left always says what each key does now) |
|---|---|
| W A S D (or the arrows) | move; W is toward the hoop |
| Shift (held) | turbo: faster, a higher jump. The bar (top left) lasts 3 s and refills when you rest |
| Space with the ball | shoot: hold, and let go at the top of the jump (perfect within 3 frames of the top) |
| a tap of Space with the ball (let go within 9 frames, 0.15 s) | pump fake: a guard who bites jumps; then shoot past him |
| Shift + Space near the rim (up to 4.2 m) | dunk |
| Space while running in close (2.4 m) | layup |
| Space without the ball | jump: block a shot (jump with the shooter), take a rebound |
| Q (or E, right mouse) with the ball | pass: to the mate you steer toward, else the most open one |
| Q on offence without the ball | call for the ball |
| Q on defence | steal: a reach at the carrier near you (a ball turned away from you is shielded) |
| Shift + Q | shove: knocks a man down for about a second; a carrier drops the ball. It costs 30 % of the turbo bar |
| R | a new match (after the end) |

## How it is built
- **The simulation is the game's own** (direction 8): `scripts/sim_base.gd` holds the state and helpers,
  `scripts/sim_ball.gd` the ball, and `scripts/sim.gd` the frame, the bodies, the verbs and the rules.
  - Six bodies and a ball are plain numbers, stepped once a frame from one intent each.
  - No physics body is used, so it is deterministic and a game in a world plays as it does alone.
- **One brain for the five bots** (`scripts/brain.gd`, its defence in `scripts/brain_def.gd`): the human's mates at PRO, the rivals at the chosen level. A level
  differs only in clumsiness: how late it sees, how often it re-plans, how wrong its jump and its release are, how loose
  it guards, how often it bites on a pump fake. No level shoots better than the shot is worth: every
  level's `aim` is at most 1.0 (ALL-STAR's 1.05 went to 1.0 on 7 Dec; the sheets hold it).
- **Rivals you can read** (WP-05-07, `brain` and the `levels` rows in `data/tuning.json`; the experiments and their
  figures are in `docs/ladders/half_court.ledger.md`):
  - a reach you can see coming: a defender reaches or shoves only after you have been inside his reach for
    `brain.tell_f` 20 frames (a third of a second: he sits on you first). A man who means to shove runs at you on turbo
    for that whole count.
  - a pump fake works: a defender sees your fake as late as he sees a shot (`react_f`) and jumps at it with his level's
    `bite`: ROOKIE 0.7, PRO 0.35, ALL-STAR 0.1. The same rule holds for your mates against the rivals' fakes. On a
    cleared ball a fake is Space let go within `shoot.fake_before_f` (9 frames: a person's tap is 4 to 9; it was 3 until
    7 Dec, quicker than any finger); before the clear every Space is a fake.
  - nobody parks: every `brain.spot_f` 90 frames a man without the ball looks for a spot again and never picks the one
    he stands on, so he cuts and his guard goes with him.
  - harder rivals help, and the pass answers it (WP-05-08): when you beat your own guard inside `brain.help_d` 7 m
    of the rim, the nearest free rival steps into your line with his level's `help` (ROOKIE 0, PRO 0.5, ALL-STAR 0.9)
    and the man he left goes to the nearest open spot inside the arc. The defence lives in `scripts/brain_def.gd`.
- **The view** (`scripts/view.gd`) draws the figures (TLRigs biped plus the pack's basketball pose clips in
  `data/clips.json`), the ball, the hoop, the camera and the HUD: the house broadcast HUD (kernel 1.41, the owner's style of 7 Dec):
  one score bar top centre (CREW and QUARRY in their jackets' colours, the clock, the shot clock and the level in the
  tab), the keys of now in a strip bottom left, TURBO bottom right only while the bar is not full, and events as banners
  (a basket in the centre in the scorer's colour, a block, a steal or OUT low, NEXT BASKET WINS at the top). Every frame, headless too, it runs the visual checks:
  - no foot under the court;
  - no two bodies through each other;
  - no bone scale other than 1;
  - no hand or head that pops (its motion changing by more than 0.45 m in a frame).
- **The arena** (`scripts/arena.gd`, `data/arena.json`, `data/arena_layout.json`, `data/venue.json`) is kept from the
  Create game. It is presentation only.
- **Every number is in `data/tuning.json`.**

## Tests (the stair, one or more per step)

| Test | Step | Holds |
|---|---|---|
| `bot_gym_moves.gd` | 1 gym | you alone; every key answers within 3 frames; run, sprint, start, stop, reverse, turn, taps and jump against the tempo rows; 0 visual defects |
| `bot_ball_scenes.gd` | 2 the ball | 16 staged scenes: pick-up, carry and dribble, perfect and early release, pass, layup, dunk, block early / on time / late, the dunk rejected, steals open and shielded, shove and strip, rebound, the body-up |
| `bot_contact_timelines.gd` | 3 contact | the shove, steal, block and bump as frame timelines of both bodies (hit-stop, down, get-up, stagger) |
| `bot_match_auto.gd` | 4 bots | a whole match with the brain at every place: it ends, every verb is used, 0 visual defects |
| `bot_sheet_rookie.gd`, `bot_sheet_pro.gd`, `bot_sheet_allstar.gd` (`support/sheet.gd`) | bot sheet | one autopilot match a level, the three rivals read as a referee would (WP-05-06): fair (fastest free run and turbo against the tuning, the level row's `aim`), present (longest stand while the ball is live; verbs a live minute), readable (frames from coming into reach to a reach or a shove). ok: the match ended, no rival outruns the tuning by more than 2 %, and every rival reach or shove comes 20 frames or more after he came into reach (WP-05-07); bites per fake are judged when the match had 3 fakes at a rival; the rest is reported |
| `bot_fake_window.gd` | 2 the ball | the pump fake is a person's verb: you alone with the ball press Space for 4, 6, 9 frames (each a fake) and 10, 12, 20 (each a shot) through the input; selftest case `half_court.fake_window` (block 985) |
| `bot_bite.gd` | bot sheet | rookies who bite (WP-05-07): one match a level, you walk at your guard and pump-fake 20 times; bites per fake a rival saw, at least 0.5 at ROOKIE and at most 0.25 at ALL-STAR (a match seldom has a bot fake into a hand, so the sheets only report it) |
| `bot_match_rules.gd` | 5 match | the first possession, the shot clock, the clear past the arc, 1 and 2 points, the inbound after a basket, the end |
| `bot_first_level.gd` | first match | WP-01-10: no key is ROOKIE and the line names 1 2 3; level_2 in the first 10 s starts PRO; level_3 at 0:0 past 10 s changes nothing; a staged win (key-less `t_win`) offers ENTER: NEXT LEVEL and `next` plays it; 1 2 3 work after the end; R tapped does nothing, R held 45 frames starts one new match |
| `bot_ladder_<level>_<hand>.gd` | 4-5 | one match through a person's hand (`tests/support/pilot.gd` through `TLHand`): `tl ladder --pack engine/packs/half_court` (not in the manifest: tl ladder finds them on disk and stages a copy at `.tl/ladder/half_court/`; `--against last` gives before -> after). The pilot plays one plan for every hand: its own draws are seeded without the hand's name, and it lets go of a jump shot once, timed to the top it sees coming from the gather, through `hand.release_at` (0.2.1; before, it let go early by a table of its own, `LATE`) |

Drills for the tests are input actions with no key (`drill_<kind>`, `autopilot`; `sim.gd` DRILLS).

## The ladder (baseline, WP-05-05)

Printed by `tl ladder --pack engine/packs/half_court --print docs/ladders/half_court.json`; no figure typed by hand. Read through scripted hands (`TLHand`): the newcomer figure is an upper bound on a real newcomer. Re-read with `--compare`.

game.half_court 0.2.1 at 63c87f95, pack tree e86b400b89; 20/40 seeds a cell; wins of n (Wilson 95 %)

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| rookie | 0 of 40 (0..9) | 30 of 40 (60..86) | 18 of 20 (70..97) | 19 of 20 (76..99) | 20 of 20 (84..100) |
| pro | 0 of 40 (0..9) | 8 of 20 (22..61) | 20 of 40 (35..65) | 17 of 20 (64..95) | 14 of 20 (48..85) |
| allstar | 0 of 40 (0..9) | 2 of 20 (3..30) | 1 of 20 (1..24) | 2 of 40 (1..17) | 4 of 20 (8..42) |
