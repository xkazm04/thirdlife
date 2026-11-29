# Lane G-shield (night of 29-30 Nov 2026): the house game Shield wall and the rig's fight-feel opt-ins (RIGS.md "Fight
# feel opt-ins"). rig.optin.gym: the gym bot with upper_blend, fight_blend_cap and plant_soles on: every key answers in
# 3 frames, no pop, no sole under the floor. shield.timeline.light_parried: one written contact timeline holds.
SW="$HERE/../packs/shield_wall"
check rig.optin.gym 0 bot "--pack=$SW" --test=tests/bot_gym.gd -- '"outcome":"passed"' 'gym: PASS'
check shield.timeline.light_parried 0 bot "--pack=$SW" --test=tests/bot_timeline_light_parried.gd -- '"outcome":"passed"' 'as written'
