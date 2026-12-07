Lane sound, night of 6 Dec, round 1: WP-04-02 the ear instrument (record a round, read its mix)

Acceptance (plan 04, WP-04-02)
- slot.sh 1 sound -- bash engine/tools/audio/record.sh engine/packs/hokej .tl/audio/hokej06.wav 3600
  "PASS record hokej tests/bot_match_hand.gd 3600 frames" (7 Dec 01:01, tonight's tree); mix.py: median second -27.3 dB,
  loudest tenth -21.2, quietest tenth -31.4, whole -26.0, peak -3.8 dBFS, silent 0 %: the same figures as on 5 Dec.
- the instrument's own proof, hokej against K6 (REPORT-r3: median second -27.1, peak -3.8): -27.3 and -3.8, within 2 dB.
- node devx/bin/tl.mjs arch: PASS reports-index-fresh (86 reports) and the other 14 rules.
- KEEP_MP4=1 (picture and sound for a person's before / after): PASS record 600 frames; hokej_clip.mp4 h264 + aac, 10 s (5.2 MB, kept under .tl/).
- node devx/bin/tl.mjs check --tier fast: 6/6 PASS (arch 15/15, devx.test 347/347, lineage 4/4).

The baseline (docs/reports/FEEL-AUDIO-BASELINE.md): 7 games, 60 s from frame 0 of the bot that plays a round, recorded
6 Dec 00:41-01:12 on main 17692ac2 (the bank in); the engine code on main is unchanged since (only three READMEs).
  hokej -27.3 median / peak -3.8; robot soccer -30.3 / -3.6; arsenal -26.6 / -3.8: T5 met.
  half-court silent 48 of 60 s (median: no sound), karts 28 s, shield wall 8 s, biplane 3 s (and flat: loudest tenth
  3.7 dB over its median): T5 not met. The four games lack a bed; WP-04-05 / 06 add one.

The limiter's measured effect on hokej (the Director's ask): the same 3600 frames recorded back to back on main
bc2fe503 (no bank, no limiter) and on 17692ac2 (the bank, a hard limiter at -1 dBFS on Master): identical figures to
0.1 dB (median -27.3, loudest tenth -21.2, quietest -31.4, whole -26.0, peak -3.8 both); per second the two differ by
at most 0.13 dB, mean 0.013 dB. Hokej peaks at -3.8 dBFS, so the limiter never acts on it. Within the plan's 1 dB.

Changed files
- engine/tools/audio/record.sh, engine/tools/audio/mix.py (committed as WIP e13c3845; unchanged tonight)
- new docs/reports/FEEL-AUDIO-BASELINE.md; docs/generated/REPORTS.md (tl arch --index)

Behaviour: none (tools and a report). No state hash moved (no engine file changed).

Notes: the movie writer records at 1920x1080 whatever --resolution says (Godot's movie size follows the project's
viewport), so a recording takes about 4.5 minutes for 60 s of game (the MJPEG encoding is most of it); the figures are
not affected. The run ends with a script error at exit ("lock on a null value" in worker.gd _wd_run): --quit-after stops
the bot before it finishes, as record_ours.sh of lane K6 did; the wav is whole.
Wav files stay under .tl/audio/ (not in the repo).
