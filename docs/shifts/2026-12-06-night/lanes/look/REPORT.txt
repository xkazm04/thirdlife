LANDABLE: WP-02-04 palette additions for the venues (lane look, night of 6 Dec)

What: six keys appended at the END of `palette` in style.json, style_crisp.json, style_overcast.json, style_diorama.json,
same values, the plan's order: mint #8fd9b6, mint_deep #3fae86, teal #2f7f86, leaf_rust #b4521f, brick_dark #4a2a26,
royal_blue #1f4cd9; `mat.brick_dark` {"class": "masonry"} in all four. Nothing else changed. 111 keys.

Acceptance
- Red first: celsurf.classic_files FAIL "style sha256=16fcbab7...b45744 want=facf819e...bc6bc" between the edit and the pin.
- Pin moved in selftest.d/610-celsurf.sh line 22 (cel_style) with a dated note; celsurf. 9 PASS (celsurf.palette:
  keys=111 crisp_keys=111 same_names_and_order=true).
- k.sh validate: 9 files, 0 failed. k.sh selftest: 122 passed, 0 failed (122 before).
- tl assets check: PASS scan, manifest, files, budgets, hygiene, procedural (38 kit parts re-derived, hashes equal).
- devx/test/style-keys.test.mjs: 6 pass, 0 fail. style.: 27 passed, 0 failed.
- Fast tier: PASS 6/6 steps, 382/382 units.

Stills (stills/): wp0204-new-keys.jpg (the six colours as written, raw sRGB, not through the toon light);
wp0204-shield-before-after.jpg and wp0204-kart-before-after.jpg (looksheet tiles, same camera, same frame 600, before
| after). The four shots before and after are byte-identical (md5): no game uses the keys yet, and appending moves no
palette column.

Changed: the four style JSON files (+7 lines each), selftest.d/610-celsurf.sh (the pin), STYLE.md (a paragraph on
appending keys and the venue keys).
Behaviour: none. No state hash can move (colours only, unused).
Next: WP-02-05 the venue kit (crowd, awning, bunting, paint helpers), drafted; it needs a kernel API number (it adds
TLKitVenue): which minor do I take?
