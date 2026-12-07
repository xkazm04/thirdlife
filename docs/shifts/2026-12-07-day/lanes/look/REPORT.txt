LANDABLE: the biplane's broadcast HUD (lane look, day of 7 Dec; kernel 1.41 kit)

What (biplane_duel):
- scripts/hud.gd rewritten on the kit: score bar YOU | score | clock (or PRACT in a drill) | score | VESPER, both hulls
  as the side meters, "R1" and the level chip under the clock; ENERGY (red while a move is refused) and KM/H status
  rows; key strip (steer, guns, boost, roll, loop, brake; new match on the pause card); one banner at a time: ROUND n
  with "first to 2 · put the cross on her and hold SPACE" (centre, the 90-frame lead-in, guns cold), round and match
  results (centre, held, winner's accent), SHOT DOWN!, YOU ARE HIT!, ON YOUR TAIL! (Q roll / E loop / turn hard),
  NOT ENOUGH ENERGY, STALL (lower), EDGE OF THE VALLEY and ROLL/LOOP QUEUED (top).
- Gone: the top box, the ROUND/level/FIRST TO 2 line, the top-right Vesper hull panel, the bottom-left panel, the
  always-on 1,400-unit key bar, the big words over the middle in flight. Kept on the world as aiming aids: the gun
  cross, Vesper's box with her distance and the lead ring, the edge arrow (text now "NN m"; distance labels 16 units
  of 1080, were 11/12), HIT over her.
- scripts/main.gd: one line (hud_art.controls()); pack.json kernelApi 1.41 and tests/bot_hud.gd; README (keys line,
  a "The screen" section).

Acceptance
- tests/bot_hud.gd (new): one whole match at pro through a regular hand, the kit read back every frame at 1280x720 and
  1920x1080: "you 2-0 in 10952 frames ... HUD: 10950 frames at 2 sizes, faults 0, banners ROUND 1, ON YOUR TAIL!,
  LOOP QUEUED, EDGE OF THE VALLEY, YOU TAKE THE ROUND, ROUND 2, STALL, SHOT DOWN!, YOU WIN THE MATCH"; no overlap, no
  centre banner in the fight, the bar's scores equal the match's.
- tl pack check biplane_duel: lint, smoke, 6 bots, invariants PASS; hashes 8/8 as recorded, new row bot:bot_hud
  (accepted: a new bot). No row moved. (Run before the distance-label size change, drawing only.)
- Block 981 (look.hud.biplane): PASS, as the gate runs it (TL_QUIET --block=981) after the label change; manifest rows.
- Fast tier: PASS 6/6.

Stills (stills/): hud-biplane-<1280x720|1920x1080>-f<60|600|1500>-before-after.jpg (bot_verbs, the BEFORE moments: a
drill, so the clock reads PRACT); hud-biplane-match-1280x720-f<60|1800|5400>-after.jpg (a real match: the ROUND 1 banner,
a fight, Vesper with a nearly empty hull meter).

What the eye may still question: "LEFT RIGHT UP DOWN" is a long cap (the arrows' names from the live bindings); the
edge arrow can sit near the bar's right end when she is high and right.
Next: adopt the kit polish (status read-back, full pause-card list) when it lands; strip shortening for arrow keys.
