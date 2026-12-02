Lane home, night of 2 Dec 2026. Round 1: WP-08-01 + WP-08-02. LANDABLE.

WP-08-01 One settings file for the Home
- Red first (tree as cut): 769 0/4. both: calls log "settings.json: unknown key 'schema'"; cap: clock "unknown key 'llm_calls_per_day'"; legacy and bad also red.
- After: PASS home.settings.both, .cap, .legacy, .bad; HOME settings ok. Met.
- home.daynight 14 passed 0 failed; home.command 29 passed 0 failed. Met. No daynight expectation moved (its refused files stay refused).

WP-08-02 The results card tells the truth
- Red first: 777 unjudged fail, counts 'played 1 time   ·   won 0' (judged and census passed).
- After: PASS home.trophies.judged, .unjudged ('played 1 time', head 'Results', file entry {"plays":1,"wins":0}), .census; HOME trophies ok. Met.
- Census: 5 of 10 report a winner: bumper_kart_football, shield_wall, hockey, parkour, seed_paddle; none: hokej, robot_soccer, arsenal_hockey, half_court, biplane_duel.
- home.results-card 4/0; home.unlocks 4/0. Met.

Gates (all through slot.sh)
- node devx/bin/tl.mjs check --tier fast: exit 0, 6/6 steps, 299/299 units.
- bash engine/tools/selftest.sh home.: 231 passed, 0 failed.
- tl check --tier full --only world: PASS 15/15 (world = alone).

Changed files
- New: engine/kernel/world/home/home_settings.gd (+.uid), home/settings_case.gd (+.uid), engine/kernel/world/build/trophies_case.gd (+.uid), engine/tools/selftest.d/769-home-settings.sh, 777-home-trophies.sh.
- Edited: home/day_cycle.gd, build/command_calls.gd, build/trophies.gd (judges), kernel/dungeon/results_card.gd (of_play judged, text_of), kernel/dungeon/dungeon.gd (one line), BUILD.md (two file rows, N row), COMMAND.md (the cap), PATCHES-M4.md (P3 answered).

Behaviour changes
- settings.json is now one file for both readers: the clock keeps the cap, the cap-only 26 Nov form reads and gets the schema on the next clock save. A key neither knows is refused by both, and the file is never written over. Clock saves are now whole writes (temp file, read back, rename). Same bytes as before for a clock-only file (checked against a literal in the case).
- The calls log's message for a non-object file changed from "settings.json is not a JSON object" to "settings.json: not a JSON object" (one reader, one wording). No test held the old string.
- A results card for a pack with no TLRules has "judged": false and no "won N". trophies.json is unchanged.

Notes and questions for the Director
- engine/JOURNAL.md lines were not written: five lanes append to its end and would conflict. Suggested line: "WP-08-01/02 (home lane, 2 Dec): one settings.json reader (769), card says no 'won 0' for packs without TLRules (777)."
- Contract words for tl.home-settings/1 are decision 3 (contracts/BUILD.md is yours). F13 still applies: tl arch's schema rule cannot see the hyphenated name.
- shield_wall's two TLRules: which one trophies reads is unchanged and still not verified (decision 2).
- Nothing was judged in a window: these are file and card-data changes, and the card text is checked through text_of. No still was taken.
- Plan versus code: line numbers had moved a little; no disagreement in substance.

Next three: WP-08-08 (docs truth), WP-08-04 (arrive where you left; 772), then whatever the Director names.
