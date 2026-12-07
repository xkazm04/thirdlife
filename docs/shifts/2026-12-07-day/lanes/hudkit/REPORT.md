Lane hudkit, day of 7 Dec, round 4: the kit's polish (items 1, 2, 5-9, QA K1-K5, freed-tag guard, latest-news banners)
KERNEL_API 1.42 (Director, Q1 a): TLHud.set_broadcast_visible(on).

Item 1 is an opt of set_controls; item 6 is the one new call (1.42); docs/generated regenerated (tl arch --index).

Items
1. Pause card vs strip: set_controls(full_rows, {"strip": true, "strip_rows": rows_of_now}). The card (controls())
   keeps every row; the strip shows strip_rows; calling again on a swap never restarts the 1,200 frames.
   Cases hud.strip.card_full (7 card rows, strip 2), hud.strip.rows_back.
2. No key dropped silently: one line as drawn, then tight caps (padding 8, gap 8, cap min 22), then a second line 26 px
   above; only then a row is left out, listed in broadcast_state().strip_dropped (+ strip_lines). Cases
   hud.strip.two_lines, .dropped_listed, .none_dropped (shield wall's 7 keys at 720p: 2 lines, none dropped).
   Still: POLISH-shield_wall_strip_f200_{1280x720,1024x768}.jpg (E bash, TAB foe kept; two lines).
5. Banner text wider than its room shrinks toward the floor (16 px) first, ellipsis only at the floor (centre, lower
   and top titles and subs). Case hud.kit.banner.centre_fit (a long centre title drawn whole at 33 pt in a 960-unit
   window; the sub cut with an ellipsis at the floor; all inside the safe area).
6. TLHud.set_broadcast_visible(on) (1.42): hidden, nothing drawn, banners and the strip's frames wait (hud.kit.visible).
10. Freed-tag guard: a tag whose node left the tree or was freed hides itself and its bars (hud.kit.tag_freed).
11. Banners: equal or higher priority replaces the shown one at once (latest news wins); lower queues
    (hud.kit.banner.latest_wins; the hold case now queues a lower one).
12. The tab under the clock holds 16 letters and grows to fit (no 10-letter cut).
QA K1 Esc is a fixed first cap that never drops; 2-3 lines and up to the status column before any drop
   (hud.strip.none_dropped: shield wall's 7 rows + Esc at 1024x768, none dropped). K2 words measured with whole-px
   tracking + 2 px gap (hud.strip.word_measure). K3 compact strip: text 85 %, plate unchanged (hud.strip.compact now
   expects 0.85: a named expectation change). K4 top-banner sub whole at 1280 (hud.kit.banner.top_sub). K5 status
   bars warn by frac (green / yellow < 30 % / red < 10 %), default for HEALTH/HP, opt "warn" (hud.kit.status_warn).
7. broadcast_state().status_rows = {id: {label, value, frac}} (case hud.kit.status_whole).
8. Status labels whole: up to 16 glyphs; the column grows 168 -> 320 px to fit the widest row; the bar shrinks before
   it would run under the value. Arsenal now says "SLOW PUCK" (its own cut removed). Case hud.kit.status_whole.
9. Compact key names: the four arrows of one row read "ARROWS" (Roboto, the strip's face, has no arrow glyphs: checked
   with PIL, blank glyphs; Archivo has them); Escape reads "Esc"; "W A S D" stays; the pause card gets the same names.
   Case hud.strip.compact_names (every cap glyph exists in the cap face).

Gates (see final message for the last lines)
- Blocks as the gate runs them, TL_QUIET: 970 21/21, 971 15/15 (incl. selftest.manifest), 972 10/10, 973 11/11.
- Fast tier, packs+world: final message.

Changed files
- engine/kernel/api/tl_hud.gd (set_controls strip_rows; controls() via the fit file), tl_hud_broadcast.gd,
  tl_hud_broadcast_draw.gd; new engine/kernel/feel/hud_broadcast_fit.gd (+.uid): rows parse/resolve, strip fit, status width
- engine/kernel/API.md (section 39 rows), engine/kernel/feel/hudkit_case.gd, blocks 971-973, selftest.manifest.tsv
- engine/packs/arsenal_hockey/scripts/hud/broadcast.gd (whole trick names); AFTER-arsenal stills retaken (SLOW PUCK)

Behaviour changes: every kit game (kart, half-court, shield wall, robot soccer, arsenal, biplane, paddle) may now
show a two-line strip where rows used to drop, a wider status column for long labels, shrunk banner titles, ARROWS
caps. No hash moves (nothing headless draws).

Gates before the main merge: blocks 970 21, 971 16, 972 12, 973 13 (direct runs after the last edits); packs 268/268
hashes as recorded + world 16/16 (pw4, 11:51, before items 10-12 and 1.42: presentation and API surface only).

Next three: a third strip line only if a game needs it; score pop; strip dim while the human is down.

After the main merge (cc87a4c6), all through slot.sh in the foreground:
- Blocks under TL_QUIET (manifest rewritten, 58 cases of 4 blocks): 970 21/21, 971 16/16, 972 12/12, 973 13/13 PASS.
- menu. 9/9, ui.census 5/5, dungeon. 14/15 (FAIL dungeon.controls: half_court controls 4, want 5: the known red owned by
  lane fake); counts equal the manifest.
- Fast tier PASS 6/6. tl pack check shield_wall PASS 52/52, hashes 52/52 as recorded.
- Stills: POLISH-shield_wall_f300_{1024x768,1280x720}.jpg (two-line strip, E bash and TAB foe kept, labels whole, bar
  clear of 100), POLISH-bumper_kart_football_f1500_1280x720.jpg (faded strip at 85 % on the sand, readable; "flip" clear
  of the C cap).

Round 5 (kit fix, 1.42, no API change): set_broadcast_visible(false) hid nothing under a pause card (a paused tree never
redraws, so the last picture stayed). Now the call hides the kit's layer at once and shows it again on true, paused or
not. Case hud.kit.visible_paused (red before the fix by construction: the layer stayed visible). Huda's stopgap in the
rink games untouched. Gates: 970 21, 971 16, 972 12, 973 14 (TL_QUIET, manifest row added); fast 6/6; pack check
robot_soccer 14/14, hashes as recorded. Main not merged by me (no git writes): main touches none of my files since
efa68685, so the fast-forward is clean.
