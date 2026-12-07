LANDABLE: half_court broadcast HUD (the owner's style of 7 Dec) on the kit, API 1.41. Tree cbda5e2f + edits.

What a person sees now (AFTER stills in lanes/fake/, 1280x720 and 1920x1080, beside the BEFORE ones at the same seed
and frames; spec and inventory in half_court-HUD.md):
- One score bar top centre: CREW (yellow, their jackets) score, the clock, score QUARRY (purple). The tab under it shows
  SHOT n while a side has the ball, and the ROOKIE / PRO / ALL-STAR chip.
- A key strip bottom left, re-called when a key's meaning changes. With the ball: shoot, tap: fake / dunk / pass.
  Offence: move / call / jump / turbo. Defence: jump to block / steal / shove / turbo. Over: next level, play again,
  level. Plus "1 2 3 level" while the level keys work.
- TURBO bottom right, only while the bar is not full.
- Banners by place. FIRST TO 11 at the top at tip-off. A basket is a centre band in the scorer's colour with the score
  ("+1", "CREW 1 : 0"; SLAM! for a dunk). BLOCKED!, STEAL!, SHOT CLOCK and OUT go low. NEXT BASKET WINS is held at the
  top. "<SIDE> WINS" is held in the centre until a new match.
- All six old labels are gone (three bare lines top left, the bare score line, the plated clock, the 97 %-wide key
  line, the event word over the players).

Acceptance
- AFTER stills at start (40), after a basket (150), mid-play (600) and a stop (1500, OUT), plus 1650, at both sizes. The
  1500 BEFORE pair is captured from main's copy at the same frame.
- tl pack check half_court: 15/15 units PASS. hashes:half_court 15/15 as recorded: no hash moved. view.state keeps
  legend() and the banner words. The strip and the bar are not in the pack state.
- Fast tier 6/6 PASS (devx.test 355 pass).

Test expectation changed (named): tests/bot_first_level.gd read the level line from a label "level". It now reads it as
a person does: the bar's level chip plus the strip's rows. Its three checks are unchanged (ROOKIE and "1 2 3" at the
start, no "1 2 3" once the keys close, the level after a key).

Found on the way: the lint fence refuses Callable.call. The HUD change checks are plain code.

Changed: engine/packs/half_court/scripts/view.gd (580 lines), tests/bot_first_level.gd, pack.json (0.2.6, kernelApi
1.41), README.md; lanes/fake: half_court-HUD.md, before-*/after-* stills. No kernel change.

Questions: the pause card now lists the strip's rows of the moment, not main.gd's full six rows, because set_controls is
one list. Keep it, or should the kit keep a pause-card list apart from the strip's?
Next: a person's look in the exe (window resize, the dungeon frame with ESC in the strip); a score pop on a basket; the
test pilot fakes (P1).
