# Arsenal hockey: HUD inventory and broadcast spec (lane huda, 7 Dec, package 1)

Tree `d1207-huda` at `cda856f8`. Presentation only: `scripts/hud/screen.gd:47` draws nothing headless.

## How it is drawn today
The same HUD as robot soccer: the rink_game base's `scripts/hud/*` (thirdjam's one look), one `TLHud` layer of
unit_h 1080 (code numbers are 1920x1080 units; x 2/3 at 1280x720). Unlike robot soccer, Arsenal's HUD files are NOT
forks: they equal `engine/templates/rink_game/scripts/hud/*` (checked, CR ignored; only `scripts/main.gd`,
`scripts/match_view.gd`, `scripts/rink_toys.gd` are declared forks in `engine/packs/lineage.json`). So the restyle forks `hud.gd` (and whatever else it touches) for
Arsenal only and declares each fork with its why and the source sha256; hokej and the template keep thirdjam's look.

BEFORE stills (`tests/bot_match_hand.gd`, seed 1: faceoff f0-90, goals at f2987, 5992, 8961, the match ends 3-1 at
f9409): `BEFORE-arsenal_hockey_start_f60_*`, `_mid_f1500_*` (the human knocked down: panel dimmed),
`_goal_f3010_*`, `_end_f9560_*` (720p and 1080p each).

## Every element drawn today (px at 1280x720)
Rows 1-20 of `robot_soccer-INVENTORY.md` apply with hockey words; line numbers are the template's (`hud.gd` as robot
soccer's minus the 2 GOLDEN GOAL lines after 272). The differences:

| # | Element | Where | Size at 720p | When | Drawn by |
|---|---|---|---|---|---|
| 1 | Score bar: human's plate (blue) / "PERIOD n" + "FIRST TO 3" / orange plate | top centre, y 9 | ~240 x 44 | always | `hud.gd:261-299`; period `rules.gd:85-86`, rule `rules.gd:89-90` |
| 2 | MATCH card "PERIOD 1 - FACEOFF - PRO" | top centre, centre y 127 | ~272 x 74 | match start | `cards.gd` |
| 4 | Faceoff hint "PRESS SHOOT AT THE DROP, NOT BEFORE" | under the dial | ~320 x 26 | first 3 faceoffs | `hud.gd:565-575` |
| 7 | Controls panel, hockey words (SHOOT, PASS/SAUCER, DEKE, SPIN / CROSS-CHECK, CHECK, POKE; SKATE, SPRINT, BRAKE, + F ABILITY once a boost is held) | bottom left | ~176-200 x 150-170 | play | `panel.gd`, `rules.gd:272-296` |
| 16 | Shot refusal hint "NO SHOT: SKATE AT THE NET, THEN SHOOT" (5 texts, up to 62 glyphs) | left, y ~472-496, over the ice | up to ~430 x 26 | 90 f after a refused shot | `main.gd:251-259, 357-360` -> `hint.gd:32-43` |
| 18 | Ability slot "F: SLOW PUCK  READY  x3" + ready bar | bottom right above the radar, x 971-1263, y 580-607 | 293 x 31 | from the first boost to the end, also over the end card | `ability.gd:59-74` |
| 21 | Boost beacons (glowing arrows on the ice) | in the world | 3D | while a boost is up | `rink_toys.gd` (world objects, not HUD) |
| 22 | Radar: 10 dots | bottom right | 141 x 75 | always | `hud.gd:476-509` |

Seen in the stills: "PERIOD n" counts goals (the take), not time: after the 3rd goal the bar reads PERIOD 3. The
shot refusal line sits mid-left over the ice (goal still, x 16-345, y 472-496). The caption ("In! Blue scores!") stays
under the end card; the ability plate stays up at the end. No in-world name tags exist (the "tags" are the YOU tag,
the chevron and the distance plates).

## Spec on the kit (API 1.41 names), in priority order

**Score bar** `score_bar([{id "blue", name "BLUE", color team 0}, {id "orange", name "ORANGE", color team 1}], {"clock": &"off"})`
- `set_score` from `snap["Score"]`; no clock (the Arsenal cartridge is first to 3, no timer).
- `set_period("FIRST TO 3")` is too long for the tab: `set_period("TO 3")`; the take ("PERIOD n") is dropped (it is a
  goal count, which the score already shows). `set_level("PRO")` etc.
- Question for hudkit: with `clock: off` what fills the centre cell? If it may hold free text, "FIRST TO 3" goes there.

**Event banners**
| event | call |
|---|---|
| goal | `banner("GOAL", {sub "BLUE SCORES  ·  1 : 0", place centre, priority 3, frames 110, side scorer})` |
| match point (a side at 2) | `banner("MATCH POINT", {sub "NEXT GOAL WINS", place top, priority 2, frames 120})` once per side |
| faceoff | `banner("FACEOFF", {sub "SHOOT AT THE DROP", place top, priority 2, frames 90})` then `banner("DROP", {place top, frames 30})` |
| boost picked up | `banner(<trick name>, {sub "F  ·  3 USES", place lower, priority 2, frames 120})` (today only the corner plate says it) |
| shot refused | `banner("NO SHOT", {sub <reason, shortened to the 5 reasons' second half>, place lower, priority 1, frames 90})` (replaces 16 over the ice) |
| match end | the end card stays (play stopped); the caption and the ability status are hidden under it |

**Status slot**: `set_status(&"trick", {label <trick, <= 8 glyphs: SHOTGUN, HIP CHK, SHIELD, SLOW PCK>, value "x3", frac ready01, color yellow when live})`
while a trick is held; hidden otherwise. Replaces 18 (293 px plate -> one 168 px row).

**Key strip**: `set_controls(rows, {"strip": true, "rows_max": 6})`; with the puck SHOOT, PASS, DEKE, SPRINT, SKATE,
(F TRICK when held); without CHECK, POKE, CROSS-CHECK, SPRINT, SKATE, (F TRICK). Replaces 7.

**Radar**: kept, 5 v 5 on a 60 m rink with a low follow camera loses mates off frame; it needs a home that the kit's
status column does not take. Question for hudkit: may a pack keep its own corner element (radar) if it sits above the
status rows and inside the safe area, or should the radar become a kit part? Until answered: radar moves above the
status rows, scaled to 2/3 (94 x 50).

**Kept in the world**: rings and chevron (as robot soccer). In-world tags: the only tag is YOU; it goes (the chevron
says it). Distance plates go, diamond and puck edge arrow stay.

**Cut**: MATCH card, faceoff dial and hint, YOU tag, distance plates, caption plate during play, barks, the controls
panel, the ability plate (to status).

## What a broadcast would show
NHL on TV / EA NHL: a slim bug top left or top centre "BOS 2 PERIOD 2 14:22 TOR 1" with a power-play strip under it
when it matters; goal: a lower third with the scorer and assists, a centre goal light/banner in the game; no minimap
on TV, EA NHL keeps an optional small radar. Rocket League's boost meter is the model for the trick status.
