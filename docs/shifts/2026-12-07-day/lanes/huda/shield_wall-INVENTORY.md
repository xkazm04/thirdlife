# Shield wall: HUD inventory and broadcast spec (lane huda, 7 Dec, package 1)

Tree `d1207-huda` at `cda856f8`. Everything is drawn by `scripts/show.gd` ("drawing only: nothing here is read by the
rules or the state hash", show.gd:4-5). Not a lineage pack. Tests read the screen through `show.shown`
(`main.gd:566-571` -> `_pack_state().screen`): `tests/bot_first30.gd:26-53` counts `banners`, `cues` and reads
`banner`/`cue` per second, so the restyle keeps `shown` filled from the same calls.

## How it is drawn today
Plain `TLHud` anchored labels with plates (font sizes 18-44 set before each `add_label`, show.gd:37-66), text bars made
of block glyphs (`bar()`, show.gd:76-78), and per-fighter `add_tag` labels over the heads. No layer, no layout: the
three top labels are sized by their text and collide.

BEFORE stills (`tests/bot_ladder_l1_regular.gd`'s pilot, regular hand, level 1, seed 1, through a copy of the pack with a
probe test in its manifest, `.tl/probe/shield_wall`: intro f0-92, PARRY by you at f835, a splat at f1536 (the mate's: no
banner), KO and round to the crew at f1661): `BEFORE-shield_wall_start_f40_*`, `_mid_f840_*`, `_splat_f1545_*`,
`_round_f1690_*` (720p and 1080p).

## Every element drawn today (px measured on the 720p stills)

| # | Element | Where | Size at 720p | When | Drawn by |
|---|---|---|---|---|---|
| 1 | YOU panel: "YOU [EXHAUSTED/RALLY/BROKEN]", HP / ST / PO block bars (16 cells) + HP number, ★ stars, mate "BJORN" bar + HP (or KO) | top left, x 24-477, y 19-165 | ~453 x 146, 21 px | always | `show.gd:40, 81-90, 156-157, 207-209` |
| 2 | Rival panel: rival name + tags, HP / ST / PO bars | top right, x 849-1258, y 19-137 | ~410 x 118, 21 px | while the rival is in play | `show.gd:41-42, 158` |
| 3 | Round label "ROUND 1  CREW ○○○  00:12  ○○○ RAIDERS" + level name "THE WALL AND THE DUELIST, AWAKE" | top centre, x 409-865, y 19-78 | ~456 x 60, 21 px | always ("GYM" in the gym) | `show.gd:43-44, 159-163` |
| 4 | Banner: ROUND n / level + "TWO AGAINST TWO", FIGHT!, PARRY!/PARRIED, CLASH!, COUNTER!, GUARD BREAK!, WALL SPLAT!, KNOCKDOWN, FINISHER!, ★ STAR!, X IS DOWN / YOU ARE DOWN, POSTURE BROKEN, X ROARS, ROUND TO THE CREW/RAIDERS, THE CREW WINS 3-0 + "R: again  ENTER: next level" | centre of the screen | 44 px; 180 x 56 (PARRY!) to 795 x 104 (intro) | 30-120 f per word; the match end stays | `show.gd:45-49, 99-106, 343-451`; `main.gd:228, 242, 516, 532` |
| 5 | Cue: teaching sentences ("Parried his light: a HEAVY is guaranteed.", "RED = UNBLOCKABLE: roll, or hit him first.", "BEHIND YOU: ...", RALLY, loss reasons) | bottom centre, y ~660-700 | 30 px, up to the width | 60-150 f | `show.gd:50-53, 109-115, 185, 236, 377-451`; `main.gd:518` |
| 6 | Key line "WASD move  LMB light  RMB heavy (hold: red)  SPACE shield (tap: parry)  E bash  SHIFT roll  TAB foe" | bottom centre, x 88-1196, y 666-700 (pushed up to 621-655 when a cue shows) | 1108 x 34, 24 px | first 1,500 f and the whole first fight | `show.gd:61-64, 175-177`; `main.gd:243-244` |
| 7 | Over-head tags: every fighter's name + 8-cell health strip; your lock "▼ NAME" in gold, the mate in pine, yours a strip only; KO | over each head (2.15 m) | ~150-160 x 50, 18 px | always while in play | `show.gd:57-60, 213-225` |
| 8 | Tell tag over the striking raider: HEAVY (yellow), BASH (orange), UNBLOCKABLE (red), OPEN | over his head (2.65 m) | 26 px | his wind-up / breath | `show.gd:55-56, 130-148, 413-450` |
| 9 | Pause card controls (exe) | pause card | - | paused | `main.gd:108-110` (`set_controls`, already declared) |

Faults seen in the stills (both sizes, the layout scales): the round label overlaps both side panels (1 and 2 are cut:
"HP ...10", "P ... 110"); the over-head tags sit on each other and on the intro banner (start, mid); the intro banner
covers the fighters; five plates at the top take 25 % of the screen height; the level name is on screen all match;
when a cue shows, the key line and the cue stack at the bottom (mid).

## Spec on the kit (API 1.41 names), in priority order

**Score bar** `score_bar([{id "crew", name "CREW", color pine/house home}, {id "raiders", name "RAIDERS", color hazard red}], {"rules": match_rules, "clock": &"up"})`
- Score = round wins (`match_rules`, first to `score_to_win` 3), from `rules` by itself.
- Clock = the round clock: `set_clock(round_rules.clock_text())` each tick (counts up "00:12"; the round's own TLRules,
  not the match's). Period `set_period("R%d" % round_no)` ("GYM" in the gym).
- `set_level("LEVEL 2")`: the level names are 8-31 glyphs (rivals.json:610-634); the name goes in the intro banner's sub.
- `set_meter(&"crew", _side_share("crew"))`, `set_meter(&"raiders", _side_share("raiders"))`: the side's health share
  (main.gd:471) in each name cell: the 2 v 2 at a glance, replacing the mate's line.

**Event banners**
| event | call |
|---|---|
| round intro | `banner("ROUND n", {sub <level name> ["TWO AGAINST TWO" on round 1], place centre, priority 3, frames intro_frames})` (play is stopped) |
| FIGHT! | `banner("FIGHT", {place top, priority 3, frames 30})` |
| KO of a fighter | `banner("THE DUELIST IS DOWN" / "YOU ARE DOWN", {place top, priority 3, frames 120, color yellow / hazard_red})` |
| round end | `banner("ROUND TO THE CREW", {sub <loss reason when lost, the cue's text>, place centre, priority 4, frames 120, side winner})` |
| match end | `banner("THE CREW WINS 3-0", {sub "R AGAIN  ·  ENTER NEXT LEVEL", place centre, priority 5, frames 100000})` (`clear_banners()` on restart) |
| PARRY! / PARRIED / CLASH! / COUNTER! / GUARD BREAK! / WALL SPLAT! / KNOCKDOWN / FINISHER! / STAR / POSTURE BROKEN / X ROARS | `banner(word, {sub <the cue that explains it, if any>, place lower, priority 2, frames 40-70, color as today})` |
| teaching cues alone (RED = UNBLOCKABLE, BEHIND YOU, RALLY, out of stamina, he missed, blocked heavy) | `banner(<short head: UNBLOCKABLE, BEHIND YOU, RALLY, EXHAUSTED, PUNISH>, {sub <the sentence>, place lower, priority 1, frames as today})` |
`show.shown["banner"]`/`["cue"]` and the counts keep being written by `banner()`/`cue()` so bot_first30 reads the same.

**Status slot** (2 rows, yours): `set_status(&"hp", {label "HP", value ceil(hp), frac hp/hp_max})`,
`set_status(&"stamina", {label "STAMINA", value "", frac stamina/100, color red when exhausted})`. Your posture shows
when it matters: the "YOUR GUARD IS BROKEN" banner (exists).

**Key strip** `set_controls(<the existing rows of main.gd:108>, {"strip": true, "rows_max": 7})` (move, light, heavy,
shield, bash, roll, foe) and the `keys` label goes (6). The pause card keeps the full list.

**Kept in the world**: the tell tag (8): it is the For Honor indicator the pilot and a person react to (HEAVY / BASH /
UNBLOCKABLE are the reads the game teaches); it stays, one tag at a time. Over-head (7): only over your lock, the strip
without the name (a health and posture strip, For Honor's target bar); the others' name plates go.

**Cut**: the YOU and rival panels (1, 2) and the round label (3), the mate line (into the side meter), the block-glyph
bars, the level name on screen, the bottom cue plate (5, into lower banners), the key line (6), names over heads.

Open: the rival's posture (PO) is a For Honor read (break it, then a heavy finishes). With 2 status rows mine, it goes
on the lock's over-head strip as a second thin bar if TLHud tags can draw a bar; else in the tag text as today.
Question for hudkit: can a tag draw a 2-bar strip without text (or is that a later kit part)?

## What a broadcast would show
For Honor (the game shield wall copies): your health and stamina bottom centre-left, the target's health and posture
bar over his head, the guard indicator on the target, big words (PARRIED, GUARD BREAK) small near the action, round
pips top centre. A fight broadcast (UFC, boxing): one bug top with names, round and clock; a centre card between rounds.
