# Lane `home` (night of 2 Dec): a Home you can come back to

Worktree: `C:/Users/kazda/kiro/third-life/.claude/worktrees/n1202-home` (branch `n1202-home`). Lane name for slot.sh: `home`.
Plan: `docs/plans/week-2026-12-01/08-world-sandbox.md`.

## Packages tonight, in order
1. **WP-08-01** One settings file for the Home (the command bar refuses to open from the second visit).
2. **WP-08-02** The results card tells the truth (no "won 0" for games that cannot record a win).
3. **WP-08-08** The roadmap and the docs tell the truth.
4. **WP-08-04** Arrive where you left, on your feet.

Land after 1+2, then 8, then 4. WP-08-03 (durable saves, L) is not tonight's: it owns `edit_log.gd`, `build_file.gd`
and `home_build.gd` for the week and needs a full day; do not edit those files except where WP-08-04 says.

## Decisions
Decision 1 (a door to the house games) and decision 2 (how a game without `TLRules` reports a win) are not answered:
build nothing that needs them. WP-08-02 keeps the card honest without decision 2, as the plan says.

## Acceptance
Each package's acceptance lines in the plan, with output. `node devx/bin/tl.mjs check --tier fast` PASS;
`bash engine/tools/selftest.sh home.` (through slot.sh) green before "landable"; any kernel/world change also runs the
`world` gate step through slot.sh (`node devx/bin/tl.mjs check --tier full --only world`).

## Selftest blocks
Your plan's numbers: 769, 771, 772, 777, 778, 779, 783.

# Lane rules (pasted verbatim into every lane brief)

## Standups: you report, the Director reads
- Keep `docs/shifts/2026-12-02-night/lanes/home/STANDUP.md` in YOUR worktree (the Director reads it there and copies it to main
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

# Tonight's additions (night of 2 Dec)

- **Your plan is the spec.** Read `docs/plans/week-2026-12-01/README.md` (index, collisions, the owner's rulings of
  1 Dec) and your area's plan in full before you build. Each package's approach, "what not to do", red-first proof and
  acceptance lines are decided: follow them. Where the plan and the code disagree (main moved since the plan was
  written at `e58344b0`: 52 commits, including the scan-sweep challenge of 1 Dec), the code wins; say so in STANDUP.
- **Machine.** The owner's rule: CPU and RAM under 75 %. Every Godot run (selftest blocks, bots, ladders, the gate's
  Godot steps, imports) goes through the governor:
  `bash C:/Users/kazda/kiro/third-life/docs/shifts/2026-12-02-night/tools/slot.sh <k> <lane> -- <command...>`
  (k = Godots it starts at once, 1-3). Heavy Node test runs (`npm test` in `foreman/`, `node --test` over many files)
  also go through it with k=1. Never more than 3 slots at once for your lane.
- **Paths.** Absolute paths only. Never `cd` in a backgrounded line. Scripts, logs and helpers live under your tree's
  `.tl/`, never in a shared scratchpad. Never block a tool call on a monitor, a `tail -f` or a long job: run detached
  and poll with short commands.
- **Git.** Read-only git only. Do not commit, stash, branch, rebase or push. The Director lands.
- **Rounds.** Work package by package. When a package (or a coherent pair) passes its acceptance lines and the fast
  tier, append a `done` STANDUP line naming it, write `REPORT.txt`, and END YOUR TURN with a final message that starts
  `LANDABLE: <packages>` followed by the report (under 400 words: acceptance lines with their PASS output, gates,
  changed files, behaviour changes, questions). After a landable message make no more edits until the Director answers;
  the Director will message you with the next package (your tree will be re-cut or fast-forwarded to `main`).
- **Blocked** on something only the Director or owner can answer: end your turn with `BLOCKED: <question>`.
- **Contracts and other areas' files** are out of scope. If a package needs them, say so in the report.
- **Time box.** The night ends at 09:00; the Director's verdict list starts at 07:15. Do not start a package after
  06:30 that cannot be landable by 07:15; say what you would do next instead.
