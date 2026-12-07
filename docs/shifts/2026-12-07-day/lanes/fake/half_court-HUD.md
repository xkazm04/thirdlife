# Half-court's HUD: inventory today and the broadcast spec (lane fake, day of 7 Dec)

The owner (7 Dec): "One compact score bar at the top centre (teams, score, clock, level) like a TV sports broadcast or
Rocket League; a small key strip at the bottom; everything else hidden until it matters." Kit: TLHud broadcast calls,
kernel 1.41 (`.claude/worktrees/d1207-hudkit/docs/shifts/2026-12-07-day/lanes/hudkit/API-SKETCH.md`).

## BEFORE stills (main `f0602b88` + nothing; `tl.sh capture --test=tests/bot_sheet_rookie.gd --seed=1 --hud=on`)

| Moment | 1280x720 | 1920x1080 |
|---|---|---|
| start (frame 40: you hold the ball, levels still open) | `before-1280-start.jpg` | `before-1920-start.jpg` |
| after a basket (frame 150: "+1" banner) | `before-1280-basket.jpg` | `before-1920-basket.jpg` |
| mid-play (frame 600: rivals attack) | `before-1280-mid.jpg` | `before-1920-mid.jpg` |
| a stop (frame 1650: "OUT" banner) | `before-1280-out.jpg` | `before-1920-out.jpg` |

What the stills show: three bare text lines stacked top left (level and target, "1 2 3: LEVEL", a turbo bar drawn
with `|` and `.` glyphs), a bare score line top centre beside them, the only plated element (the clock) top right, a key
line across 97 % of the width at the bottom, and event words on a small plate in the middle of the court, over the
players. Nothing is grouped, five things sit on the top edge at three different heights, and the score and level lines
have no plate (they read on light sky only by luck).

## Inventory: every element drawn today

Measured on `before-1280-*.jpg` (the HUD scales with the window height; 1920x1080 is the same picture x 1.5).

| # | Element | What it says | Where, px at 1280x720 | When | Code |
|---|---|---|---|---|---|
| 1 | score | `CREW 0  -  0 QUARRY` | top centre, x 467-813, y 24-52, no plate | always | `scripts/view.gd:85` (add_label `top`), `:402` |
| 2 | clock | `3:59   SHOT 12` (game clock, then the shot clock or `--` without a possession) | top right, plate x 1006-1257, y 20-66 | always | `view.gd:86` (`top_right`), `:403-405` |
| 3 | level | `ROOKIE   FIRST TO 11`, a second line `1 2 3: LEVEL` while the level keys work | top left, x 24-383, y 24-52 (+ y 62-92), no plate | always; line 2 at 0:0 in the first 10 s, in a drill, after the end | `view.gd:87` (`top_left`), `:407-408` |
| 4 | turbo | `TURBO ||||||||||||||||....` (20 glyphs, `|` per 5 % of the bar) | top left under #3, x 24-327, y 108-138 (y 66-98 once line 2 goes) | always, also when full | `view.gd:88` (`top_left`), `:409` |
| 5 | legend | what each key does now: 6 contexts (`legend()`: over, over after a win, ball before the clear, ball cleared, offence without the ball, defence) | bottom centre, x 22-1258 (1236 px, 97 % of the width), y 670-700, no plate | always; the text changes with the context | `view.gd:89` (`bottom`), `:384-398`, `:410-413`; the state carries it (`view.state()["legend"]`, `:531`): read by `tests/bot_match_rules.gd:127,134` and `tests/bot_playtest_newcomer.gd:32` |
| 6 | banner | `+1`, `+2`, `S L A M !`, `B L O C K E D !`, `S T E A L !`, `SHOT CLOCK`, `OUT`, `CREW WINS` / `QUARRY WINS`, `NEXT BASKET WINS` | screen centre, plate (`+1`: x 609-674, y 338-384), over the play | on events, 45 to 600 frames (`_say`) | `view.gd:90-91`, events `:336-367`, `_say` `:379-381`, drawn `:414-419`; state `view.state()["banner"]` |
| 7 | controls (pause card) | rows: move, turbo, shoot/jump/dunk, pass/call/steal/shove, rematch, next | not on screen in play (strip off in 1.41): the exe's pause card | once at setup | `scripts/main.gd:40-42` (`set_controls`) |
| 8 | levels (pause card) | ROOKIE, PRO, ALL-STAR with keys 1 2 3 | pause card only | setup and every new match | `main.gd:43`, `:100` (`ctx.offer_levels`) |
| - | (world, not HUD) the green ring under you | - | on the court | always | `view.gd:76-82`; stays |

## The spec: the same information through the broadcast kit

