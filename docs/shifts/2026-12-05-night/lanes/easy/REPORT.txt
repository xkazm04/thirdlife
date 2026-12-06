LANDABLE: WP-10-05 (lane easy, night of 5 Dec 2026). No new API members: no KERNEL_API bump (packs say 1.33).

Acceptance (plan 10, WP-10-05)
- dungeon.controls PASS "7 of 7": kart 7 controls / 3 levels, half-court 5/3, shield wall 10/4, biplane 10/3, parkour 5/0,
  hockey 3v3 10/0, paddle 2/0 (from each counted dungeon's result line). Red first: main's kart result has no controls, no levels.
- dungeon.levels_take PASS "4 of 4": start tap of the hardest level -> kart allstar, half-court 2, shield wall 3, biplane 2 by frame 5.
- New block 894-dungeon-controls.sh; manifest rows written (selftest.manifest PASS).
- lint and smoke --frames=300: exit 0 for all seven. Smoke hashes are equal to a copy of main (83f91c60) for all seven.
- tl pack check: kart, half_court, shield_wall, biplane_duel, parkour, seed_paddle PASS. hockey 58 of 59: invariants NOT RUN
  (many_budget clock check, machine busy; the gate lane's run on main says the same). Every bot hash equals the gate
  lane's records of main tonight (kart 11, half-court 12, shield wall 52, biplane 7, parkour 21, hockey 58); paddle
  bot_win_regular 1dbba8e42b601971 as recorded on 2 Dec.
- Regression: dungeon. 6/6 (hash_alone as before), dungeon.pause_menu 5/5. Fast tier 6 of 6 PASS.
- Full tier: the Director's, at the verdict, as you said.

Behaviour
- Esc in these seven games shows their controls (from the live bindings) and, in four, the Level row. A person's first play
  starts the kart, half-court, shield wall and biplane at their easiest level (ROOKIE / ROOKIE / level 0 / ROOKIE).
- No action, key, sim, bot, camera or data file changed; each game's own key line stays until WP-10-11.
- dungeon.gd controls_now skips a HUD queued for deletion (the 3v3 hockey rebuilds its HUD on a mode change).
- State hashes moved: none.

Files: scripts/main.gd and pack.json (kernelApi 1.33) of bumper_kart_football, half_court, shield_wall (597 lines),
biplane_duel, parkour, hockey, seeds/seed_paddle; engine/kernel/dungeon/dungeon.gd (1 line);
engine/tools/selftest.d/894-dungeon-controls.sh; selftest.manifest.tsv, selftest.weights.tsv; engine/JOURNAL.md.
Pack versions not bumped (no content change); say if you want patch bumps.

Stills: wp10-05-pause-kart.jpg (BOTS ROOKIE: first play at rookie), wp10-05-pause-shield-wall.jpg (10 controls, a level
picked; the scripted window lost focus so the held keys were pressed again: three Rights, not two).

Next: WP-01-10 half-court first match, then WP-01-11.
