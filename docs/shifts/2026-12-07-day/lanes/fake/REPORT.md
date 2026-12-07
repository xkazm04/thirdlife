LANDABLE: block 894 green again (half-court declares its full key list) + the kart's move keys read W A S D.
Tree: main ffeb7896 (fast-forward) + edits.

- Half-court (scripts/view.gd): the strip and the pause card get the full key list again. Rows: level (while the keys
  work), move, shoot/tap fake/jump, dunk, pass/call/steal, shove, turbo, play again, next level. The strip shows the
  first 6 (rows_max 6). The context rows (_strip_rows) are kept, for the kit's polish round to split card and strip.
  view.state()["legend"] is unchanged.
- Kart (scripts/view/hud.gd): the drive row's actions are ordered forward, left, back, right, so the caps read "W A S D".
- pack.json: half_court 0.2.7, bumper_kart_football 0.2.3.

Gates
- TL_QUIET=1 selftest.sh --block=894: PASS dungeon.controls (7 of 7: bumper_kart_football 7/3, half_court 9/3,
  shield_wall 10/4, biplane_duel 7/3, parkour 5/0, hockey 10/0, seed_paddle 1/1). PASS dungeon.levels_take (4 of 4).
  PASS selftest.manifest.
- tl pack check half_court: 15/15 units PASS, hashes 15/15 as recorded.
- tl pack check bumper_kart_football: 13/13 units PASS, hashes 13/13 as recorded.
- Fast tier 6/6 PASS (devx.test 355 pass).

No hash moved. The strip is not in the pack state.
Not looked at yet: the longer strip in a window. Main now opens a dungeon behind an "ENTERING... checking the game" card
that outlasts 120 frames, so my 120-frame still showed only that card. Stills at 1024x768 and 1280x720 come with the
adoption round.