One score bar, a key strip, status only when it matters, banners in their places. Every old label (#1 to #6) is
removed; `view.state()` keeps `legend` and `banner` with the same meaning (two tests read them).

| Now | Becomes | Kit call | When |
|---|---|---|---|
| #1 score | the bar: `CREW` (yellow, your side's jackets) and `QUARRY` (purple, the rivals' tops), scores pushed | `score_bar([{"id": "crew", "name": "CREW", "color": <yellow>}, {"id": "quarry", "name": "QUARRY", "color": <purple>}], {"clock": &"down"})`; `set_score(&"crew", n)`, `set_score(&"quarry", n)` on change | always |
| #2 clock, game time | the bar's clock | `set_clock_frames(time_s * 60 - sim.clock, &"down")` | always |
| #2 clock, shot clock | the tab under the clock: `SHOT 12` while a side holds the ball, hidden otherwise | `set_period("SHOT %d" % n)` / `set_period("")` | a possession; a banner `SHOT CLOCK` at 0 (#6) |
| #3 level, `ROOKIE` | the tab's level chip | `set_level("ROOKIE")` (also on a new match) | always |
| #3 `FIRST TO 11` | a top banner at tip-off | `banner("FIRST TO 11", {"place": &"top", "frames": 180})` | a new match |
| #3 `1 2 3: LEVEL` | a strip row while the keys work | in the strip rows: `[[&"level_1", &"level_2", &"level_3"], "level"]` | `sim.levels_open()` outside a drill |
| #4 turbo | a status row with a fill | `set_status(&"turbo", {"label": "TURBO", "frac": energy})`; `set_status(&"turbo", {})` when full | only while the bar is not full (hidden until it matters) |
| #5 legend | the key strip, its rows re-called when the context changes | `set_controls(rows, {"strip": true, "rows_max": 4})`; the 6 contexts become 6 row lists of `[action(s), "what it does now"]` (e.g. with the ball: `[&"shoot", "shoot (let go at the top); tap: fake"]`, `[[&"turbo", &"shoot"], "dunk near the rim"]`, `[&"pass", "pass"]`) | always; rows swap in place when `legend()` changes |
| #6 `+1`, `+2`, `S L A M !` | a centre banner in the scorer's colour: `+2` with sub `CREW 3 : 2` (a basket stops play: inbound) | `banner("+2", {"sub": "CREW 3 : 2", "place": &"centre", "side": &"crew", "priority": 2})`; `SLAM!` the same, priority 3 | a make |
| #6 `BLOCKED!`, `STEAL!` | lower banner, short | `banner("BLOCKED!", {"frames": 60})` | play goes on |
| #6 `SHOT CLOCK`, `OUT` | lower banner | `banner("SHOT CLOCK", {"frames": 60, "priority": 2})` | play stops for an inbound |
| #6 `NEXT BASKET WINS` | top banner, held | `banner("NEXT BASKET WINS", {"place": &"top", "frames": 0})`; `clear_banner()` on the next make | a tie at the horn |
| #6 `CREW WINS` | centre banner, held, the winner's colour, sub the score | `banner("CREW WINS", {"sub": "11 : 7", "place": &"centre", "side": &"crew", "priority": 3, "frames": 0})`; `clear_banners()` on a new match | the end |
| #7, #8 | unchanged (the pause card); the strip turns on with `{"strip": true}` | `set_controls` re-called with the strip rows; `offer_levels` as now | - |

Notes for the build:
- Rows of the strip at most 4, and the text short (the strip is at most 55 % of the width at 1280x720); the context
  meaning stays exact (what Space does now), as the owner's rule since WP-10 says.
- Nothing of half-court's own is left in the middle box (20-80 % width, y 128 to the lower banners) but the centre
  banners; the court and the players are the picture.
- Proof after the build: AFTER stills at the same four moments and both sizes, `hud.broadcast_rects()` boxes clear of
  each other, the pack's tests (two read `legend`), `tl pack check half_court`, hashes accepted (the view state moves).

## AFTER (built on main `cbda5e2f`, kernel 1.41; the same captures, same seed and frames)

| Moment | 1280x720 | 1920x1080 | What a person sees |
|---|---|---|---|
| start (40) | `after-1280-start.jpg` | `after-1920-start.jpg` | the bar (CREW 0, 3:59, 0 QUARRY; tab SHOT 12 + ROOKIE), a top banner FIRST TO 11, the strip: shoot / tap = fake, dunk, pass, 1 2 3 level; no turbo row (the bar is full) |
| after a basket (150) | `after-1280-basket.jpg` | `after-1920-basket.jpg` | a centre band in CREW's yellow: "+1", "CREW 1 : 0"; the tab shows ROOKIE only (no possession); TURBO bottom right (spent) |
| mid-play (600) | `after-1280-mid.jpg` | `after-1920-mid.jpg` | bar 1 : 2, SHOT 10; the ball-carrier's strip |
| a stop (1500, OUT) | `after-1280-stop.jpg` | `after-1920-stop.jpg` | a lower banner OUT above the strip (BEFORE: `before-*-stop.jpg`, the bare word on the court) |
| a later frame (1650) | `after-1280-out.jpg` | `after-1920-out.jpg` | defence: jump to block, steal, shove, turbo |

Departures from the spec: strip words are short ("shoot, tap: fake", "dunk", "past the arc") so every row fits in the
strip's 55 % at 1280x720 (the first build's longer words dropped the pass and level rows); `rows_max` 5.
