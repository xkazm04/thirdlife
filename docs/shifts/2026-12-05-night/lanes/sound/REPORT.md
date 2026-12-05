Lane sound, round 2: WP-04-03 + WP-04-04, the sound bank behind TLAudio, its first content and the sound board
(kernel API 1.37 by the Director's queue; API.md section 35)

Acceptance
- bash engine/tools/selftest.sh --blocks=722-sound-bank.sh: PASS sound.bank_table (54 cues, 0 faults; an unknown row
  key and an unknown take key refused), sound.bank_takes (takes [0, 2] on two frames, two streams), sound.bank_gap
  (record 2, ledger 2, players 1), sound.bank_loop (held, set_loop -4.0 dB, looped, stopped, 1 ledger row),
  sound.bank_fallback (beep's fallback and all 23 old presets byte-equal to the pre-bank tone; a synth loop of 55.000
  whole cycles), sound.bank_record (the record list as before: 5 rows, an unknown name none, a call in the gap and the
  unplaced calls of an off-stage pack recorded, only the 2 placed calls played), sound.bank_files (138 takes, 0
  missing), sound.board_lint (fence ok, bypasses []), sound.board_smoke (54 cues, 54 presses, missing []).
- red first: not run as a separate red; on main sound_bank.gd and the case script do not exist (the case cannot start).
- blocks 721, 841 (core.rink.audio: recorded=play,loop,say,stop unchanged), 842, 867: 15/15 PASS.
- bash engine/tools/seeds.sh: 39 passed, 0 failed (seed_wall puts sound counts in its state).
- node files line: PASS files 54.
- node devx/bin/tl.mjs arch: PASS (15 rules; uid-orphans clean after the import).
- hash proof: 24 of 24 state_hash@frames equal, base = git archive bc2fe503 (main with WP-04-01, imported) against the
  branch: seed_wall smoke + 3 bots, hokej smoke + 3, half_court smoke + 3, shield_wall smoke + 11 (hashes-wp0403.txt).
- node devx/bin/tl.mjs check --tier full --only world (slot k=1): PASS world, found 16 / completed 16 (the 15 games
  of 29 Nov and the sound board, which joined games.json). dungeon.list PASS (11 rows), home.trophies.census PASS
  (5 of 11 report a winner; ex_soundboard: none, as a board should).
- node devx/bin/tl.mjs check --tier fast: 6/6 PASS, 363/363 units.

What a person hears (unheard by any builder): the sound board. Exe: main menu, Dungeons, "Sound board" (last row).
Or: node devx/bin/tl.mjs play engine/kernel/examples/ex_soundboard. Keys A-Z play the 26 cues of a page, Tab turns the
page (3 pages), 1 / 2 / 3 soft / mid / hard, 0 no strength, a loop cue toggles on its key, Space stops loops. "?" marks
every cue: all 54 are "heard": false. Still of the board in a window: soundboard.jpg. Figures per cue: BANK-TABLE.txt (pick.py: seconds, attack, centroid, source).

Changed files
- new engine/kernel/feel/sound_bank.gd, sound_bank_case.gd (+ .uid), engine/kernel/data/sounds.json,
  engine/kernel/audio/ (49 .ogg + .import, 1,089,963 bytes, copied from engine/cores/rink/audio, which is untouched),
  engine/kernel/examples/ex_soundboard/, engine/tools/selftest.d/722-sound-bank.sh, engine/tools/audio/pick.py
- engine/kernel/api/tl_audio.gd (the bank; play opts strength / pitch; loop, set_loop, stop_loop, cues, cue_info,
  user_db), tl_audio_sound.gd (play_cue / loop_cue with gap, voices, last take; hard limiter -1 dBFS on Master; the user
  gain), manifest.gd 1.37, API.md (header, section 13, section 35), JOURNAL.md, engine/boot/dungeons.json and
  games.json (the board's row, both: export.sh refuses a dungeon that games.json does not carry), docs/generated/*,
  selftest.manifest.tsv (+9), selftest.weights.tsv (+1)

Behaviour changes
- Every TLAudio call in every pack now plays a bank cue (thirdjam renders or a kernel synth) on the TL_sfx / TL_crowd /
  TL_ambience bus, with takes, pitch spread, gap and voice limits; contact sounds pick soft / mid / hard takes by
  impulse (same gain law as before). Unplaced sounds of an off-stage pack are not played. A Master limiter at -1 dBFS.
- The record (TLAudio.events) is unchanged; TLAudio.loop adds rows {frame, preset, kind: "loop"} (a new call).
- Plan deviations: crowd_roar is two more goal cheers (win is sting_win); tick is a short signal (thirdjam's clock is a
  9 s run); impact_body hard adds mallet_bonk and dive_block_hit (thirdjam's check at full strength is a bright ice
  spray, kept for hit_ice).

Not done: the limiter's effect on hokej's mix is measured in WP-04-02 (hokej's peak was -3.8 dBFS, under the ceiling).
Questions: none.
