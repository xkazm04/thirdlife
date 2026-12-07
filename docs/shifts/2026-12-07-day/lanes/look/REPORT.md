LANDABLE: the biplane and the duel on the kit's 1.42 polish, plus the duel card's prose pass (lane look, day of 7 Dec)

What:
- Biplane (engine/packs/biplane_duel/scripts/hud.gd, kernelApi 1.42):
  - set_controls gets all 7 keys, so the Esc card lists every key. strip_rows gives the strip the keys of now: the 6
    flying keys, or "R fly again" once the match is over. The game calls set_controls again when that switches.
  - ENERGY has warn true. A move it could not pay for still turns the row red at once.
- Duel (engine/packs/duel/scripts/show.gd, kernelApi 1.42):
  - All 10 keys go to the Esc card. The strip shows the 7 fighting keys (bash and taunt were cut before), or "again"
    and "next rival" after a won match.
  - STAMINA has warn true. TIRED and RALLY keep their own colours. POSTURE gets no warn: it fills toward BROKEN rather
    than running out, so the warn colours would read backwards.
- set_broadcast_visible: neither game has a full-screen card of its own (their round and match cards are the kit's
  centre banners), so there is nothing to hide.
- bot_hud in both packs: the strip starts with the keys of now, and the pause card keeps all 7 / 10 keys.
- engine/cards/duel.json 0.1.2: the HUD sentence rewritten as short sentences in the house cards' form. It teaches
  strip_rows, warn, set_tag_bars and set_broadcast_visible; set_controls and set_tag_bars are added to its api list.
- engine/packs/lineage.json: shield wall's fork of the duel's show.gd re-pinned (HUD-only change). The note says why.

Acceptance:
- tl pack check: biplane_duel 9/9, duel 50/50. Hashes as recorded (no hash moved).
- Block 894 under TL_QUIET 3/0: biplane_duel 7 controls, 3 levels. Blocks 981 and 982 2/0 each.
- tl cards check PASS. Fast tier PASS 6/6.
- strip_dropped is [] at 1280x720 and 1024x768 for both games (dungeon window, read back at frame 420 and later):
  - biplane: 7 caps (ESC first) on 2 lines.
  - duel: 8 caps on 2 lines.
- The duel's log is clean: a windowed capture with the regular-hand ladder bot through round 1 into round 2's K.O.
  (frame 3,300) reports 0 script errors and 0 engine errors.

Stills (stills/):
- kit142-<biplane_duel|duel>-<1280x720|1024x768>-play-esc.jpg: play | Esc card.
- kit142-duel-bot-f3300-1280x720.jpg: the round-2 K.O. of the log run.

Fix (the Director's note: the duel's move cap read "W S A D"):
- engine/packs/duel/scripts/show.gd: the move row's actions are now forward, left, back, right (up, left, down, right,
  as the kart's fix did), so the strip and the Esc card read W A S D. lineage.json re-pinned again for that.
- Shield wall: its keys are set in scripts/main.gd:108, already [up, left, down, right], so it reads W A S D. Its
  show.gd sets no keys. Nothing for lane huda.
- Biplane: its steer row is the four arrows, drawn as one ARROWS cap (stills), so there is no order to fix.
- Re-run: tl pack check duel 50/50, hashes as recorded. Block 894 under TL_QUIET 3/0, block 982 2/0, fast tier
  PASS 6/6. Window read-back at 1024x768: strip [W A S D move ... Q taunt, ESC pause], dropped [].
- Still: stills/kit142-duel-1024x768-play-esc.jpg re-taken. kit142-duel-1280x720-play-esc.jpg is from before the fix
  (W S A D).
