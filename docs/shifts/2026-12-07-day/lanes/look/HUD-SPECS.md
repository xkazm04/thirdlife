# Broadcast HUD: inventories and specs, bumper-kart football and biplane duel (lane look, 7 Dec)

Written against the hudkit sketch (`d1207-hudkit/docs/shifts/2026-12-07-day/lanes/hudkit/API-SKETCH.md`, API 1.41):
`score_bar`, `set_score`/`set_clock`/`set_clock_frames`/`set_period`/`set_level`/`set_meter`,
`set_controls(rows, {"strip": true, "rows_max"})`, `banner(text, {sub, place, priority, frames, side})`,
`set_status(id, {label, value, frac, color})`, `broadcast_state()`/`broadcast_rects()`.
BEFORE stills (HUD on, seed 1, frames 60 / 600 / 1500, 1280x720 and 1920x1080): `stills/hud-before-<game>-<res>-f<frame>.jpg`
and `stills/hud-before-<game>-1280-sheet.jpg`.

## 1. Bumper-kart football (`scripts/main.gd` `_screen()`, 8 `TLHud` labels)

### Inventory (what is drawn today)

| id | where | size at 1280x720 | when shown | text |
|---|---|---|---|---|
| `score_red` | top left plate | ~120x46, 30 px black | always | `RED 0` in the team red |
| `clock` | top centre plate | ~95x46, 30 px | always | `4:53`; `OVERTIME +0:12` past time |
| `score_mint` | top right plate | ~140x46, 30 px | always | `MINT 0` in mint |
| `level` | top, under the clock, no plate | ~400x34, 30 px | always | `BOTS PRO`, plus `   1 2 3: LEVEL` while levels are open |
| `banner` | centre | small, over the field (the countdown digit sits on the kart at 640,360) | countdown, `GO!` 40 frames, `RED SCORES!`, final card (4 lines), `DEMOLISHED` | |
| `keys` | bottom left, 4 lines, no plate | ~560x260 px, 30 px | first 1,200 live frames, or H | `W/S drive  A/D steer` / `SHIFT boost` / `SPACE jump, twice + W/A/S/D: flip` / `C ball cam on  H keys` |
| `boost` | bottom right, no plate | ~170x34, 30 px | always | `BOOST 33` |
| `hint` | bottom centre | 30 px | 120 frames after SHIFT on an empty tank | `NO BOOST: drive over the glowing pads` |
| (frame) pause card | exe only | | Esc | controls and levels from `set_controls` / `offer_levels` |

What the eye rejects (stills): the scores sit in the far corners, a long way from the clock (three plates where a
broadcast has one bar); `BOTS PRO   1 2 3: LEVEL` is large plain text over the sky; the key lines are 30 px plain
text over the deck, a quarter of the screen high, and cover the left of the play field; `BOOST 33` floats with no
plate or bar; the countdown digit is small and sits on the player's kart.

### Spec, in priority order

1. **Score bar** (top centre): `hud.score_bar([{"id": "red", "name": "RED", "color": &"curb_red"}, {"id": "mint",
   "name": "MINT", "color": &"mint_deep"}], {"rules": rules})`. Score and clock follow TLRules; overtime:
   `set_clock("OT 0:12")` while `left <= 0` and play goes on (7 glyphs). Level: `set_level("PRO")` (or leave it to
   `ctx.offer_levels`, which already names the level in force). The three labels `score_red`, `clock`, `score_mint`
   and `level` go.
2. **Boost** becomes a status row: `set_status(&"boost", {"label": "BOOST", "value": "%d", "frac": boost / 100,
   "color": &"beacon"})`, bottom right; label `boost` goes. On an empty tank after SHIFT: the row stays and the
   hint becomes a lower banner (below).
3. **Key strip**: `set_controls(rows, {"strip": true, "rows_max": 5})` with rows in this order: drive (W S A D),
   boost, jump/flip, ball cam, keys. The `keys` label goes (the strip shows full for 1,200 frames, then 55 %).
   H keeps its meaning (hide/show the strip) if the kit offers a call for it (question 2 below); without one, H goes
   and the strip's own fade replaces it.
4. **Event banners** (the `banner` label goes):
   - countdown `3 2 1`: `banner("3", {"place": &"centre", "priority": 2, "frames": 60})` each second;
     `GO!`: centre, 40 frames;
   - goal: `banner("GOAL", {"sub": "RED SCORES  ·  1 : 0", "place": &"centre", "priority": 3, "side": &"red"})`;
   - final whistle: `banner("RED WINS", {"sub": "2 : 1   ·   R play again   ENTER next level   1 2 3 level", "place":
     &"centre", "priority": 4, "frames": <until restart>})` (or a draw);
   - `DEMOLISHED`: lower, priority 2, 90 frames;
   - empty tank: `banner("NO BOOST", {"sub": "drive over the glowing pads", "place": &"lower"})`;
   - levels open: `banner("1 2 3  LEVEL", {"place": &"top", "frames": ...})` instead of the extra text on the level line.
