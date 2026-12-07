LANDABLE: half_court pump fake (the owner's yes of 7 Dec). Tree cda856f8 + edits.

1. Window (met). shoot.fake_before_f 3 -> 9. New tests/bot_fake_window.gd presses Space through the input for
   4/6/9/10/12/20 frames. On main all six shoot. Now "4 f: fake; 6 f: fake; 9 f: fake; 10 f: shot; 12 f: shot; 20 f:
   shot". Selftest half_court.fake_window, block 985: TL_QUIET=1 --block=985 PASS (1 passed); manifest and weights rows
   added.
2. ALL-STAR aim 1.05 -> 1.0 (met). The sheets now fail any level aim over 1.0. Named in docs/ladders/half_court.ledger.md
   (the pack's experiment journal; engine/JOURNAL.md is outside my scope, say if you want a line there).
3. Bites on a person-length fake (met). bot_bite now taps 6 frames (was 1), steps back out of the guard's steal reach,
   and shares its 34000 frames across levels. Seeds 1-10: ROOKIE 152 of 197 bitten (0.77), PRO 76 of 222, ALL-STAR 28 of
   226 (0.12); 10 of 10 PASS.
4. Band cells vs the 6 Dec baseline (tl ladder --compare):
   - rookie newcomer: 12/20 + 17/20 = 29/40 (57..84). In band.
   - allstar sharp: 5/20. In band.
   - rookie idle: 0/20. In band.
   - pro regular: 8/20 + 7/20 = 15/40 (24..53). At the band's lower edge.
   - The window does not move pro regular: 6 seeds hash-identical with the window at 3 and at 9.
   - Its fall from 20/40 came with WP-05-07/08's rivals (11/20, then 9/20). A finding for the next rivals round. No
     interval apart.
5. Gates: tl pack check half_court 15/15 units PASS. Hashes accepted; diff PASS 15/15. Fast tier 6/6 PASS.
6. Legend (met): "SPACE: SHOOT (let go at top; tap = fake)". Still: lanes/fake/legend-tap-fake.jpg (1920x1080; it fills
   the width, so it may be tight in a narrower window). README key table: a tap (within 9 frames) = pump fake.

Hashes moved, and why
- playtest_newcomer 9300ef5b -> 5a96a677: the window (the newcomer's short taps now fake).
- sheet_allstar 45cdc026 -> 30381e84: aim 1.0.
- ball_scenes 3e2a137c -> af7d7055: the early release is now held 11 frames (a press of 8 would now be a fake).
- bot_bite 108b0de0 -> 91fa50ba: the test changed.
- smoke/invariants 5c7f694b -> e23857f5, contact_timelines 8219b371 -> 473d0e5f, first_level 67336abc -> efed1013: the
  legend text, which the view state carries. Re-run with the window back at 3, they keep the new hash.
- New: bot_fake_window cf289093.

Changed: half_court data/tuning.json, scripts/view.gd (legend line), tests/bot_fake_window.gd (new), bot_bite.gd,
bot_ball_scenes.gd, support/sheet.gd, pack.json 0.2.5, README.md; engine/tools/selftest.d/985-half-court-fake.sh,
selftest.manifest.tsv, selftest.weights.tsv; devx/hashes/half_court.json; the ledger. No kernel API.

Next: the test pilot fakes (P1, now possible); pro regular's fall since WP-05-07/08; the open-man pass ablation.
