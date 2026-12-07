# Broadcast HUD QA: six games, four window sizes (lane fake, day of 7 Dec, read-only)

Main at `9f4c5cd5` (half-court b1f46e86, bumper-kart 7806e3de, shield wall + robot soccer e10a3790, Arsenal 9f4c5cd5).
Each shot is the editor binary in a real window, in the dungeon frame, as the exe opens a dungeon
(`res://boot/boot.tscn -- --dungeon=<pack> --seed=1`, window at 0,1440). Keys are scripted with `TL_EXE_KEYS` and
captured with `TL_EXE_CAPTURE_AT`, all through slot.sh:
- Esc for the pause card.
- Enter for the rink games' title card.
- No other input: you stand still. That is why few event banners fire.

Sizes are 1024x768, 1280x720, 1920x1080 and 2560x1080. Moments are start, mid-play (900 frames), late (1500 and 2400
frames), an event banner where the game shows one, and the pause card.

All 148 PNGs are in the tree's `.tl/qa/`. The contact sheet `HUD-QA-sheet.jpg` has 24 cells, 4 across, read row by row:
1. half-court: 1024 start, 1280 start, 2560 start, 1024 pause card
2. kart: 1024 at 1500 frames, 1280 at 2400, 1024 countdown, 1920 pause card
3. shield wall: 1280 ROUND 1, 1024 mid, 1920 at 1500 (you down), 1280 pause card
4. robot soccer: 1280 title card, 1280 kickoff, 1280 mid, 1280 pause card
5. robot soccer 2560 kickoff, robot soccer 1024 mid, Arsenal 1024 faceoff, Arsenal 1280 mid
6. Arsenal 1024 pause card, Arsenal 2560 mid, kart 2560 mid, shield wall 2560 ROUND 1

Not captured, so not judged: a basket or goal centre band in half-court and the kart (nobody scored while you stood
still in the frames taken). The win cards.

## Kit defects (all games)

| # | Defect | Seen | Fix |
|---|---|---|---|
| K1 | The key strip drops whole rows when they do not fit its 55 % width, last rows first. "Esc pause" is always last, so it goes first: no strip shows Esc at 1024x768 in any game, nor at 1280x720 in half-court, the kart, shield wall (bash gone too) or Arsenal. Core verbs go too. | half-court 1024: pass and level gone. Kart 1024: jump/flip gone, ball cam gone. Shield wall 1024: shield and roll gone. Robot soccer 1024: boost gone. Arsenal 1024: sprint gone. | Keep Esc as a fixed first or last cap that never drops. Shrink type or wrap to a second line before dropping a row. Report dropped rows in `broadcast_state` so a test can fail on them. |
| K2 | A row's word runs into the next cap: the word's width is under-measured. | Kart 1280: "jump, again: flip" touches the C cap. Half-court's first build: "fake" ran into SHIFT SPACE. | Measure words with the drawn font and size, plus a fixed gap. |
| K3 | At 55 % (after 1,200 frames) the strip is too faint on bright floors: grey on sand or ice. | Kart 1024/1280 late, Arsenal late, shield wall 1920 at 1500 frames. | Fade the text less (keep caps and words at 85 %) or keep the plate opaque. |
| K4 | A top banner's sub-line is cut off with no ellipsis when it is too long. | Robot soccer 1280: "KICKOFF · HOLD 1 KICK AT THE DRO". Full at 2560. | Widen the top banner to fit its sub, or wrap the sub to a second line. |
| K5 | Status fills are all white, so a low value never stands out. | Shield wall: HEALTH 35 and HEALTH 0 look like 100. | Default the fill to warning colours below 30 % and 10 %, or require a colour. |
| K6 | The pause card lists only the strip's current rows. | Half-court: 4 rows of the moment instead of the full list. | Already moving to hudkit: the card keeps the full list, the strip has its own rows. |

## Game defects

### Half-court
| # | Defect | Sizes | Fix (owner game) |
|---|---|---|---|
| H1 | Strip at 1024: only shoot and dunk show; pass, level and Esc dropped (K1). | 1024 | Shorter words would not save Esc; needs K1. Until then, rows_max 3 plus Esc. |
| H2 | The pause card's controls are only the moment's rows (K6). | all | Adopt the kit change when it lands. |
| H3 | `SHOT 1` stays in the tab for a long stretch before a violation, and nothing in the HUD warns when it nears 0. | all | Turn the tab red at 3 and under. |

