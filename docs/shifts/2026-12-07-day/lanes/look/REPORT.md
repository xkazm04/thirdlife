LANDABLE: the dungeon frame's cards (pause, load, message) in the broadcast kit's look (lane look, day of 7 Dec)

What (engine/kernel/dungeon/cards.gd only, 263 -> 345 lines):
- The kit's look, read from kernel/api/tl_hud_broadcast.gd's constants (PANEL, INK, TEXT, DIM, CHIP; read only, no edit)
  and its type scale at 1.5 (the cards' 1080 design), Roboto from style/hud/faces.gd: a dark plate with a yellow rule
  on top; the title in the black face; "PAUSED" and "ENTERING" as the yellow chip; rows as quiet plates that take the
  chip's yellow with ink letters when focused or hovered; key caps as the strip draws them (paper, ink, black face);
  words and the hint in the kit's text and dim colours; spacing on a 12-unit grid (8 px at 720).
- Scale: `fit` scales by the window's height (by its width only below 1200 design units), so the smallest text stays
  16 px at 720 lines in any shape: at 1024x768 the card is no longer shrunk by the width (it was 13 px, now 17 px).
- Same content, order, node names (Rows, Resume, Restart, LevelRow, Level, Controls/Cap/Word, Leave, Hint, Step, Bar,
  Track) and keys. look_ui.gd untouched (the menu, the results card and the play HUD keep it).

Acceptance (as the gate runs them, TL_QUIET)
- dungeon.: 14 PASS (pause_menu.card "Resume,Restart,Level,Controls,Leave, cap Space, 'Level: EASY'", .bindings, .level,
  .first_play, .counted, .hud_hidden, list, bypass, refused, hash_alone, trips, watchdog, quit_after, levels_take) and
  1 FAIL not caused by this change: dungeon.controls "half_court: controls 4 (want at least 5)" counts the rows
  half_court passes to set_controls (its HUD commit 06632d8d, lane fake); cards.gd only draws them. Not re-run on
  main by me.
- menu. 9/0; ui.census 5/0 at its baselines (small 6, focus 131, outside 0, overlap 9, default_focus 16, both sizes);
  hokej.pause_own and hokej.pause_frame PASS. Fast tier: PASS 6/6.

Stills (stills/): pause-<half_court|bumper_kart_football|shield_wall>-<1280x720|1024x768>-before-after.jpg (the card
over the game, windowed, the same moment). 2560x1080 not captured (the height scale gives it the 1280x720 sizes).
Behaviour: none (drawing only, no hash).
For hudkit: the card reads the kit's colour constants; if the polish round renames them, cards.gd follows.
