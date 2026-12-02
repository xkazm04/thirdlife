# Lane `robot` (night of 2 Dec): robot soccer, the game of the week

Worktree: `C:/Users/kazda/kiro/third-life/.claude/worktrees/n1202-robot` (branch `n1202-robot`). Lane name for slot.sh: `robot`.
Plan: `docs/plans/week-2026-12-01/01-game-design.md`. Owner ruling of 1 Dec (changed decision 1): **robot soccer is the
one main game of the week**; hokej is not a focus (it had large work before and in the thirdjam hackathon). Hokej and
Arsenal packages are below the cut line: do not touch them.

## Packages tonight, in order
1. **WP-01-03** Robot soccer's design page (paper).
2. **WP-01-02** The lab reads a pack's cartridge: ladder and verb matrix at 100 seeds. Lab runs load the CPU: run them
   through slot.sh (k=1 per process) even when no Godot starts.
3. **WP-01-04** R1, the kick is the only way to score.
4. **WP-01-05** R2, the ball is taken with a key or not at all (serial after R1).

Land after 1+2, then 3, then 4. Each R-change is kept or rejected by its paired lab measurement, as the plan says;
a rejected change is a valid landing (the table and the verdict land, the rule change does not).

## Ladders
The ladder lane is rebuilding `tl ladder` tonight (it owns `devx/lib/commands/ladder.mjs`). Do not write
`ladder_main.sh` (WP-01-01's tool); use the lab, and `tl ladder` once the Director tells you it landed. WP-01-01's
20-seed Godot baselines are not tonight's work unless the Director asks.

## Acceptance
Each package's acceptance lines in the plan, with output. `node devx/bin/tl.mjs check --tier fast` PASS, and
`node devx/bin/tl.mjs check --tier full --only packs` for robot_soccer through slot.sh before "landable" on any pack
change. Every figure names its hand and seed count. No sentence says the game is fun: only the owner's hand can.

## Selftest blocks
820-829.

# Lane rules (pasted verbatim into every lane brief)

## Standups: you report, the Director reads
- Keep `docs/shifts/2026-12-02-night/lanes/robot/STANDUP.md` in YOUR worktree (the Director reads it there and copies it to main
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
