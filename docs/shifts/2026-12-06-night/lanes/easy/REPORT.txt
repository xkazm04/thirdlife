LANDABLE: WP-10-11 as tonight's brief scopes it (no game's own key line under the pause card). Kernel only, no API change,
no pack file touched.

What changed: kernel/dungeon/dungeon.gd hides every HUD of the pack while the frame's own pause card is up and shows
again the ones it hid at Resume (_hide_huds). The card already lists every key from the live bindings, so the kart's,
shield wall's, biplane's, half-court's and paddle court's own key lines (and scores, tags) no longer sit under it.
Packs that own their pause card (hokej, Arsenal hockey, robot soccer) are untouched. Because no pack file changes,
half_court and biplane_duel get it without edits (no collision with rivals or sound).

Acceptance
- New case dungeon.pause_menu.hud_hidden (block 893): "HUD visible true -> under the card false -> after Resume true".
  Red first on the tree before the change: FAIL "under the card true".
- Block 893: 6 of 6 PASS, run normally (with --write-manifest: one row added) and as the gate runs it (TL_QUIET=1 --block=893).
- dungeon. 6/6 (hash_alone as before), hokej.hud_rules/hud_layer/pause_own/pause_frame/level_record PASS.
- Fast tier 6 of 6 PASS. No state hash can move: a pause is never a frame of the game, and counted runs never pause.

Files: engine/kernel/dungeon/dungeon.gd (+21, 575 lines), engine/kernel/dungeon/pause_case.gd,
engine/tools/selftest.d/893-dungeon-pause-menu.sh, engine/tools/selftest.manifest.tsv, engine/JOURNAL.md.

Stills: wp10-11-pause-kart.jpg, wp10-11-pause-shield-wall.jpg, wp10-11-pause-paddle.jpg (the card over the dimmed game,
no HUD text under it; compare wp10-05-pause-kart.jpg of 5 Dec).

Not built (plan 10's full WP-10-11): the house control panel the HUD draws during play (tl_hud_controls.gd, set_controls
opts strip/rows_max) and the games dropping their key lines in play. It needs an API minor from the Director and edits in
packs other lanes hold; say if you want it.

Note: I needed a fresh class-cache import mid-round (main brought TLKitVenue); the earlier stale-cache run is discarded.
