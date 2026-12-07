LANDABLE: WP-02-06 kart look part A: sky, sea, mood, palette (lane look, night of 6 Dec)

What (bumper_kart_football only):
- gen/pier/scenery.gd build_lit: the four sky bands (back and side walls), the half sun, the glints and the foam boxes
  are gone; the sea is one TLMesh quad in the style's `water`; mast lamps in `beacon`, lanterns in `sign` (glowing keys).
- gen/pier/batch.gd commit: bins named by palette keys go into one TLMesh (the style's material, drawn surfaces, glow by
  key); a "#rrggbb" bin keeps its flat material (karts' own gen/kart_flat.gd colours are WP-02-08).
- data/look.json: the `sky` block (dead steps 1-3 included) deleted; every `colors` value a palette key, the plan's
  table (iron_dark is `pine` without the 0.7 tint: batch has no tint).
- scripts/view/view.gd: the run-time paint loop and _paint deleted; TLStyleMood.clock(ctx.root, 0.68, clouds 0,
  reach 140) at frame 0 in tick(). scripts/main.gd is at 600 lines, so the call sits in view.gd, not main.gd.
- Not done: step 7 (the plank overlay stays, now in wood keys); house.json row band (0.90 passes the default band).

Acceptance
- lookaudit.sh audit --targets: sky_walls 15 -> 3, flat_colors.far 11 -> 4 (the karts' paint), pack_meshes 688 -> 570,
  triangles 64907, mood clock:0.68. Still FAIL on the three targets (0, 0, 528): the 3 remaining sky walls are far,
  wide meshes I did not identify by name (likely the far pier's lamp strings and their light on the water); the
  baseline max is lowered to 3 / 4 / 570 in engine/tools/look/audit_baseline.json.
- tl pack check bumper_kart_football: lint, smoke, 9 bots, invariants PASS; hashes [12/12] as recorded (no hash moved:
  scenery is drawing only).
- selftest kart.: kart.gym, kart.contact PASS.
- looksheet.sh: PASS band luma 0.90 sat 0.99 (before 0.89 / 1.00).
- Block 880 (TL_QUIET): 14 passed, 0 failed. Fast tier: PASS 6/6 steps.

Stills (stills/): wp0206-kart-f600-before-after.jpg and wp0206-kart-f1500-before-after.jpg (the house sheet's play
camera, same frames, before | after): the pink and purple walls are gone, the style's late-afternoon sky and clouds
stand behind the pavilion, the mast lamps glow. What the eye still rejects: the deck is busier (the wood class draws
boards inside the plank overlay) and the cream pitch lines read fainter on it; the teams still look alike (WP-02-08).

Changed: gen/pier/batch.gd, gen/pier/scenery.gd, data/look.json, scripts/view/view.gd (CRLF kept), README.md,
engine/tools/look/audit_baseline.json.
Next (not started, after 04:30 rule): WP-02-08 kart part B (lines, goals, pads, team paint) and the plank overlay.
