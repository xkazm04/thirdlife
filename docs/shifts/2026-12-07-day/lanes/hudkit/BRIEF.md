# Lane `hudkit` (day of 7 Dec): the house broadcast HUD kit

Tree `C:/Users/kazda/kiro/third-life/.claude/worktrees/d1207-hudkit` (branch `d1207-hudkit`, main `cda856f8`). Model: Opus. Kernel API **1.41** is yours.

## The owner's words
7 Dec: "Focus also this day on professional HUD as now visual style and polish is non-existing often, items not ordered and space efficient". Handshake answer: **broadcast sports**: "One compact score bar at the top centre (teams, score, clock, level) like a TV sports broadcast or Rocket League; a small key strip at the bottom; everything else hidden until it matters." First games: robot soccer, half-court, bumper-kart football, shield wall, Arsenal hockey, biplane duel (two other lanes restyle them on your kit).

## What exists (read first)
`engine/kernel/api/tl_hud.gd` (anchors, plates, `configure_widgets`, `set_controls` since 1.33), `tl_hud_layer.gd` (drawn boxes, text, rings), `engine/style/hud/` (stock, layout, sheet: the Split Ticket house instruments), the hockey family's HUD (the one HUD element the owner has played and not faulted: the hockey panel), `engine/kernel/feel/hud_case.gd`, block `830-hokej-hud.sh`. WP-10-11 in `docs/plans/week-2026-12-01/10-designer-ux.md:806` (the key strip: its decided recipe, opts `strip`/`rows_max`, acceptance `hud.strip.*`) is part of your kit; its pause half landed 6 Dec (9f9a7451). Owner rulings on HUDs: `docs/design/RULINGS.md` (R-0013: the HUD is judged as type and art; rule 6).

## Packages
0. **API sketch (by ~10:15):** `docs/shifts/2026-12-07-day/lanes/hudkit/API-SKETCH.md`: the calls a pack makes (e.g. score bar with sides/colours/score/clock/level/period, event banner with priority and frames, key strip, an optional small "status" slot for one game-specific readout like boost or wall health), the layout rules (safe area, 8 px grid, type scale in px at 1280x720, max widths, what may never sit over the play field), plus a mock still (a drawn PNG/JPG of the bar, strip and a banner at 1280x720 over a real game capture). END YOUR TURN with `SKETCH:` and the summary; the Director reviews and relays it to the game lanes, then you build.
1. **The kit (LANDABLE by ~13:00):** score bar (top centre, compact, team colours from the pack or palette, tabular digits that do not jiggle, clock, level chip), key strip (WP-10-11, bottom left/centre per the sketch, fades after 1,200 frames), event banner (lower third / centre top, one at a time, priority queue, timed in frames), one status slot; everything sized from the type scale and scaled with the window; nothing built headless that moves a state hash; old calls keep working (packs written against 1.5-1.40 draw as before until they opt in). Selftest cases in blocks 970-974 (layout: no overlap and inside the safe area at 1280x720, 1920x1080 and 2560x1440; strip rows/rebind/compact per WP-10-11; banner queue), run as the gate runs them. API.md and version 1.41.
2. **Proof on one game:** hokej or a seed shows the kit in a window: stills at 1280x720 and 1920x1080 (the Director looks). Do not restyle the six games (lanes huda and look do); if a game lane needs something more, the Director routes it to you.

Gates before LANDABLE: fast tier; the kernel blocks that read the HUD (`hud`, `hokej.hud`, `dungeon.`, `menu.`, `ui.census`, `style.`), `ui.selftest`, and `tl check --tier full --only packs,world` (no hash moved, or each named).

Scope: `engine/kernel/api/tl_hud*.gd`, new kernel HUD files, `engine/style/hud/**`, `engine/kernel/API.md`, the kernel version file, your blocks 970-974 and their manifest rows; the four packs WP-10-11 names only for dropping their own key lines if the game lanes have not (ask first). Read `docs/shifts/2026-12-07-day/tools/day-rules.md` in full. Lane folder `docs/shifts/2026-12-07-day/lanes/hudkit/` in YOUR tree.

# Lane rules (pasted verbatim into every lane brief)

## Standups: you report, the Director reads
- Keep `docs/shifts/<shift>/lanes/<lane>/STANDUP.md` in YOUR worktree (the Director reads it there and copies it to main
  when the lane lands).
- Append one line at each milestone and at least every 60 minutes of work:
  `HH:MM | state: working|blocked|done|cut | did: <one line> | next: <one line> | gates: <last PASS/FAIL line or ->`
- `blocked` names the question in the same line. Then keep working on whatever the block does not touch.
- When you finish, write `REPORT.txt` beside it (the harness refuses agent writes to files named REPORT.md), return the
  full report as your final message too, and set the last standup line to `done`.

## Honesty
- Evidence or it is not done: a gate line, a test count, a still, a video, a repro before and after.
- A stopped run is never a pass. NOT RUN is not PASS. Fewer tests completed than on main is a stopped run.
- Unmeasured is not zero. Never fake a frame, a figure or a hash.
- A behaviour change that moves a test expectation is named, with why. Never loosen a test to make it pass.
- What the player sees or feels is judged as a person meets it (a window, the exported game), not only headless.

## Laws (CLAUDE.md)
- Work only in your worktree. No git that writes (read-only `git diff`/`git status` are fine). The Director lands.
- Never kill a process you did not start. Prefer `--headless`. Build the class cache once: `"$G" --headless --path engine --import`.
- Time is physics frames; determinism (same pack + seed + frames = same state_hash); unknown keys are errors; packs use only
  the TL* API and never declare class_name; kit, rigs, style reference nothing outside themselves.
- Contracts (`contracts/*`) are Director-only: put the question in your report.
- New selftest cases go in your own `engine/tools/selftest.d/NNN-<name>.sh` files, numbered inside the block range your brief
  assigns (two lanes once collided on 360).
- Raw captures (frame folders, long or uncompressed clips, mkv/avi) stay under `.tl/` in your worktree. The lane folder
  gets only sheets, notes, JPG stills and mp4 clips of 30 s or less.
- A kernel API addition updates `engine/kernel/API.md`; the Director regenerates docs on main (`tl arch --index`).
- Gates before `done`: `node devx/bin/tl.mjs check --tier fast`; when kernel, kits, rigs, style or seeds changed, also
  `node devx/bin/tl.mjs check --tier full` (perf alone if it says NOT RUN).

## REPORT.md
- Outcome against each acceptance criterion: met / not met, with its evidence.
- Gates with PASS/FAIL lines and counts.
- Changed files; behaviour changes; anything the owner should look at, and how.
- Questions for the Director; the next three things this lane would do.
