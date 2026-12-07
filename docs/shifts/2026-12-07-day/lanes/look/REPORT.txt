LANDABLE: package 1, the kart's deck (lane look, day of 7 Dec)

The owner's choice (7 Dec): remove the plank overlay. Done; the style's wood surface of the kit ground_patch
(data/venue.json, surface wood) alone draws the deck.

What (bumper_kart_football only):
- gen/pier/scenery.gd: the plank and gap quads across the deck are gone, and the helper _half that only they used.
- data/look.json: colors.planks and pier.plank_w removed (nothing else read them).
- The pitch lines did not read clearly on the lighter deck with the overlay gone (first after still), so:
  scripts/view/view.gd _marks: the centre line, centre circle and the boxes 0.8 m wide (were 0.5; const LINE_W) and
  data/tuning.json look.line #ffffff (was #f2e6c8, a cream close to the deck's light wood). Colour and width only.

Acceptance
- Stills (stills/, the house sheet's play camera, same frames, before | after): deck-kart-f600-before-after.jpg,
  deck-kart-f1500-before-after.jpg. The deck is one calm wood surface (no boards drawn inside boards); the white
  lines and the centre circle read on it (the circle to the right at f1500, the lines at both sides at f600).
- tl pack check bumper_kart_football: lint, smoke, 9 bots, invariants PASS; hashes [12/12] as recorded. No hash moved:
  the overlay, the lines and their colour are drawing only (no body changed).
- Look audit: PASS sky_walls 3, flat_colors.far 4, pack_meshes 570 (the overlay was part of a batched mesh, so the
  mesh count is unchanged).
- looksheet band: PASS luma 0.94 sat 1.00 (before 0.90 / 0.99).
- selftest kart.: kart.gym, kart.contact PASS. Fast tier: PASS 6/6 steps.

Changed: gen/pier/scenery.gd, data/look.json, data/tuning.json (look.line), scripts/view/view.gd (_marks widths,
LINE_W const; CRLF kept).
Next: the HUD inventories and specs for the kart and the biplane against the hudkit sketch (score_bar, set_controls
strip, banner, set_status), with BEFORE stills at 1280x720 and 1920x1080; building after the kit lands.
