# Robot soccer: HUD inventory and broadcast spec (lane huda, 7 Dec, package 1)

Tree `d1207-huda` at `cda856f8`. All HUD drawing is presentation only: `screen.gd:47` returns before any drawing when
`ctx.headless`, so nothing below is read by the core or the state hash.

## How it is drawn today
One `TLHud` with one layer `&"hokej"` (unit_h 1080: every number in the code is a 1920x1080 unit; at 1280x720 multiply
by 2/3). `scripts/hud/screen.gd:43-80` builds it, `scripts/hud/hud.gd:90-257` paints every element each frame.
The pack is a lineage fork of `engine/templates/rink_game` (`engine/packs/lineage.json`): `hud.gd`, `rules.gd`,
`cards.gd`, `panel.gd`, `captions.gd` and others are already declared forks; every HUD file the restyle touches needs its
fork entry (why + source sha256) refreshed so `tl check --only lineage` stays green.

BEFORE stills (frames from a probe run of `tests/bot_match_hand.gd`, seed 1: kickoff countdown f0-90, first goal f1128,
goal pause to f1248):
`BEFORE-robot_soccer_start_f60_{720p,1080p}.jpg`, `BEFORE-robot_soccer_mid_f700_{720p,1080p}.jpg`,
`BEFORE-robot_soccer_goal_f1150_{720p,1080p}.jpg`. The 1080p stills are the 720p ones scaled exactly (one layer).

## Every element drawn today (px at 1280x720)

