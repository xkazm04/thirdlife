Lane sound, night of 6 Dec, round 3: WP-04-11 biplane duel answers to the ear

Acceptance (plan 04, WP-04-11, "as WP-04-05", a loop row from frame 1, hash proof)
- red first (tests/bot_feel.gd + data/feel.json on the unchanged game): ok false, 0 loop rows, 18 of 25 rows heard (the
  guns' beep only on even frames, the loop manoeuvre silent) (red-bot_feel-biplane_duel.json).
- tl.sh bot --pack=engine/packs/biplane_duel --test=tests/bot_feel.gd: "ok":true,"outcome":"passed" at 821 frames;
  rows 25 = sound_rows 25 (18 shots, roll, loop, hit, shot down, crash, ram, skid), event_to_sound_max_f 0, loop rows 3
  (drone, rival drone, wind) from frame 1.
- node devx/bin/tl.mjs pack check biplane_duel: lint, smoke, 5 bots, invariants PASS; hashes 7/7 as recorded,
  bot:bot_feel new; tl hashes accept: 8 rows, 0 moved, 1 new (bot:bot_feel f26a40bba47ce7cf@821).
- mix (T5), docs/reports/FEEL-AUDIO-BASELINE.md "After WP-04-11":
  | bot | median | loudest tenth over | silent | peak | T5 |
  | bot_verbs (baseline bot, 20 s), before | -43.6 | 3.7 | 1 s | -14.7 | not met |
  | bot_verbs, after | -29.5 | 3.1 | 0 | -10.3 | not met (loudest tenth: the ACE on your tail the whole time) |
  | bot_feel scenes, after (13 s) | -30.4 | 9.4 | 0 | -4.6 | met |
  First take too loud (median -14.8, flat); levels cut twice in data/feel.json.
- node devx/bin/tl.mjs check --tier fast: 6/6 PASS (devx.test 356/356).

What a person hears: biplane_duel-sound-14s.mp4 (bot_feel's scenes, picture and sound, 720p) and its still.

Changed files (engine/packs/biplane_duel)
- new scripts/sound.gd, data/feel.json, tests/bot_feel.gd
- scripts/main.gd (494 -> 490 lines): loads sound.gd in _pack_setup, sound.tick(f) in place of the engine tone every 9
  frames; the TLAudio lines of the guns, a hit, shot down, the crash and a ram removed (the sheet plays them)
- pack.json (bot_feel, version 0.2.2), README.md ("What you hear", a Tests row); devx/hashes/biplane_duel.json;
  docs/reports/FEEL-AUDIO-BASELINE.md
Behaviour: sound only; no state hash moved.
Code vs plan: the rival's drone is a second unplaced loop whose level falls with distance (TLAudio.loop has no position).

Next: WP-04-09 shake in screen terms adds a kernel member (ctx.cameras.shake_share): which KERNEL_API number?