### Bumper-kart football
| # | Defect | Sizes | Fix |
|---|---|---|---|
| B1 | Strip drops "jump, again: flip" and ball cam at 1024, and Esc at 1024 and 1280 (K1). | 1024, 1280 | K1 |
| B2 | The move cap reads "W S A D" (action order up, down, left, right), unlike every other game's "W A S D". | all | Declare the row as [up, left, down, right]. |
| B3 | The countdown "3, 2, 1" is a full-width centre band over the arena (play has not started). | all | Fine by the kit rule. Smaller and top would read as a broadcast countdown; owner's eye. |
| B4 | The strip at 55 % is near unreadable on the sand (K3). | late | K3 |

### Shield wall
| # | Defect | Sizes | Fix |
|---|---|---|---|
| S1 | The clock reads `00:00` / `00:12` (leading zero, counting up). Every other game shows `3:59`. | all | `set_clock_frames(.., &"up")` (M:SS). |
| S2 | The bar chip says `LEVEL 1`, but the pause card and the ROUND banner say "THE WALL AND THE DUELIST". | all | One name: pass the level's name to `set_level`. |
| S3 | You lie at HEALTH 0 with no banner: nothing says you are down, or what happens now. | all | A lower banner "YOU ARE DOWN · your partner fights on" (or the round result). |
| S4 | Shield and roll, the game's defence, are dropped from the strip at 1024 (K1). | 1024 | K1. Until then, put shield and roll before light and heavy. |
| S5 | STAMINA 100 and HEALTH 100 always show. Fine in a fight, but full stamina is noise by the "hidden until it matters" rule. | all | Show stamina only when it is not full. |

### Robot soccer
| # | Defect | Sizes | Fix |
|---|---|---|---|
| R1 | The title card "ROBOT SOCCER" is cut off at both edges. | 1024, 1280 (fits at 1920, 2560) | Size the title by width as well as height. |
| R2 | The pack's own pause card leaves the bar and strip in view, dimmed but readable, behind it. | all | Hide the kit's bar, strip and status while the pack's card is up (the frame's card already does: `dungeon.pause_menu.hud_hidden`). |
| R3 | The pack's card has no level picker and no Leave/Back row, unlike the frame's card in the other games. Level change is missing from the pause. | all | Hockey-family difference: either route Esc to the frame's card, or add Level and the frame's words. |
| R4 | At 2560x1080 the camera sits close: your car and its ring sit on the strip, and the ring draws over the ESC cap. | 2560 | Keep the vertical framing at 21:9 (wider, not closer). Draw the ring under the kit's canvas layer. |
| R5 | The ball and its marker pass under the score bar and level chip near the far goal. | 1280, 1024 | Tilt the camera so the far goal line sits below the bar (y > 80 px at 720). |
| R6 | Top banner sub cut off (K4). | 1280 | K4 |

### Arsenal hockey
| # | Defect | Sizes | Fix |
|---|---|---|---|
| A1 | Strip order starts with LMB cross-check; skate (W A S D) is fourth. Sprint and Esc drop at 1024, Esc at 1280 (K1). | 1024, 1280 | Move first, then the verbs; K1. |
| A2 | Same as R2 and R3: the pack's own card with the bar and strip behind it, and no level picker. | all | as R2, R3 |
| A3 | At 2560x1080 your skater and ring sit on the strip; the ring covers the SHIFT cap. | 2560 | as R4 |
| A4 | The puck marker sits right on the level chip when play is at the far end. | 2560, 1280 | as R5 |

## Top 10 (most visible first)

1. **K1: strip drops rows, Esc first** (kit). Esc is a fixed cap that never drops; wrap or shrink before dropping a row.
2. **R4/A3: at 21:9 the player and ring sit on the strip, the ring drawn over it** (game, rink core). Keep the vertical
   FOV at ultrawide and draw rings under the HUD layer.
3. **R2/A2: bar and strip visible behind the rink games' own pause card** (game, with kit help). Hide them while the
   pack's card is up.
4. **K3: compact strip unreadable on bright floors** (kit). Fade text to 85 %, not 55 %, or keep an opaque plate.
5. **R1: robot soccer title cut off at 1024 and 1280** (game). Fit the title to the width.
6. **S3: no banner when you go down in shield wall** (game). A lower banner "YOU ARE DOWN" with what happens next.
7. **K4: top banner sub truncated without an ellipsis** (kit). Widen the banner to fit its sub or wrap it.
8. **K2: strip words collide with the next cap** (kit). Measure with the drawn font and add a fixed gap.
9. **S1/S2: shield wall clock `00:00` and LEVEL 1 vs "THE WALL AND THE DUELIST"** (game). Clock M:SS through
   `set_clock_frames(&"up")`; one level name.
10. **R3/A2: no level picker in the rink games' pause** (game). Route Esc to the frame's card, or add Level to theirs.