5. **Cut**: the level line's `1 2 3: LEVEL` tail (banner above), the 30 px plain-text key lines.
6. **Free lines first**: `scripts/main.gd` is at 600 lines; the HUD code moves into a new `scripts/view/hud.gd`
   (drawing only) so main shrinks.
7. **Checks**: no hash moves (HUD is drawing only; pack check). `broadcast_rects()` at 1280x720 and 1920x1080: no
   rect overlaps, nothing in the middle box but a centre banner while play is stopped (selftest block 980).

## 2. Biplane duel (`scripts/hud.gd`, one `TLHudLayer` "duel" drawn by hand every frame)

### Inventory

| element | where (1080 units) | size | when shown |
|---|---|---|---|
| top box | top centre, 500x64, ink 0.8 | `YOU 0` 22 pt orange at -150, clock or `PRACTICE` 22 pt at centre, `0 VESPER` 22 pt blue at +150, `ROUND 1 - ACE - FIRST TO 2` 11 pt under | always |
| your panel | bottom left box 420x150 | HULL bar 380x20 (orange, white damage trail), ENERGY bar 380x16 green (red + `NOT ENOUGH ENERGY FOR ROLL` when refused), `SPEED 108 km/h` 14 pt, `STALL: NOSE DOWN` 14 pt red | always |
| Vesper's panel | top right box 420x64 | `VESPER` hull bar 380x18 blue | always |
| gun cross | screen point 1 cross_m ahead | 2 lines 36 px | while flying |
| Vesper mark | on her | box 36-140 px + `NNN m` 11 pt; lead ring 32 px (red when on target) | in view, lead under 160 m |
| edge arrow | screen edge toward her | triangle + `VESPER NN m` 12 pt | out of view |
| big words | y 30 % | 48 pt + 16 pt line | intro `ROUND 1` + tip, round over, match over (+ `SPACE or R: fly again  1 2 3: another level`), `SHOT DOWN!`, `YOU ARE HIT!` |
| warnings | y 78 % / 72 % | 16 / 14 pt | `ON YOUR TAIL!  Q roll  E loop  or turn hard`; `EDGE OF THE VALLEY: TURNING YOU BACK` |
| `HIT` | over Vesper | 18 pt | 10 frames after a hit |
| key bar | bottom centre box 1400x36 | 12 pt, one line, all 9 keys | always |
| `ROLL QUEUED` | above the key bar | 14 pt | while a roll/loop is buffered |

What the eye rejects (stills): the top box crams three texts into 500 units and they touch (`YOU 0 PRACTICE 0 VESPER`
at 1280x720); `VESPER` appears three times (top box, the top-right hull panel, the edge arrow); the bottom-left panel
is large for two bars and a number; the key bar is 1,400 units wide and always on; `YOU ARE HIT!` is a big word over
the middle of the play view while play goes on.

### Spec, in priority order

