LANDABLE: the kart's broadcast HUD (lane look, day of 7 Dec; kernel 1.41 kit)

What (bumper_kart_football):
- new scripts/view/hud.gd (93 lines, drawing only): score bar RED | score | clock | score | MINT in the teams' colours,
  level chip under the clock, overtime as "OT 1:54" (set_clock_text); BOOST status row with its bar; key strip (drive,
  boost, jump/flip, "1 2 3 level" only while levels are open, ball cam on/off; rows_max 5, the rest on the pause card);
  banners, one moment at a time: countdown 3 2 1 (centre, held), GO! (top: the ball is live), GOAL with "RED SCORES
  1 : 0" (centre, held, team accent), the final card "RED WINS" / "DRAW" with "R play again / ENTER next level / 1 2 3
  level" (centre, held), DEMOLISHED and NO BOOST (lower).
- scripts/main.gd 600 -> 560 lines: the 8 labels, the H keys toggle (hint_f, session_live_f) and the HUD text go; the
  empty-tank click stays. Scores are pushed each frame (a restart makes a new TLRules).
- pack.json kernelApi 1.41; tests list + bot_hud.gd. README (H row gone, hud.gd row).
- tests: bot_first_match reads the kit back (scores, clock, banner 3 2 1 / GOAL / WINS, the strip full 1198 frames);
  bot_first_level reads the level chip and the strip's level row. One check is weaker: the boost row is checked
  present, not its value (broadcast_state lists status ids only); ask for hudkit below.

Acceptance
- No text over the play field but banners; nothing overlaps: tests/bot_hud.gd (new), a one-minute round through a
  regular hand at pro, every frame at 1280x720 and 1920x1080: "HUD: 10816 frames at 2 sizes, faults 0, banners 3, 2, 1,
  GO!, GOAL, RED WINS"; no centre banner while the ball is live.
- bot_first_match: "HUD lies 0 over 19980 frames; first move 33 f after GO; end card true". bot_first_level: ok.
- tl pack check: lint, smoke, 10 bots, invariants PASS; hashes 12/12 as recorded, one new row bot:bot_hud (accepted:
  new bot, its hash ec9e7f09 equals bot_camera's, the same round). No row moved.
- Block 980 (look.hud.kart): PASS, also as the gate runs it (TL_QUIET --block=980); manifest + weights rows written.
- kart.gym, kart.contact PASS. Fast tier: PASS 6/6.

Stills (stills/): hud-kart-<1280x720|1920x1080>-f<60|600|1500>-before-after.jpg (same camera and frames as BEFORE),
hud-kart-1280x720-goal-after.jpg (the overtime GOAL banner).

Question for hudkit: broadcast_state "status" gives ids only; with the readings (value, frac) the boost check could
compare the number again.
Next: the biplane (drafted in .tl/drafts, not in this tree).
