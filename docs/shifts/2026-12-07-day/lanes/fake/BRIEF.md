# Lane `fake` (day of 7 Dec): your ask 1 of 6 Dec, by the rivals agent

Tree `C:/Users/kazda/kiro/third-life/.claude/worktrees/d1207-fake` (branch `d1207-fake`, cut from main `cda856f8`, which holds your WP-05-07 and WP-05-08).

The owner's words (7 Dec): "1. Yes to both". The ask was: "Half-court's pump fake. Today only a bot can fake: the fake window is 3 frames, and a person's tap is 4-9 frames. Widen it to 9 frames, so a short tap of Space fakes and a hold shoots? And set ALL-STAR's hidden shooting bonus (1.05) to 1.0, now that all-stars are hard through help instead?"

## Acceptance
1. A press of Space released within 9 frames is a pump fake; a longer hold shoots. Proved with a scripted person's tap at 4, 6, 9 frames (fake) and 10+ (shot), through the real input path; a selftest case in your block (985-989), run as the gate runs it (`TL_QUIET=1`).
2. ALL-STAR's shooting multiplier is 1.0 (no hidden bonus); named in the journal.
3. Rookie guards still bite a person-length fake (quote the count over 10 seeds); all-stars still do not.
4. Band cells against `docs/ladders/half_court.json` with `tl ladder --compare` (rookie newcomer, pro regular, allstar sharp, idle); every cell in band, or say which and why.
5. `tl pack check half_court` with hashes accepted with reasons; the fast tier.
6. Update the controls line / legend if it names the fake (short Space = fake, hold = shoot).

Scope: `engine/packs/half_court/**`, your selftest block, `docs/ladders/half_court.json` only if the plan says a new baseline. Time box: LANDABLE by 11:30.

Read `docs/shifts/2026-12-07-day/tools/day-rules.md` in full (governor path, LANDABLE, hash ledger, times). Your lane folder is `docs/shifts/2026-12-07-day/lanes/fake/` in YOUR tree.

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