1. **Score bar**: `score_bar([{"id": "you", "name": "YOU", "color": <orange>}, {"id": "rival", "name": "VESPER",
   "color": <blue>}], {"clock": &"down"})`, `set_score` each round, `set_clock_frames(round_left, &"down")` (or
   `set_clock("PRACT")` in a drill), `set_period("R%d" % round_no)`, `set_level(<level name>)`. The two hulls become
   the bar's side meters: `set_meter(&"you", hull / 100)`, `set_meter(&"rival", rv.hull / 100)`. The top box, the
   `ROUND 1 - ACE - FIRST TO 2` line and the top-right Vesper panel go ("FIRST TO 2" moves to the intro banner's sub).
2. **Status rows** (2): `ENERGY` (value and frac; red colour while a move is refused) and `SPEED` (km/h). The
   bottom-left panel goes. `STALL` becomes a lower banner.
3. **Key strip**: `set_controls(rows, {"strip": true, "rows_max": 6})` in order steer, guns, boost, roll, loop, brake
   (level and restart stay on the pause card). The 1,400-unit key bar goes.
4. **Banners**: intro `ROUND 1` centre with sub `first to 2  ·  put the cross on her and hold SPACE`; round over and
   match over centre (priority 3/4); `SHOT DOWN!` / `YOU ARE HIT!` lower (play goes on, so not centre);
   `ON YOUR TAIL` lower priority 2 with sub `Q roll  E loop  or turn hard`; `EDGE OF THE VALLEY` top;
   `NOT ENOUGH ENERGY` lower; `ROLL QUEUED` top, 30 frames.
5. **Kept in the play view** (they are aiming aids drawn on the world, not text panels): the gun cross, Vesper's box
   and lead ring, the edge arrow (its text shortened to `NN m`), `HIT` over her. Their distance labels shrink to the
   kit's tab size (11 px at 720).
6. **Cut**: `VESPER` repeated, the always-on key bar, the separate hull panels.
7. **Checks** as the kart: no hash moves; `broadcast_rects()` with no overlap at 1280x720 and 1920x1080; the
   world-drawn aids are outside the kit rects (block 981).

## 3. Questions for the hudkit lane (through the Director)

1. Can a side's colour be a palette key (`&"curb_red"`) in `score_bar`? The sketch says yes; the kart will use it.
2. H (the kart's "keys on/off" key): does the strip have a show/hide call, or only the 1,200-frame fade?
3. A final-card banner that stays until a restart: `frames: 0` meaning "until cleared", or a very large number?
4. Biplane's clock in a drill: `set_clock("PRACT")` is 5 glyphs; is free text with no digits fine in the clock cell?

### Answers (Director, 7 Dec, for 1.41)
1. Palette keys as side colours: yes.
2. No strip show/hide call: the kart's H toggle goes; the strip's fade replaces it, and Esc's card lists every key.
3. A final card: `banner(..., {"frames": 0})` stays until `clear_banner()` (new) or a higher priority.
4. Free text in the clock cell: yes ("PRACT", "OT 0:12").

## 4. The duel (`engine/packs/duel/scripts/show.gd`, 6 TLHud labels and a tag)

### Inventory (BEFORE stills: `stills/hud-before-duel-<res>-f<60|600|1500>.jpg`, bot_ladder_duelist_regular, seed 1)

| id | where | size at 1280x720 | when shown | text |
|---|---|---|---|---|
| `you` | top left plate, 4 lines | ~410x120, 21 px | always | `YOU` (+ EXHAUSTED / RALLY / BROKEN), `HP ████ 100`, `ST ████`, `PO ░░░ ★1` (text block bars) |
| `rival` | top right plate, 4 lines | ~410x120 | always | the same for the rival, right-aligned |
| `round` | top centre plate, 2 lines | ~410x60 | always | `ROUND 1  ○○ 00:08 ○○  THE DUELIST` / `CROWD ▮▮` |
| `banner` | centre, plate, 44/20 px | | big moments 40-120 frames; round results; the match card (held) | PARRY!, CLASH!, GUARD BREAK!, WALL SPLAT!, K.O., ROUND n, FIGHT!, `YOU BEAT …` + 2 lines |
| `cue` | bottom, plate, 30 px | up to the full width | teaching lines 60-150 frames | `His blade is out FIRST: do not swing into it. HOLD SPACE to block his light.` |
| `keys` | bottom, 20 px, no plate | ~1000 px wide | the first 1,500 frames | one line, all keys |
| `tag` | over the rival's head (world) | 26 px plate | while he winds up | HEAVY, BASH, UNBLOCKABLE (red), OPEN |

What the eye rejects: three heavy plates fill the top fifth (the bars are text glyphs, 16 cells each); the round line
repeats the rival's name and draws a CROWD bar; the cue is a 30 px sentence across the bottom and the key line sits on
top of it; no pause-card controls are declared (`set_controls` is never called).

### Spec (built)

1. **Score bar**: YOU (`cabin_trim`) | round wins | the round clock (counts up) | round wins | the rival's name without
   "THE " (`curb_red`); both healths as the side meters; the tab says `ROUND n`; the chip says `STARS a:b` once a taunt star is
   won (Roboto has no ★; the tab holds 10 glyphs), else CHAMPION from rung 3.
2. **Status rows**: STAMINA (TIRED red while exhausted, RALLY yellow under 35 % health) and POSTURE (BROKEN red).
3. **On the world, kept**: the tag over the rival (HEAVY, BASH, UNBLOCKABLE, OPEN: what a player reacts to), now with
   his health and posture as the kit's tag bars above it; the glint, the red flash, the trails.
4. **Banners**: the round's start (`ROUND n`, its first round the rival's name and line as a lower banner), the round's
   end (`K.O.  ROUND TO YOU`, `TIME - …`) and the match card centre; FIGHT! top; the moments (PARRY!, CLASH!, GUARD
   BREAK!, WALL SPLAT!, COUNTER!, KNOCKDOWN, FINISHER!, POSTURE BROKEN, STAR! (the glyph went: Roboto has none)) lower, priority 2; cues lower, priority
   1, split at ": " into title and sub line (a cue in the same frame as a centre banner becomes its sub line).
5. **Key strip**: move, light, heavy (hold: unblockable), block (tap: parry), roll, bash; taunt, camera, restart, next
   on the pause card (`set_controls` declared for the first time).
6. **Cut**: the CROWD bar (presentation only; the crowd's level still drives the arena), the text-glyph bars, the
   1,500-frame key line.
