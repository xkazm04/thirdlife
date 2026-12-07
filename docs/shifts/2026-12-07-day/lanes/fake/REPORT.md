LANDABLE: half-court and the kart adopt the kit's 1.42 polish (card keeps every key, the strip shows the keys of now).
Tree: main 1daa6f54 + edits.

What changed
- Half-court (scripts/view.gd):
  - set_controls(full list, {strip: true, strip_rows: _strip_rows(context)}).
  - The card lists all 8-9 keys: level while open, move, shoot/tap fake/jump, dunk, pass/call/steal, shove, turbo,
    play again, next level.
  - The strip shows the rows of now: with the ball, before the clear, offence, defence or the end, plus level while
    the level keys work.
  - TURBO status row: warn true.
- Kart (scripts/view/hud.gd):
  - The card keeps all rows (restart and next level included).
  - The strip shows drive, boost, jump/flip, level while open, ball cam.
  - BOOST status row: warn true, in place of the fixed colour.
- Neither game has a full-screen card of its own (the end is a kit banner), so set_broadcast_visible is not needed.
  The frame's pause card already hides the kit (stills).
- pack.json: kernelApi 1.42 in both; half_court 0.2.8, bumper_kart_football 0.2.4.

Acceptance
- strip_dropped is [] at 1024x768 and 1280x720, every 60 frames over 1800 frames (a throwaway probe in .tl that
  prints broadcast_state(), windowed capture runs). Contexts seen:
  - half-court: with the ball, with the ball + level, offence, defence
  - kart: with and without level
  - The strip wraps to 2 lines at 1024 in both games and in the kart at 1280; 1 line for half-court at 1280.
- Stills in lanes/fake/, frame 420 (after the ENTERING card), dungeon frame, at 1024 and 1280, play and Esc card:
  - adopt-half_court-{1024,1280}-{play,card}.jpg
  - adopt-bumper_kart_football-{1024,1280}-{play,card}.jpg
  - Esc pause is first in the strip; no key dropped. The card lists every key, and the bar and strip are hidden
    behind it.
- TL_QUIET=1 selftest.sh --block=894: PASS dungeon.controls (7 of 7: kart 7/3, half_court 9/3, ...). PASS
  dungeon.levels_take (4 of 4).
- tl pack check half_court 15/15 PASS, hashes 15/15 as recorded. bumper_kart_football 13/13 PASS, hashes 13/13 as
  recorded. Fast tier 6/6 PASS.
No hash moved: the strip, the card and the status colours are not in either pack's state.