| # | Element | Where | Size at 720p | When | Drawn by |
|---|---|---|---|---|---|
| 1 | Score bar: human's score plate (human team colour, yellow) / centre "ROUND 1" + clock "3:00" (or GOLDEN GOAL) / rival plate (blue) | top centre, y 9 | ~212 x 44 (plates 61 x 44, centre ~80 x 44); digits 40 pt (~27 px), ROUND 14 pt (~9 px), clock 18 pt (~12 px) | always | `hud.gd:261-301` |
| 2 | MATCH card "MATCH 1 / ROUND 1 - KICKOFF - ROOKIE" | top centre, centre y 127 | ~292 x 74, title 42 pt (~28 px) | match start (take card frames) | `cards.gd:69-85`, `hud.gd:250-252` |
| 3 | Faceoff dial (ring art, digit "1", HOLD / DROP / WON / LOST) | x 933 (centre + 293), y 475 | 147 x 147, digit ~48 px | kickoff countdown (90 f), DROP 30 f, WON/LOST 40 f | `hud.gd:515-534` |
| 4 | Faceoff hint plate "PRESS KICK AT THE DROP, NOT BEFORE" | under the dial, y ~558-584 | ~305 x 26 | first 3 kickoffs, while counting | `hud.gd:567-577` |
| 5 | YOU tag (team-colour plate) + yellow chevron over the head | over the human's robot | tag ~50 x 22, chevron 32 x 32 | tag: during a countdown; chevron: all play | `hud.gd:444-474` |
| 6 | Ground rings: yours (1.1 m, team colour), carrier (0.8 m), loose ball (0.42 m chalk/yellow), pass target ring | on the pitch | world size | play | `hud.gd:179-202, 311-403`, `charge.gd` |
| 7 | Controls panel "WITH / WITHOUT THE BALL" + 6-7 key rows (LMB KICK, RMB PASS, WHEEL FEINT, E SPIN / LMB SHOVE, RMB BUMP, SPACE TACKLE; WASD DRIVE, SHIFT BOOST, CTRL BRAKE) | bottom left, x 16, y ~550-703 | ~176-200 x 150 | play, not paused, no GOAL banner; dims when down | `panel.gd:20-94`, `hud.gd:214-227`, rows `rules.gd:279-299` |
| 8 | Radar (minimap) | bottom right, x 1124-1263, y 630-703 | 141 x 75 | always | `hud.gd:478-511` |
| 9 | Far-goal badge: yellow diamond + "57 m" plate | over the rivals' goal, clamped to screen | diamond 15 px, plate ~43 x 20 | play, not goal pause | `markers.gd:26-44, 250-285` |
| 10 | Own-goal badge "OWN 5 M" + arrow | clamped left/bottom | ~72 x 20 | own goal off screen and human in own third | `markers.gd:46-60` |
| 11 | Ball edge arrow + "NN m" | screen edge toward the ball | arrow 19 px + plate | ball outside the inner 85 % frame | `markers.gd:72-100` |
| 12 | Commentator caption ("Bolts score!") | bottom centre, bottom at y 704 | up to 587 x 26 | when a line is said | `captions.gd:557-580` |
| 13 | Barks (robot speech plates, team-colour edge) | lane at y ~56 left/right of centre | ~text + 19 x 25 | when said, not under a caption | `barks.gd:219-260` |
| 14 | GOAL banner (texture, team-tinted) | centre, y 0.30 (216) or 0.205 | 507 x 117 | goal pause (120 f) | `flow.gd:142-155` |
| 15 | End card (YOU WIN / BEATEN / NO WINNER, "YOU 2 : 1 THEM", 5 stat rows, R REMATCH / ESC keys) | centre, y 0.40 | 469 wide x ~300 | match end, after 114 f | `flow.gd:244-302` |
| 16 | Kick hint "KICK IT IN" (pack hint slot) | left, above the panel's 300-unit reserve | ~text + 21 x 26 | carrying at the rivals' goal line | `hint.gd:32-43`, `main.gd:130-151` |
| 17 | IN THE BOX plate | top centre y 81 | 200 x 29 | never in this cartridge (penalties off) | `flow.gd:156-164` |
| 18 | Ability slot | bottom right above radar | 293 x 31 | never (robot soccer's cartridge has no abilities) | `ability.gd:59-74` |
| 19 | Title/HOME front card, pause card | full screen menus | - | exe dungeon only, paused | `front.gd`, `pausecard.gd` (menus: not in the broadcast scope) |
| 20 | "THIS GAME CANNOT START" | centre | - | refused cartridge only | `main.gd:49-51` |

Seen in the stills: at the kickoff 7 separate things compete (bar, MATCH card over the far goal, dial, hint plate, YOU
tag, panel, radar); text sits over the pitch (dial and hint at x 780-1085, distance plates, OWN 5 M, the caption).
The bar has no team names and no level; the level lives only in the MATCH card.

## Spec on the kit (API 1.41 names), in priority order

**Score bar** `score_bar([{id "bolts", name "BOLTS", color team 0}, {id "rivets", name "RIVETS", color team 1}], {"clock": &"down"})`
- `set_score` each side from `snap["Score"]` (the bar shows teams in fixed order, not "human first"; the human's side is
  the one whose colour his ring and strip rule carry).
- `set_clock_frames(TimerLeft, &"down")`; at 0 with a tie `set_clock("GOLDEN")` (period text "GOLDEN GOAL" does not
  fit 7 glyphs).
- `set_period("")` (a timed match is one round: "ROUND 1" says nothing); `set_level("ROOKIE"/"PRO"/"ALL-STAR")`.

**Event banners**
| event | call |
|---|---|
| goal | `banner("GOAL", {sub "BOLTS SCORE  ·  1 : 0", place centre, priority 3, frames 110, side scorer})` (replaces element 14; the caption line folds into the sub) |
| kickoff countdown | `banner("KICKOFF", {sub "HOLD ... KICK AT THE DROP", place top, priority 2, frames 90})`, then `banner("DROP", {place top, priority 2, frames 30})` (replaces 2, 3, 4; the timing cue stays readable without sitting over the pitch) |
| golden goal (clock 0, tie) | `banner("GOLDEN GOAL", {sub "NEXT GOAL WINS", place top, priority 2, frames 150})` once |
| kick hint at the goal line | `banner("KICK IT IN", {place lower, priority 1, frames 90})` (replaces 16) |
| match end | the end card stays (play has stopped; it is a results card with REMATCH keys), restyled only if the kit offers a card; else unchanged |

**Status slot**: nothing by default. Candidate: `set_status(&"boost", {label "BOOST", frac stamina01})` only while
boost is spent (legs_spent), hidden otherwise. (Today stamina shows only as a dimmed panel row.)

**Key strip**: `set_controls(rows, {"strip": true, "rows_max": 6})`; rows with the ball KICK, PASS, FEINT, BOOST, BRAKE,
DRIVE; without TACKLE, BUMP, SHOVE, BOOST, BRAKE, DRIVE (re-called when possession swaps, with the panel's 12-frame
hold). Replaces 7.

**Kept in the world (not text)**: the rings (6) and the yellow chevron (5) are the hockey family's possession read;
they stay. The far-goal diamond and ball edge arrow (9, 11) stay as shapes, their "NN m" plates go.

**Cut**: the YOU tag text (5), distance plates (9, 10, 11 text), OWN 5 M, commentator caption plate (12) during play,
barks (13), MATCH card (2), faceoff dial and hint (3, 4), the controls panel (7), radar (8: three a side, the top camera
exists; broadcast football and Rocket League draw none).

## What a broadcast would show
TV football: one bug top left or top centre, "BOL 1-0 RIV 43:12" with colour chips, nothing else on screen in open
play; a lower third for goals ("GOAL - scorer 12'"), a full-width card at half time. Rocket League: top centre blue
score | clock | orange score, boost dial bottom right, a big GOAL replay banner centre, no minimap, no key help after
the tutorial. Robot soccer maps 1:1 onto Rocket League (3 v 3 cars in a walled pitch): bar, boost status, GOAL centre.
