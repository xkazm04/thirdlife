LANDABLE: the duel's broadcast HUD (lane look, day of 7 Dec; kernel 1.41 kit)

What (duel):
- scripts/show.gd on the kit: score bar YOU (cabin_trim) | round wins | round clock (up) | round wins | the rival's name
  without "THE " (curb_red), both healths as side meters; tab ROUND n; chip STARS a:b once a taunt star is won (Roboto
  has no star glyph; the tab holds 10 glyphs), else CHAMPION from rung 3. STAMINA (TIRED / RALLY) and POSTURE (BROKEN)
  status rows. Over the rival: the existing word tag (HEAVY, BASH, UNBLOCKABLE, OPEN) plus his health and posture as
  the kit's tag bars (the tag follows the new body each round). show.banner/cue keep their signatures (main.gd and
  lessons.gd unchanged): round start/end and the match card centre (held), FIGHT! top, the moments lower priority 2,
  cues lower priority 1 split at ": " / "! " / ". " into title and sub, the sub ended at the last whole sentence under
  78 glyphs; a cue in the same frame as a centre banner becomes its sub. set_controls declared for the first time
  (strip: move, light, heavy, block, roll; the rest on Esc's card). Cut: the text-glyph bars, the CROWD bar, the
  1,500-frame key line. "★ STAR!" reads "STAR!".
- pack.json kernelApi 1.41, tests/bot_hud.gd; README "What you see"; lineage.json: shield wall's show.gd fork re-reviewed
  against the new source (sha 723be8c2, why extended; shield wall keeps its own HUD).

Acceptance
- tests/bot_hud.gd: one best-of-3 against the Duelist, regular hand: "HUD: 3408 frames at 2 sizes, faults 0", 22
  banners seen; its hash af05f749@3411 equals the duelist x regular ladder cell's before the change (the same match).
- tl pack check duel: lint, smoke, 48 bots, invariants PASS; hashes 49/49 as recorded + new bot:bot_hud (accepted).
- Block 982 (look.hud.duel) PASS, also as the gate runs it; duel. 8/8.
- engine/cards/duel.json (the Director's go): the api list names TLHud.score_bar, TLHud.banner, TLHud.set_status in place of
  TLHud.add_label. tl cards check: PASS shape, references, coverage. Fast tier: PASS 6/6, 382/382 units.
- The card's prose (line 101: moments "in big letters in the middle of the screen") still describes the old layout;
  the kit puts in-play moments low. Worth a card text pass with the other house cards.

Stills (stills/): hud-duel-<1280x720|1920x1080>-f<60|600|1500>-before-after.jpg, hud-duel-1280x720-f<1000|1930|3300>-after.jpg
(a cue, the stars chip, K.O. ROUND TO YOU), hud-before-duel-*.jpg.

Kit asks (hudkit): TLHud._process line 498 reads a tag node's global_transform without is_inside_tree (it stopped a
window run at frame 2 with 21 errors until the duel re-pointed its tag); a tab longer than 10 glyphs.
