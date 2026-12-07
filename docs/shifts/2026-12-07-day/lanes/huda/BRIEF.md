# Lane `huda` (day of 7 Dec): the broadcast HUD on robot soccer, shield wall, Arsenal hockey

Tree `C:/Users/kazda/kiro/third-life/.claude/worktrees/d1207-huda` (branch `d1207-huda`, main `cda856f8`). Model: Opus.

## The owner's words
7 Dec: "Focus also this day on professional HUD as now visual style and polish is non-existing often, items not ordered and space efficient". Handshake answer: **broadcast sports**: "One compact score bar at the top centre (teams, score, clock, level) like a TV sports broadcast or Rocket League; a small key strip at the bottom; everything else hidden until it matters."

## Packages
1. **Now, before the kit (by ~11:00):** per game (robot soccer, shield wall, Arsenal hockey) `lanes/huda/<game>-INVENTORY.md`: every HUD element drawn today (what, where, size in px at 1280x720, when shown, which file:line draws it) and the spec in priority order: what goes in the score bar, what becomes an event banner (goal, knockdown, wall broken...), what moves to the status slot, what is cut. BEFORE stills (windowed, `--position 0,1440`, through the governor) at 1280x720 and 1920x1080, at the start, mid-play and after a goal/event: JPG in your lane folder. Add a short note of what a broadcast reference (TV football, Rocket League, NHL games) would show for that game.
2. **On the kit:** lane `hudkit` builds the shared kit (kernel API 1.41: score bar, key strip, event banner, status slot, type scale, safe area). The Director sends you its reviewed API sketch (~10:30) and tells you when it lands (~13:00); then the Director fast-forwards your tree. Restyle each game: its own labels and plates go, the kit draws them; no text over the play field except event banners; nothing overlaps at 1280x720; Arsenal hockey keeps its in-world tags only if they help (say). AFTER stills from the same moments. One LANDABLE per game: `tl pack check <game>` with every moved hash accepted and named (HUD-only changes should not move state: if one moves, find why), fast tier.
Do not edit the kit's files (`engine/kernel/api/tl_hud*`, `engine/style/hud/**`): ask for kit changes through the Director (`BLOCKED:` or in your LANDABLE message).

Scope: `engine/packs/robot_soccer/**`, `engine/packs/shield_wall/**`, `engine/packs/arsenal_hockey/**` (a lineage fork of hokej: keep `lineage` green, declare forks), selftest blocks 975-979. Read `docs/shifts/2026-12-07-day/tools/day-rules.md` in full. Lane folder `docs/shifts/2026-12-07-day/lanes/huda/` in YOUR tree.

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
