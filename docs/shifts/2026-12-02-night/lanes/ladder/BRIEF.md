# Lane `ladder` (night of 2 Dec): one honest ladder on every pack

Worktree: `C:/Users/kazda/kiro/third-life/.claude/worktrees/n1202-ladder` (branch `n1202-ladder`). Lane name for slot.sh: `ladder`.
Plan: `docs/plans/week-2026-12-01/05-bot-ai.md`. Owner ruling of 1 Dec: ladder machine time is approved; tonight the
owner has paused other work so the machine is ours, under the rule CPU and RAM under 75 % (every Godot through slot.sh).

## Packages tonight, in order
1. **WP-05-01** `tl ladder` runs every pack and counts honestly.
2. **WP-05-02** A ladder file: save, merge, compare, print.
3. **WP-05-03** `TLHand`: a press and a release timed to a moment (kernel API: bump `KERNEL_API` one minor and update
   `engine/kernel/API.md`; the Director regenerates `docs/generated/**` on main).
Then, if time remains: the tests-reachable half of **WP-06-03** (`devx/lib/arch/tests.mjs`, checker `testsReachable`),
read from `docs/plans/week-2026-12-01/06-code-quality.md`.

Land after 1+2 (one round: other lanes wait for this command), then 3.

## Ownership tonight
You own `devx/lib/commands/ladder.mjs` and its tests. This supersedes the ladder half of WP-06-03 and WP-01-01's
`ladder_main.sh`: build the one command both plans asked for, and make it cover what WP-06-03 says (cells found on disk
by file name, not only from the manifest).

## Acceptance
Each package's acceptance lines in the plan, pasted with their output. Plus `node devx/bin/tl.mjs check --tier fast`
PASS. A ladder figure you quote names its hand and its seed count. Small seed counts are fine for proving the tool;
the baselines (WP-05-05) are not tonight's work.

## Selftest blocks
950-959 (your plan's range).

# Lane rules (pasted verbatim into every lane brief)

## Standups: you report, the Director reads
- Keep `docs/shifts/2026-12-02-night/lanes/ladder/STANDUP.md` in YOUR worktree (the Director reads it there and copies it to main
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
