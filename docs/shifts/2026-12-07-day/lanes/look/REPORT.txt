LANDABLE: Create's pages and the Home's play HUD in the broadcast kit's look (lane look, day of 7 Dec)

What:
- engine/ui/create/create_kit.gd: the page's inks now come from the kit (kernel/api/tl_hud_broadcast.gd via the same
  preload look_ui.gd uses): dark ground and plates, white paper cards, the kit's yellow for the page's own call, state
  colours kept (green/blue/orange/red, CRAZY pink). _font maps the Archivo weights to the kit's Roboto faces (black /
  bold condensed / bold / regular). _box: flat plates, corners at most 6 px, the cel ink rim drawn in the fill. The rim
  keeps its width, so every margin and layout stays where it was. Keycap hover is the kit's yellow with ink type.
  Chips get a thin pill outline.
- engine/ui/create/create.gd: the CREATE mark is the kit's yellow chip (ink, black face, 30 px).
- engine/ui/create/create_games.gd: the "Page 1 of 3" line sits between Newer and Older, not under them. This was a
  real overlap the census counted.
- engine/kernel/world/build/play_hud.gd: the run pill, counters, say line, E prompt and finish card on look_ui's kit
  helpers (kit_label, kit_plate, kit_card): dark plates, a yellow rule (top of the pill, left of the say line), the E
  cap as the strip's paper key cap, coin token in the kit's yellow, "New best!" in yellow. The counter word went from
  18 to 24 design px (the census floor). Node names, lines{}, frames and timing unchanged.
- Content, order, node names and keys unchanged throughout.

Acceptance (as the gate runs them, TL_QUIET, one block at a time)
- Create blocks 630 631 780 781 782 812 860 861 862 864 866 892: all pass (7,3,4,2,2,10,4,3,4,7,5,6 / 0 failed).
- ui.census 6/0: small 0, focus 131, outside 0, overlap 9 (= baseline), default_focus 16, both sizes. Note: on
  create.sheet one more page-behind-the-sheet pair now counts (a card's line under the sheet's detail, because the
  narrower face puts titles on one line). The My games fix takes one away, so the count is level. Every overlap on
  create.sheet is page text under the modal sheet.
- Home play HUD blocks 774 6/0, 799 7/0, 803 7/0. editor 6/0, menu. 9/0. ui.selftest (gate step) PASS 234/234.
  Fast tier PASS 6/6.
- Not mine: the name filter "create" also matches budget.home_create but skips its copy step (exit 2); its block 869
  run whole is unaffected.

Stills (stills/): ui-create.<16 pages>-<1280x720|1024x768>-before-after.jpg (every census create.* screen) and
ui-home.<run|prompt|finish>-<res>-before-after.jpg (the HUD over the menu's sky, driven by tick/say/set_prompt/
finished). BEFORE: committed files swapped in and put back.
Behaviour: none (drawing only).
Next: the kit polish adoption when hudkit lands it.
