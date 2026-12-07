# The broadcast HUD kit: final API (kernel 1.41, lane hudkit, 7 Dec)

Owner, 7 Dec: "One compact score bar at the top centre (teams, score, clock, level) like a TV sports broadcast or
Rocket League; a small key strip at the bottom; everything else hidden until it matters."
Sketch approved 10:20 with fixes (text floor, 36 px bar, side-coloured centre banner, lower banner clear of strip and
status, five window sizes) and six needs of lanes huda and look folded in. Reference: `engine/kernel/API.md` section 39.
Proof: `seeds/seed_paddle` (stills `proof-paddle-*.jpg`); first mocks `mock-*.jpg`.

## What a pack calls (all methods on its TLHud; all opt-in; old calls draw as before)

```gdscript
var hud := TLHud.create()
ctx.root.add_child(hud)

# Score bar, top centre. 1-4 sides {id, name, color}; color = Color or palette key (String or StringName).
hud.score_bar([{"id": "blue", "name": "BLUE", "color": &"car_blue"}, {"id": "gold", "name": "GOLD", "color": Color("#f2b51b")}],
	{"rules": rules})                   # opts: rules (TLRules), clock (&"down" | &"up" | &"off"), names (bool)
hud.set_score(&"blue", 2)                # pushed values win over rules
hud.set_clock("3:41")                    # <= 7 glyphs ("OT 0:12", "PRACT") in digit cells
hud.set_clock_text("FIRST TO 3")         # same call; 8-12 glyphs are set as caps text in the clock cell
hud.set_clock_frames(13260, &"down")     # 60 Hz frames left (down) or played (up) -> M:SS
hud.set_period("P2")                     # tab under the clock; "" hides
hud.set_level("ROOKIE")                  # yellow chip; absent = ctx.offer_levels' label in force (2+ levels offered)
hud.set_meter(&"blue", 0.82)             # 3 px meter in the name cell; < 0 hides

# Key strip (WP-10-11): strip defaults to FALSE in 1.41; turn it on as you drop your own key lines.
hud.set_controls(rows, {"strip": true, "rows_max": 6})
# Calling set_controls again mid-match (with/without the ball) updates the rows in place; the 1,200-frame full
# period counts from the FIRST call only (no flash on a swap). There is no show/hide: it fades to 55 % by itself.

# Event banners: one on screen, a priority queue, timed in frames.
hud.banner("GOAL", {"sub": "GOLD SCORES · 2 : 2", "place": &"centre", "side": &"gold", "priority": 3})
hud.banner("Power shot ready", {"sub": "hold LMB"})   # place lower (default), priority 1, 150 frames
hud.banner("HALF TIME", {"place": &"top", "frames": 0})  # frames 0 = stays until clear_banner() or a higher priority
hud.clear_banner()                       # the shown one goes; the next queued comes in
hud.clear_banners()                      # shown + queue

# Status rows, bottom right, at most 2.
hud.set_status(&"boost", {"label": "BOOST", "value": "33", "frac": 0.33, "color": Color("#ffd966")})
hud.set_status(&"boost", {})             # hidden

# Tag bars: a no-text health/posture strip over a targeted rival (drawn only in a window).
hud.add_tag(&"foe", rival_node, "", Vector3(0, 2.2, 0), {"bars": [[0.8, &"car_red"], [0.4, Color.YELLOW]]})
hud.set_tag_bars(&"foe", [[hp, &"car_red"], [posture, Color.YELLOW]])    # [] removes; tag_bars_of(id) reads back

# Read-back (headless too)
hud.broadcast_state()   # score, clock, period, level, banner, banner_place, queued, status, strip, strip_alpha
hud.broadcast_rects()   # px boxes now: bar, tab, strip, status[], banner, middle; broadcast_rects(Vector2i(w, h)) for any window
```

Options are strict: an unknown key is an error and the call does nothing.

| call | keys |
|---|---|
| side | `id` (required; = the TLRules side with `rules`), `name` (<= 8 glyphs, upper-cased), `color` |
| `banner` opts | `sub`, `place` (lower, top, centre), `priority` (1), `frames` (150, centre 120, 0 = held), `side`, `color` |
| `set_status` | `label` (<= 8), `value` (<= 5, tabular), `frac` (0-1), `color` |
| `set_controls` opts | `strip` (false), `rows_max` (6) |
| `add_tag` opts | `bars` |

Banner rules: an equal or higher priority replaces the shown banner at once (latest news wins; dropped, not resumed);
lower waits, by priority then arrival; a queued banner that waited longer than its own `frames` is dropped (frames 0 never expires);
at most 4 wait (the oldest of the lowest priority goes); the same text and place again restarts the shown one. In
and out 8 frames. Accent: the `side`'s colour when given, else the house accent (yellow for centre, blue otherwise).
Use `centre` only for events that stop play (goal, round over, KO).

## Layout (px at 1280x720; scales with window height; centred horizontally)

- Safe area 24 px left/right, 16 px top/bottom. 4/8 px grid.
- Bar: y 16, 36 high, name 80-104 | score 44 (56 for 3 digits) | clock 80-104 (120 for text) | score | name; at most
  416 wide (names give way). Tab 22 high under the clock (period + level chip). Bar + tab end at y 74.
- Strip: bottom left, one line 28 high on the bottom safe line, at most 55 % of the width and 24 px clear of status.
- Status: rows 168 x 28 stacked up from the bottom safe line, right edge at the safe line, 8 px apart.
- Lower banner: centred, 52 high, 16 px above the strip line; narrower in a narrow window so it clears the status column.
  Top banner: 32 high under the bar/tab. Centre banner: full-width band, 104 high at 32 % of the height.
- Middle box (20-80 % of the width, y 128 to the lower banners) holds nothing but a centre banner.
- Type (Roboto): score 30, clock 24, lower banner 22, top banner 18, centre banner 64, every other text 16-20.
  No text under 11 px cap height (test `hud.kit.layout.floor`). Digits in cells of the widest digit (no jiggle).
- A pack's own corner piece (Arsenal's minimap): place it clear of `broadcast_rects()`; the kit reserves only what it draws.
