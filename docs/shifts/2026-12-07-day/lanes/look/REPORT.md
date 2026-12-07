LANDABLE: the main menu, the Dungeons list and the results card in the broadcast kit's look (lane look, day of 7 Dec)

What:
- engine/kernel/dungeon/look_ui.gd: the kit-look helpers (kit_label, kit_plate, kit_card, kit_button, kit_cap,
  kit_chip; the kit's colours read from kernel/api/tl_hud_broadcast.gd, its type scale at 1.5, Roboto) moved here from
  cards.gd so the frame's cards, the menu and the results card share one look; cards.gd forwards to them (its look
  unchanged). The old crisp helpers stay for the Home's play HUD (play_hud.gd untouched).
- engine/boot/menu.gd: the title and tagline over the sky in the kit's faces with an ink outline; World / Dungeons /
  Create / Quit on the kit's plate (yellow focus fill); the Dungeons list on the plate, rows as kit buttons, letter tiles
  as kit plates in the game's tint, pager and page line in the kit's sizes; the key line on a dark plate like the key
  strip; the build tag at 24 (was 16). Scaled by height (by width below 1440 design units), so 1024x768 keeps the
  1280x720 sizes.
- engine/kernel/dungeon/results_card.gd: the card on the kit's plate, "YOU WON" / "RESULTS" as the chip, the title in
  the black face, the Unlocked tile with a yellow edge, Back as a kit button, the key line dim; scaled by height.
- engine/ui/census/baseline.json: small 6 -> 0 (the rule: a package that fixes screens lowers the number).
- Content, order, node names and keys unchanged. Create's pages (engine/ui/create) not touched: large, left for later.

Acceptance (as the gate runs them, TL_QUIET)
- menu. 9/0. ui.census 5/0: small 0 of 321 texts (was 6), focus 131, outside 0, overlap 9, default_focus 16, both sizes.
- dungeon. 14/1: only the known half_court dungeon.controls (lane fake's, queued).
- hokej.pause 2/0, home.results 4/0, results 4/0. ui.selftest (gate step): PASS 234/234. Fast tier: PASS 6/6.

Stills (stills/): ui-<menu.main|menu.dungeons|card.results>-<1280x720|1024x768>-before-after.jpg (census screens in a
window; BEFORE taken from the committed files swapped in for the capture and put back, checked byte for byte).
Behaviour: none (drawing only).
Next: Create's pages; the Home's play HUD (play_hud.gd) on the same helpers; the kit polish adoption.
