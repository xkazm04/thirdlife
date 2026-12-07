Lane sound, night of 6 Dec, round 2: WP-04-05 shield wall answers to the ear (and its light hits stop shaking)

Acceptance (plan 04, WP-04-05)
- red first (tests/bot_feel.gd + data/feel.json on the unchanged game): ok false, distinct_contact_cues 1 (hit_metal for
  hit, block, parry, clash), light_shakes 1 of 1 light hits, whiff_sounds 0 of 1 (red-bot_feel-shield_wall.json).
- tl.sh bot --pack=engine/packs/shield_wall --test=tests/bot_feel.gd: "ok":true,"outcome":"passed" at 1212 frames;
  rows 13 = sound_rows 13, distinct_contact_cues 4 (impact_body, impact_big, impact_block, impact_parry), light_shakes 0,
  whiff_sounds 1 of 1, whiff_bursts 0, event_to_sound_max_f 0.
- node devx/bin/tl.mjs pack check shield_wall (slot k=1): lint, smoke, all 49 manifest bots, invariants (incl.
  invariants.bot_deterministic) PASS; hashes:shield_wall 51/51 as recorded, bot:bot_feel new.
- hash ledger: tl hashes accept --pack shield_wall: 52 rows, 0 moved, 1 new (bot:bot_feel 0c215ec8c9b90805@1212).
- 60 s recording against T5 (bot_clumsy, 3600 frames): median second -28.0 dB (baseline -35.0), loudest tenth -17.8,
  quietest -36.4, peak -1.0 dBFS, silent seconds 0 (baseline 8): T5 met. Added to docs/reports/FEEL-AUDIO-BASELINE.md.
- node devx/bin/tl.mjs check --tier fast: 6/6 PASS (devx.test 356/356, lineage 4/4: show.gd is a declared fork).

What a person hears: shield_wall-sound-30s.mp4 (30 s of bot_clumsy at level 0, picture and sound, 720p) and its still.

Changed files (all in engine/packs/shield_wall unless named)
- new scripts/sound.gd, data/feel.json, tests/bot_feel.gd
- scripts/show.gd: show.setup loads sound.gd; show.tick calls sound.tick; on_event hands every event to sound.on_event;
  the TLAudio lines of hit, blocked, parry, clash, guardbreak, splat, KO, star, charged_flash, phase2, tell and
  ko_moment removed (the sheet plays them); a light hit no longer shakes; banner() writes TLFeel.note(&"word", text).
  451 lines (was 458). The glint's beep stays.
- pack.json: tests + bot_feel.gd, version 0.1.2; README.md: "What you hear" table, two Files rows
- devx/hashes/shield_wall.json (the new row); docs/reports/FEEL-AUDIO-BASELINE.md (the after paragraph)
- main.gd, contact.gd, fighter.gd, brain.gd, data/contacts.json untouched (main.gd stays at 597 lines; its win cheer and
  horn now play bank cues through the kernel).

Behaviour: each outcome has its own sound scaled by the blow's damage; swings are heard as the wind-up lets go; a miss
adds a step; the crowd bed rises with the fight (0 to +6 dB over the cue's -6); the mate's fight is 6 dB quieter; light
hits do not shake. No state hash moved.

Code vs plan: the release whoosh comes from the WINDUP -> ACTIVE change seen in show.tick (the game has no release
event). The bot ticks before the pack, so its state-derived rows (release, whiff) are dated frame - 1.
Questions: none.
