LANDABLE: WP-02-03 TLStyleMood (lane look; built 5 Dec, finished 6-7 Dec)

Kernel API 1.38 (KERNEL_API, API.md section 36; 1.36 left unused as the Director ruled).

Acceptance
- Red first (5 Dec): block 881 before the class existed: 5 FAIL "stopped run: no MOOD DONE" (mood_case.gd does not
  parse without TLStyleMood).
- TL_QUIET=1 selftest.sh --block=881 (as the gate runs it): 5 PASS (names; plan "dusk t 0.75 k 1.70; clock t 0.68;
  clouds 0.25"; refuse; headless "apply false, asked 'dusk'"; noon "48 keys equal"), PASS selftest.manifest.
- style. 27/0, celsurf. 9/0, look. 27/0, home.daynight 14/0 (unchanged), kit.selftest 122/122.
- tl arch PASS (api-v1: one class more, TLStyleMood; api-index-fresh after arch --index on the merged tree).
- Window proof (mood_case.gd --mode=window, run once): "apply true; dusk moved 22 of 38 values (sun, reach 120, fog,
  sky, grade); lamp 2.0 -> 3.40 -> 2.00; after clear every value equal; renderer answers globals: false". This
  machine's renderer returns null for global_shader_parameter_get, so the five globals are not read back; clear writes
  them through TLStyle._register_globals (plan 02 F11: install alone leaves them).
- tl check --tier full --only world,packs: PASS packs 261/261 verb runs, hashes 261 of 261 rows as recorded (10 ledgers); PASS world 16/16 games, world = alone.
- Fast tier: PASS 6/6 steps, 373/373 units.

Stills (stills/): wp0203-before.jpg (a kit venue at the style's noon), wp0203-after_dusk.jpg (dusk, clouds 0, reach
120: the masts' pools read), wp0203-after_night.jpg (night: lamps x2.4 carry the field), wp0203-cleared.jpg (after
clear: as before), wp0203-quad.jpg (the four together). The lamp rule k = 1 + lamps is kept on that evidence.

Changed: new engine/style/tl_style_mood.gd (+uid), engine/style/day/mood_case.gd (+uid; moved out of style/ top level,
whose files the API indexer reads as surface), selftest.d/881-style-mood.sh, manifest + weights rows, STYLE.md (new
section, Day's caller line), API.md (header 1.38, section 36), manifest.gd 1.38, docs/generated (index regenerated on
the merged tree).
Behaviour: none until a pack calls it (no pack does in this package). Headless it only records the name, so no state
hash can move; no hash moved.
Code against plan: the plan's window proof reads the globals back; this renderer does not answer, so the proof compares
the rig (sun, reach, fog, sky, grade, lamps) instead.
Next: WP-02-04 palette, WP-02-05 venue kit, WP-02-07 robot stadium, WP-02-06 kart part A.
