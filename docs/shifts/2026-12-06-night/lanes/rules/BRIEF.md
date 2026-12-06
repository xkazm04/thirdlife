# Lane `rules` (night of 6 Dec): the owner's two rulings of 6 Dec, built

Worktree: `C:/Users/kazda/kiro/third-life/.claude/worktrees/n1206-rules` (branch `n1206-rules`, cut from `9960f141`).
Lane name for slot.sh: `rules`. Your lane folder: `docs/shifts/2026-12-06-night/lanes/rules/` in YOUR tree.

**The owner's words (6 Dec, chat), on the questions asked:**
- Sound files: "Allow and register": amend the asset contract to allow audio under `engine/**/audio/` and register
  every file with source and licence (thirdjam = his own work); the assets gate then checks them.
- Keys and levels: "Required for new games": a game must list its keys and its levels (or say it has one); the lint
  fails a new game that does not; Foreman builders get the rule.

The Director has written both into the contracts (`9960f141`): read `contracts/ASSETS.md` "Amendment of 2026-12-07"
and `contracts/PACK.md` "Amendment of 2026-12-07" FIRST. They are the spec. Contracts are the Director's: if the
contract text is wrong or cannot be built as written, end your turn with `BLOCKED:` and the exact change you need.

## R1: every engine sound file registered (do first)
- About 785 sound files: 49 in `engine/kernel/audio/` (the bank; its table is in `engine/kernel/feel/sound_bank.gd` and
  the plan `docs/plans/week-2026-12-01/04-feel-audio.md`, decision 2), 415 + 316 + 5 under `engine/cores/rink/audio/**`.
  Count them yourself; `.import` sidecars are not assets.
- `devx/lib/assets/` (hygiene.mjs, check.mjs, add.mjs, model.mjs, scan.mjs): allow `origin` under `engine/**/audio/` for
  owner `engine`, kind `audio`; hygiene walks those folders too and fails an unlisted sound file there.
- Register with a script under your tree's `.tl/` that calls the library (not 785 hand calls); ids, license, provenance
  as the amendment says (thirdjam renders/voice: `license` `owner`, `provenance.author` `thirdjam`; kernel synthesis:
  `provenance.tool` = the rendering script; find out which bank files are which from the bank table and git log).
- `assets/budgets.json`: audio limits from the measured files, with a `derivation` line. The manifest stays canonical
  (sorted, written only through the library).
- Acceptance: `node devx/bin/tl.mjs assets check --static` PASS with the audio rows counted; red first: a stray
  `engine/kernel/audio/x.ogg` not in the manifest FAILS hygiene, a changed byte FAILS files; both shown, then removed.
  `devx.test` green with new unit tests for the path rule. The `assets` gate step PASS. No sound file moves or changes.
- Do not touch the bank's behaviour, `sounds.json`/the bank table, or any pack.

## R2: a new game declares its keys and its levels
- Lint (`engine/kernel/runner/lint.gd`, `lint_base.gd`, `lint_tables.gd`): a pack whose id starts `game.` and is not in
  the grandfather list fails with a message naming the missing call (`TLHud.set_controls`, `ctx.offer_levels`).
  Decide static (script scan) vs a runtime record by frame 1 by what is honest and cheap; say why in the report.
- Grandfather list: every `game.*` pack that exists today (house packs, promoted games, seeds, the editor's templates
  and examples): reported, not failed. Six house packs already call both (`git grep -l set_controls engine/packs`).
- Foreman: the builder instructions name the rule, and the rink-game base (`engine/templates/rink_game`) makes both
  calls, so a new game from Create passes. Find where builder prompts and the base live (`foreman/src`,
  `engine/templates`, `engine/cards`); keep each base's own tests green (foreman `npm test` through slot.sh k=1).
- Red first: a fixture `game.*` pack without the calls FAILS lint; with them PASSES; a grandfathered id is reported.
- Acceptance: the fast tier; lint over every pack in the repo (none newly failing); the selftest block you add
  (960-969) run as the gate runs it; foreman.test green; the rink template's own checks green.
- Do not change any house game's behaviour or hashes. Owning other areas' files: say so in the report.

## Time box
R1 landable by about 03:30, R2 by about 05:30.

## Night rules


# Tonight's additions (night of 6 Dec)

- **Your plan is the spec.** Read `docs/plans/week-2026-12-01/README.md` (index, collisions, the owner's rulings of
  1 Dec) and your area's plan in full before you build. Each package's approach, "what not to do", red-first proof and
  acceptance lines are decided: follow them. Where the plan and the code disagree (main moved since the plan was
  written at `e58344b0`: about 200 commits, including the night of 2 Dec, whose verdict is
  `docs/shifts/2026-12-02-night/VERDICT.md`), the code wins; say so in STANDUP. A package the night of 2 Dec already
  landed is not rebuilt: check `git log` for its WP number first.
- **Machine.** The owner's rule: CPU and RAM under 75 %. The machine was quiet at 00:51 (CPU 8 %, no other Godot); the owner may
  start a game or another project at any time: never kill a process you did not start. Every Godot run (selftest blocks, bots, ladders, the gate's Godot
  steps, imports, windowed captures) goes through the governor:
  `bash C:/Users/kazda/kiro/third-life/docs/shifts/2026-12-06-night/tools/slot.sh <k> <lane> -- <command...>`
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
  the number in your LANDABLE message. Main is at 1.37; lane look holds 1.38 (TLStyleMood). Any other addition tonight asks the Director for its number first.
- **What a person sees or hears** lands with evidence a person can judge: JPG stills or a sheet in your lane folder
  (windowed captures: `--position 0,1440`, through slot.sh), a clip of 30 s or less, or the sound board. The Director
  looks at every still before landing; "PASS" is not a look.
- **Blocked** on something only the Director or owner can answer: end your turn with `BLOCKED: <question>`.
- **Contracts and other areas' files** are out of scope. If a package needs them, say so in the report.
- **Time box.** Land-by is 08:00; the Director's last landing is 05:45 and the verdict list starts at 06:00 (the full
  tier takes about 90 minutes). Do not start a package after 04:30 that cannot be landable by 05:30; say what you would
  do next instead.
- **A new selftest block** is also run the way the gate runs it before LANDABLE:
  `TL_QUIET=1 bash engine/tools/selftest.sh --block=NNN` (last night block 880 passed alone and failed 12 cases in the gate).
- **The hash ledger is live** (`devx/hashes/<pack>.json`): `tl pack check` and the packs step fail on a moved hash. When a
  package moves hashes on purpose, run `node devx/bin/tl.mjs hashes accept --pack <name> --why "<reason>"` in your tree
  and name every moved row and why in the LANDABLE message.
- **Ladder baselines exist** (`docs/ladders/half_court.json`, `bumper_kart_football.json`, `shield_wall.json`, 6 Dec at
  63c87f95): a package that changes a rival or a level quotes its band cells against them with `tl ladder --compare`.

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
