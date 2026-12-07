Lane hudkit, day of 7 Dec, round 3: Arsenal hockey's HUD on the broadcast kit (moved from lane huda)

(Rounds 1-2, the kit 1.41 and the seed_paddle proof, landed as cbda5e2f.)

What changed on screen (lane huda's spec, arsenal_hockey-INVENTORY.md)
- Score bar: BLUE | score | FIRST TO 3 | score | ORANGE, team colours, PRO chip (replaces thirdjam's scoreboard; the
  "PERIOD n" goal count is gone, the score says it).
- Banners: GOAL centre in the scorer's colour with "BLUE SCORES · 1 : 0" (flow.gd keeps the goal timing and the end
  card; its GOAL texture is not drawn); FACEOFF top with "SHOOT AT THE DROP" (first 3) and "MATCH POINT" when a side
  is one goal away, then DROP; "<TRICK> ON F · 3 USES" lower when a trick is picked up; a refused shot ("NO SHOT" +
  its reason) lower instead of the hint line over the ice.
- Status: the trick on F (SLOW PCK, x3, ready bar; yellow while live), hidden when none and at the end.
- Strip: the verbs of now from the live bindings, swapped in place with/without the puck; F trick before skate/sprint
  so the width cut drops sprint, not the trick.
- Radar kept (5 v 5, low camera), at three quarters, above the status row on the kit's safe line.
- Cut: MATCH card, faceoff dial and hint, YOU tag (chevron stays), distance plates (diamond and arrows stay), caption
  plate, barks, controls panel, ability plate, hint slot.
- Stills: AFTER-arsenal_hockey_{start_f60,mid_f1500,goal_f3010,end_f9560}_{720p,1080p}.jpg beside lane huda's BEFORE set
  (same test, cam, frames, sizes; windowed through slot.sh).

Kit fixes (kernel, no API change, covered by blocks)
1. A top banner's `sub` is drawn dim beside its title on the one line (it was silently not drawn).
2. A status row's bar never runs under its value (it overlapped "x3"); new case hud.kit.status_clear.

Gates
- tl pack check arsenal_hockey: PASS 20/20 (lint, smoke, 17 bots, invariants), hashes 20/20 as recorded. The first run
  failed lint only (get_parent in broadcast.gd is outside the fence); fixed by the screen.gd one-line fork, stills retaken.
- lineage PASS: 23 declared forks (new: arsenal scripts/hud/hud.gd +24/-34, scripts/hud/screen.gd +1).
- Blocks as the gate runs them: 970 21/21, 971 9/9, 972 9/9, 973 9/9 (manifest row added for status_clear).
- Fast tier: PASS 6/6 (arch 15/15, devx.test 355/0, assets, cards, foreman.typecheck, lineage).

Changed files
- engine/packs/arsenal_hockey/scripts/hud/broadcast.gd (new, Arsenal's own), hud.gd (fork), screen.gd (fork, 1 line)
- engine/packs/lineage.json (two fork rows with source sha256)
- engine/kernel/api/tl_hud_broadcast.gd, tl_hud_broadcast_draw.gd, engine/kernel/API.md (top banner sub)
- engine/kernel/feel/hudkit_case.gd, engine/tools/selftest.d/973-hudkit-compat.sh, selftest.manifest.tsv

Hashes: none moved (the HUD draws nothing headless; pack check hashes as recorded).

Questions
- Robot soccer shares the template HUD; this round touched no template file. broadcast.gd is pack-local and could be
  lifted into the template if lane huda's robot soccer wants the same glue (Director's call).

Next three
1. A score pop on the changed score cell and a short goal stinger with the centre banner.
2. Dim the strip while the human is down (the old panel did).
3. Lift broadcast.gd into the rink template behind a skin switch so hokej/robot soccer opt in by data.
