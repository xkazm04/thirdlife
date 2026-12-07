# Lane `look` (day of 7 Dec): your ask 2 of 6 Dec, then the broadcast HUD on kart, biplane, half-court

Tree `C:/Users/kazda/kiro/third-life/.claude/worktrees/d1207-look` (branch `d1207-look`, cut from main `cda856f8`, which holds your WP-02-06).

The owner's words (7 Dec): "2. Remove overlay next...process both now during the day. Focus also this day on professional HUD as now visual style and polish is non-existing often, items not ordered and space efficient". The ask was: "The kart's deck. The new style surface draws boards inside the old plank overlay, so the deck is busier and the pitch lines fainter. Remove the plank overlay next night (recommended), or go back to the old flat deck?"

## Package 1: the kart's deck (LANDABLE by 11:00)
- Remove the plank overlay; the style's surface alone draws the deck. The cream pitch lines read clearly again (before/after stills from the same camera, JPG, in your lane folder; the Director looks).
- `tl pack check bumper_kart_football`, hashes accepted with reasons (static bodies unchanged: say so if no hash moves); look audit for the kart; fast tier.

## Package 2+: the broadcast HUD on bumper-kart football, biplane duel, then half-court
The owner chose **broadcast sports**: one compact score bar at the top centre (teams, score, clock, level) like a TV sports broadcast or Rocket League; a small key strip at the bottom; everything else hidden until it matters. Lane `hudkit` builds the shared kit (kernel API 1.41: score bar, key strip, event banner, type scale, safe area). Until it lands: write per game a HUD inventory (every element drawn today: what, where, size, when shown) and a spec in priority order (what goes in the score bar, what becomes an event banner, what is cut), with BEFORE stills (windowed, `--position 0,1440`, through the governor) at 1280x720 and 1920x1080. Then build on the kit: each game's own labels go; no text over the play field except event banners; nothing overlaps at 1280x720. AFTER stills from the same moments. One LANDABLE per game. Half-court only after lane `fake` lands (the Director tells you).
Do not edit the kit's files (`engine/kernel/api/tl_hud*`, `engine/style/hud/**`): ask the hudkit lane's needs through the Director (`BLOCKED:` or your LANDABLE message).

Scope: `engine/packs/bumper_kart_football/**`, `engine/packs/biplane_duel/**`, `engine/packs/half_court/**` (after fake), selftest blocks 980-984. Read `docs/shifts/2026-12-07-day/tools/day-rules.md` in full. Your lane folder is `docs/shifts/2026-12-07-day/lanes/look/` in YOUR tree.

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
