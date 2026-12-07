Lane hudkit, day of 7 Dec: packages 1 (the broadcast HUD kit, kernel API 1.41) and 2 (proof on seed_paddle)

Acceptance
- Score bar (top centre, side colours from Color or palette key, tabular digit cells, clock / free clock text, period +
  level chip, optional side meters): met. 970 hud.kit.layout.* (15 window/placement cases), hud.kit.digits (0:00-9:59
  widths equal to 0.01 px), hud.kit.layout.bar_width (<= 416 px with 1, 2, 4 sides, 3-digit scores, text clock).
- Text floor (Director fix 1): no text under 11 px cap height at 720; hud.kit.layout.floor measures the H glyph of every
  type role and every text the kit queues on a layer. Bar 36 px (fix 2).
- Key strip (WP-10-11): met; strip defaults to false (Q1 b). 971 hud.strip.rows, .rebind_text, .compact (1199 -> 1.0,
  1200 -> 0.55), .rows_max, .default_off, .fits, .swap_in_place, .timer_first_call (huda need 4).
- Event banners: met. 972 preempt, queue_order, expiry, repeat, cap 4, side_accent (fix 3), hold (frames 0 +
  clear_banner, look need b), one on screen (fix 4).
- Lower banner never over strip or status (fix 4): hud.kit.layout.lower_clear at 1280x720, 1920x1080, 2560x1440,
  1024x768, 2560x1080 (fix 5); narrower in a narrow window so it clears the status column.
- Status slot (up to 2 rows), tag bars (huda need 3), broadcast_rects as reserved rects (huda need 2), set_clock_text
  (huda need 1, look need c), palette-key colours (look need a): 973 hud.kit.compat / rules / pushed / clock_text /
  headless / tag_bars / strict.
- Old calls keep working: hud.kit.compat (a 1.40-style HUD builds no kit, same Controls, same texts); the kernel blocks
  that read the HUD all pass (below).
- Nothing built headless that moves a hash: hud.kit.headless; seed_paddle bot_win seed 1 hash fec6d9c5... equal on
  main and on this tree (4486 frames).
- Proof: stills in this folder, proof-paddle-*.jpg (strip full at f300 1280; a point banner at f2970 1280 and 1920; the
  win banner at f4560 1280 and 1920), windowed captures through slot.sh.

Gates (all through slot.sh)
- Blocks as the gate runs them (TL_QUIET=1 selftest.sh --block=N): 970 21/21, 971 9/9, 972 9/9, 973 8/8 PASS (incl.
  selftest.manifest); manifest rows written (43 cases, 4 weights).
- Kernel blocks that read the HUD (counts equal the manifest): hud 74/74, dungeon. 15/15, menu. 9/9, ui.census 5/5,
  style. 27/27; ui.sh selftest 234 PASS 0 FAIL.
- tl check --tier fast: PASS (arch 15/15, devx.test 355 pass 0 fail, assets, cards, foreman.typecheck, lineage), after
  `tl arch --index` in this tree (API-V1.json, API-INDEX.md, REPORTS.md regenerated for 1.41: additions only).
- tl check --tier full --only seeds: PASS 39/39.
- tl check --tier full --only packs,world: PASS. packs 266/266 verb runs, hashes 266 of 266 rows as recorded (10 ledgers,
  no hash moved, nothing accepted); world 16/16 games world = alone (seed.paddle fec6d9c5@4486).

Changed files
- new: engine/kernel/api/tl_hud_broadcast.gd (+.uid), tl_hud_broadcast_draw.gd (+.uid), engine/kernel/feel/hudkit_case.gd
  (+.uid), engine/tools/selftest.d/970-973-hudkit-*.sh
- engine/kernel/api/tl_hud.gd (forwarders, set_controls opts, add_tag opts, tag bars; 588 lines), engine/kernel/API.md
  (header 1.41, section 31 row, new section 39), engine/kernel/runner/manifest.gd (KERNEL_API 1.41),
  engine/tools/selftest.manifest.tsv + selftest.weights.tsv, docs/generated/* (tl arch --index)
- engine/seeds/seed_paddle: pack.json (kernelApi 1.41), scripts/main.gd (bar, strip, point and win banners)

Behaviour changes
- seed_paddle draws the broadcast bar ("FIRST TO 5" in the clock cell), the strip ("A D move", one row where the pause
  card showed two: "paddle left", "paddle right"), a lower banner on each point, a centre banner on the win. Its
  _pack_state "hud" entry keeps the 1.33 words ("YOU n", the old hint line, "PLAYER wins"), now built from the kit's
  state and a kept line, so its bots and its hash are unchanged.
- Departures from WP-10-11 (approved with the sketch): Roboto at hockey's real size, one-line strip.

Questions for the Director
- None blocking. docs/generated was regenerated in this tree for the fast tier; regenerate again on main if you prefer.

Next three
1. A kit look pass on one restyled game with the owner's eye (lanes huda/look) and tune type/alpha from it.
2. Strip and bar in the exe's dungeon frame with the pause card (ESC row seen live).
3. A score "pop" (the changed score cell flashes 12 frames) and a goal stinger timed with the centre banner.
