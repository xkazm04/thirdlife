LANDABLE: WP-10-04 (lane easy, night of 5 Dec 2026), kernel API 1.33

Acceptance (plan 10, WP-10-04)
- selftest dungeon.pause_menu: 5 PASS (card, bindings, level, first_play, counted). New block 893-dungeon-pause-menu.sh,
  case engine/kernel/dungeon/pause_case.gd; manifest rows written (selftest.manifest PASS, 5 cases).
- dungeon.: list, bypass, refused, hash_alone, trips, watchdog PASS (hash_alone hashes as before).
- hokej.pause_own, hokej.pause_frame PASS. menu.pages/.versions/.variants PASS.
- ui.census: 5 PASS with card.load, card.pause, card.refuse added (22 screens; counts 6/131/0/9/16 = the baseline, none raised).
- tl arch: api-v1 (1.33, 800 members), api-index-fresh, size-ratchet, uid-orphans PASS. Fast tier 6 of 6 PASS.
- Real input path, window: Esc, Down, Down, Right, Enter -> "restart at t_pro" -> the hub reopened -> "starts at t_pro";
  Restart again kept t_pro; prefs file holds it; no trophy on either restart (one on the final quit).
- Full tier NOT RUN: the machine sat at 75-97 % CPU all round. Ask: run it now, or at the Director's landing?

Behaviour
- Esc in the 7 non-rink dungeons: Resume, Restart, Level (packs that offer levels), Controls (packs that declare them), Leave.
  Until WP-10-05 no pack calls the new members, so a person sees Resume, Restart, Leave.
- A person's first play of a pack with levels starts at the stored pick, else the easiest. Counted runs: no tap, no prefs.
- Load, refuse and pause cards now scale with the window (designed at 1080, every text 24 or more there; it was 20-22, unscaled).
- Census rule: no_focus does not count a screen with nothing to act on (the load card).
- Deviation: a pack with neither call shows Resume, Restart and Leave (decision 4 makes Restart every pack's); the plan's case line said Resume and Leave only.
- State hashes moved: none (counted runs untouched; dungeon.hash_alone PASS).

Files: engine/kernel/api/{tl_input,tl_hud,tl_context}.gd, engine/kernel/runner/manifest.gd (1.33), engine/kernel/API.md (section 31),
engine/kernel/dungeon/{dungeon.gd (575->555), cards.gd, prefs.gd, pause_case.gd} + uids, engine/boot/hub.gd, engine/ui/census/{census,screens}.gd,
engine/tools/selftest.d/893-dungeon-pause-menu.sh, selftest.manifest.tsv, selftest.weights.tsv, engine/JOURNAL.md,
docs/generated/{API-INDEX.md, API-V1.json, REPORTS.md} (tl arch --index).

Stills (lane folder): wp10-04-pause-card-levels-keys.jpg (a scratch pack under .tl with 7 controls and 3 levels, Play at PRO picked by keys),
wp10-04-pause-biplane.jpg (a real game, no declarations yet), wp10-04-pause-hokej-own-card.jpg (the rink game's own card, unchanged, ROOKIE).
Note: the first two capture runs recorded a play in the dev user dir's Home (app_userdata/Third Life Engine/home: biplane 1 play, hokej 1 play) before I set TL_HOME_BUILD_DIR; the exe's save was not touched.

Next: WP-10-05 (seven dungeons declare), WP-01-10, WP-01-11.
