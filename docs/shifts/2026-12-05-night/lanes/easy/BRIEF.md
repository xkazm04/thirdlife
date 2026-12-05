# Lane `easy` (night of 5 Dec): a person can start every game at an easy level

Worktree: `C:/Users/kazda/kiro/third-life/.claude/worktrees/n1205-easy` (branch `n1205-easy`). Lane name for slot.sh: `easy`.
Plans: `docs/plans/week-2026-12-01/10-designer-ux.md` (the game track) and `01-game-design.md` (first-match packages).

**Why (owner, 29 Nov, STATE.md):** he plays each game "at the easy level" and that decides whether the project goes on.
Four planners found that a newcomer starts four games at PRO and bumper-kart football has no level selector. Handshake
of 5 Dec: "Easy start in every game".

## Packages tonight, in order
1. **WP-10-04** the frame's pause card gets the keys, the level and Restart (kernel API, next minor). WP-10-03 landed on
   2 Dec (the hockey family's cards); build on it.
2. **WP-10-05** seven dungeons declare their controls and levels.
3. **WP-01-10** half-court, the first match; then **WP-01-11** bumper-kart football, the first match (each opens a
   newcomer at rookie). Robot soccer's rules are not yours tonight.
Land each alone.

## Acceptance
Each package's acceptance lines in its plan, with output; `dungeon.controls` 7 of 7 after WP-10-05; two JPG stills of
the pause card (one rink game, one other game) and one of each first-match start screen in your lane folder; no state
hash of any bot moves unless the plan says so (name each).

## Collisions tonight
Lane `sound` edits `show.gd` / sound call sites in shield_wall and half_court; lane `look` edits venue and sky in
robot_soccer and bumper_kart_football; lane `rivals` (from about 00:30) edits half_court's rival AI. Keep to the files
your packages name; `engine/boot/boot.gd` is at 597 of 600 lines.

## Selftest blocks
The numbers your plan names if free on main; new block files otherwise only in 893-899.

# Tonight's additions (night of 5 Dec)

- **Your plan is the spec.** Read `docs/plans/week-2026-12-01/README.md` (index, collisions, the owner's rulings of
  1 Dec) and your area's plan in full before you build. Each package's approach, "what not to do", red-first proof and
  acceptance lines are decided: follow them. Where the plan and the code disagree (main moved since the plan was
  written at `e58344b0`: about 200 commits, including the night of 2 Dec, whose verdict is
  `docs/shifts/2026-12-02-night/VERDICT.md`), the code wins; say so in STANDUP. A package the night of 2 Dec already
  landed is not rebuilt: check `git log` for its WP number first.
- **Machine.** The owner's rule: CPU and RAM under 75 %. Another project (gtai) is running Godot on this machine
  tonight; never kill a process you did not start. Every Godot run (selftest blocks, bots, ladders, the gate's Godot
  steps, imports, windowed captures) goes through the governor:
  `bash C:/Users/kazda/kiro/third-life/docs/shifts/2026-12-05-night/tools/slot.sh <k> <lane> -- <command...>`
  where k = the Godot or lab WORKERS the command really starts at once (1-3; a Godot verb shows as 3 processes but is
  1 worker; set `TL_SELFTEST_PAR` / `--jobs` / `--par` to k). Heavy Node test runs (`npm test` in `foreman/`,
  `node --test` over many files) and ffmpeg (`-threads 2`) also go through it with k=1. Never more than 2 slots at
  once for your lane (4 slots serve the whole machine). A claim that waits long is normal: do reading or editing
  meanwhile, never bypass the governor.
- **Paths.** Absolute paths only. Never `cd` in a backgrounded line. Scripts, logs and helpers live under your tree's
  `.tl/`, never in a shared scratchpad. Never block a tool call on a monitor, a `tail -f` or a long job: run detached
  and poll with short commands.
- **Git.** Read-only git only. Do not commit, stash, branch, rebase or push. The Director lands.
- **Rounds.** Work package by package. When a package (or a coherent pair) passes its acceptance lines and the fast
  tier, append a `done` STANDUP line naming it, write `REPORT.txt`, and END YOUR TURN with a final message that starts
  `LANDABLE: <packages>` followed by the report (under 400 words: acceptance lines with their PASS output, gates,
  changed files, behaviour changes, every state hash that moved and why, questions). After a landable message make no
  more edits until the Director answers; the Director will message you with the next package (your tree will be
  fast-forwarded to `main`).
- **Before LANDABLE.** The fast tier (`node devx/bin/tl.mjs check --tier fast`). For any pack you change:
  `node devx/bin/tl.mjs pack check <name>` in place (slot.sh k=1). If you changed `engine/style`, the draw layer, rigs
  or kits: the kernel suite's blocks that read them (`style.`, `celsurf.`, `rig.`, `kit` step) before LANDABLE. If you
  changed a devx command's output: the selftest blocks that read it (`git grep` in `engine/tools/selftest.d`). A new
  selftest block adds its rows: `bash engine/tools/selftest.sh --blocks=<file>.sh --write-manifest` (slot.sh k=1), and
  the round includes `engine/tools/selftest.manifest.tsv` and `selftest.weights.tsv`. Files near the 600-line rule: the
  fast tier catches them; free lines first.
- **Kernel API.** An addition takes the next `KERNEL_API` minor over your tree and updates `engine/kernel/API.md`; say
  the number in your LANDABLE message. Three lanes add API tonight: the Director renumbers at landing when two collide.
- **What a person sees or hears** lands with evidence a person can judge: JPG stills or a sheet in your lane folder
  (windowed captures: `--position 0,1440`, through slot.sh), a clip of 30 s or less, or the sound board. The Director
  looks at every still before landing; "PASS" is not a look.
- **Blocked** on something only the Director or owner can answer: end your turn with `BLOCKED: <question>`.
- **Contracts and other areas' files** are out of scope. If a package needs them, say so in the report.
- **Time box.** Land-by is 08:00; the Director's verdict list starts at 06:45. Do not start a package after 05:45 that
  cannot be landable by 06:30; say what you would do next instead.

# Lane rules (pasted verbatim into every lane brief)

## Standups: you report, the Director reads
- Keep `docs/shifts/2026-12-05-night/lanes/easy/STANDUP.md` in YOUR worktree (the Director reads it there and copies it to main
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
