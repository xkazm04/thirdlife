# 06 code-quality: week plan (2026-12-01)

Area: kernel and pack code architecture, determinism, tests and gates (`engine/kernel`, `engine/cores`,
`engine/templates`, the code structure of `engine/packs`, `engine/tools/selftest*`, `devx/`). Written read-only on
1 Dec 2026 from `main` at `e58344b0`. Godot was not started; no gate tier was run; `tl arch` was run once (12 of 12
rules PASS, "kernel API 1.31: 51 classes, 794 members").

## 1. Verdict in ten lines

1. The code under the gate is in better shape than the gate that guards it. Measured today: 0 uses of the global
   random generator and 0 viewport-space physics queries in production kernel code, return types on all but 7 of
   2,922 production kernel functions, and no production script that loads a test case.
2. The debt with the highest future cost is in the proof machinery. `tl check --tier full` cannot finish:
   `kernel.selftest` has hit its 1,800 s cap in the gate since 20 Nov (324 cases the day before, 817 on 30 Nov) and
   no longer fits it on a quiet machine. Every landing since has been judged by an uncapped run read by eye, plus
   A/B reruns by hand.
3. Clock checks are the second hole. Hockey sits on its 1.0 ms budget (0.989 to 1.059 ms on a quiet machine), is red
   in every full run since 22 Nov, and the gate can neither classify nor retry it. The gate's clock classifier also
   treats a failure that mixes a clock check with a real one as a flake.
4. The packs gate prints 227 bot hashes per run and compares none of them. Only the first bot of each pack is ever
   run twice. "Hashes equal base" is checked by hand at each landing.
5. Copies are the third hole: 24.5 % of pack and template GDScript (15,104 of 61,646 lines) is byte-identical copies
   beyond the first. Fixes land in one copy: a pilot bug fixed in shield wall is still open in duel; a dead-key fix
   sits in Arsenal hockey's copy of a base file and nowhere else.
6. The bot tooling lost its inputs: `tl ladder` sees 37 of 183 ladder cells. Six games' ladders cannot be run by the
   documented command.
7. This week buys one outcome: `tl check --tier full` reaches a mechanical verdict on this machine, with every
   kernel case counted against a committed list, every manifest bot's hash compared against a committed ledger, and
   a clock check on a busy machine read as "could not run" instead of a red that people learn to ignore.
8. On top of that: copies declared and drift-checked (`tl base`), the rink family's words as data, and three open
   doors in the determinism fence shut.
9. Left out on purpose: no new kernel API, no contract edit, no refactor of `engine/kernel/world/build` (32,602
   lines, planner 08's product area), no removal of unused API (a major version), no fight-game base, no change to
   the 600-line rule, no frame-time work (planner 07), nothing in `foreman/` (09) or the designer panel code (10).
10. Everything up to the cut line (end of Day 3) proceeds without an owner answer. Three answers change the rest:
    parallel shards in the gate, the ladder sentence of `contracts/PACK.md:205`, hockey's budget.

## 2. Current state (evidence)

How the figures were made: line and file counts from `git ls-files` plus a line count per file; duplicates from the
SHA-1 of each `.gd` file with line ends normalized to LF; call sites with `git grep -n`; gate timings from the main
checkout's `.tl/gate-history.jsonl` (gitignored, 314 rows, 10 Nov to 1 Dec). Each finding says "read" (I opened the
lines), "measured" (a command counted it), "inferred" or "not verified".

### 2.1 What is good and must not be broken

- **G1. The gate engine is honest by construction.** A step reports found and completed; the engine fails it on
  found 0 or completed != found whatever the step claims (`devx/lib/gate/engine.mjs:46-60`,
  `devx/lib/gate/counts.mjs:54-61`), exits 2 for "could not run" (`engine.mjs:101-102`), and fails an undeclared
  count drop (`devx/lib/gate/drops.mjs:26-39`). 165 lines of tests hold it (`devx/test/gate-honesty.test.mjs`). Every
  package below extends this machinery; none replaces it. (read)
- **G2. Supervisor and worker.** Pack code runs in a worker process under a supervisor
  (`engine/kernel/host/host.gd:399-423`); tick limits count processor time and a starved run is rerun, never blamed
  on the pack (`engine/kernel/runner/worker.gd:344-371`, `contracts/RUNNER.md:122`). (read)
- **G3. Randomness discipline in the kernel.** `git grep` for `randf(`, `randi(`, `randomize(`, `.shuffle(`,
  `.pick_random(` finds 22 lines under `engine/kernel`, all in negative examples, in the fence table
  (`engine/kernel/runner/lint.gd:62-70`) or in one comment; 0 in `engine/packs`, `engine/cores`, `engine/kits`,
  `engine/rigs`, `engine/style`, `engine/ui`, `engine/boot`. The 14 `RandomNumberGenerator.new()` sites I opened
  in kernel and kits are seeded before use, most on the next line (for example
  `engine/kernel/world/landscape.gd:74-75`, `engine/kits/tl_kit_wall.gd:43-44`); the two exceptions are in F7.
  (measured, read)
- **G4. Physics space discipline.** The law "a kernel query asks the pack's own space" holds in production code:
  the only `get_world_3d().direct_space_state` outside a test case is the sanctioned fallback inside
  `TLContext.space_state_of` (`engine/kernel/api/tl_context.gd:136-140`). (measured)
- **G5. Typing.** Functions without a return type: 1 of 436 in `engine/kernel/api`, 1 of 192 in host and runner,
  5 of 2,084 in `engine/kernel/world` production files, 0 of 210 in dungeon, share, feel, standin and proc.
  Untyped `var x =`: 3, 0, 3 and 3. Weak typing is not where the debt is. The 2,197 string-dispatched
  `.call("name")` sites in `engine/` are deliberate (the supervisor works before the class cache exists,
  `engine/kernel/host/host.gd:12-13`) and I found no static rule that could check them without false alarms.
  No package targets typing. (measured)
- **G6. No production script loads a test case.** A scan of `load(` and `preload(` in `engine/kernel`,
  `engine/boot`, `engine/ui`, `engine/cores` for paths named `*_case.gd`, `*_probe.gd`, `*_oracle.gd`, `bugfix_*`
  or under `fixtures/` finds none outside the case files themselves. No rule holds this yet (WP-06-11). (measured)
- **G7. World equals alone.** The `world` step proves every game of `engine/boot/games.json` hashes in one world as
  alone (15 of 15 on 30 Nov, `docs/shifts/2026-11-29-night/VERDICT.md:32-33`). Untouched by this plan.
- **G8. The base mechanism.** A pack may declare `"base": "<template>"` and lint counts only its own lines
  (`engine/kernel/runner/lint_base.gd:13-38`, `contracts/PACK.md:79-82`). WP-06-09 builds on it.

### 2.2 Findings

**F1. The full gate cannot finish; the kernel suite's verdict moved outside the gate.** (read, measured)
- The step's cap is 30 minutes: `devx/lib/gate/godot-step.mjs:12` (raised from 15 on 11 Nov, comment at `:10-11`).
- Main checkout history, step `kernel.selftest`: last green 2026-11-19 21:00 (324 of 324 cases, 906 s, load 0.21).
  The five rows after it are FAIL: four were cut at 1,800 s (129, 217, 115 and 77 cases seen), the fifth completed
  408 cases in 1,628 s with one red. No row after 21 Nov. The row of 21 Nov 13:51 ran 77 cases in 1,800 s at load
  15.78: 23.4 s per case, against 2.8 s per case quiet.
- The suite kept growing: 565 cases took 1,920 s uncapped on 25 Nov (`docs/shifts/2026-11-24-night/VERDICT.md:94`),
  812 cases on 27 Nov (`docs/shifts/2026-11-27-day/VERDICT.md:48`), 817 on 30 Nov: "uncapped kernel suite 815
  passed, 2 failed" (`docs/shifts/2026-11-29-night/VERDICT.md:37`; the two reds were fixed by `2d0e6d89`).
  House estimate for today, from the repo's own ratios of 2.80 and 3.40 s per case: 2,288 to 2,778 s serial.
- The workaround is written down as a ritual: "run `bash engine/tools/selftest.sh` uncapped, judge it by its
  `N passed, M failed` line, and name every red case by running it on `main` and on the branch back to back"
  (`.claude/spark/config.md:39-42`, "promoted 2026-11-27, hit twice"; also `:162`).
- What is lost: the count-drop law has no baseline for this step (the last green count in the main checkout is 324,
  a fresh worktree has none: `devx/lib/gate/drops.mjs:11-19`), there is no clock-only handling, and the pre-push
  hook only runs the fast tier (`devx/lib/commands/hook.mjs:16`). `CLAUDE.md:25` asks for a green full tier before
  every merge to `main`; no such run exists in the main checkout's history after 21 Nov.
- The suite no longer fits the cap on a quiet machine either: "kernel.selftest now outruns its 1800 s cap (1684 s
  quiet before this spark)" (`.claude/spark/config.md:162`, 26 Nov).
- Cost: every landing pays one uncapped run (38 to 46 minutes by the estimate above) plus hand A/B, and the one
  law the LLM pipeline rests on ("a stopped run is never a pass") is met by reading a line by eye.

**F2. Clock checks are habitual reds that the gate cannot classify.** (read)
- `invariants.many_budget` holds a village game to a frame p50 of 1.0 ms (`engine/kernel/host/invariants.gd:16`,
  `:152-154`). The frame time is wall time between two physics callbacks (`engine/kernel/runner/worker.gd:174-177`),
  judged on each frame's best of two idle runs; up to two more runs are taken only when the stage p99 budget is
  missed, never for the p50 budgets (`engine/kernel/host/host.gd:191`).
- Hockey reads 0.989, 1.046 and 1.059 ms on a quiet machine (`docs/shifts/2026-11-29-night/VERDICT.md:34-36`) and
  1.0 to 1.5 ms under load: "as in every full run on this machine since 22 Nov"
  (`docs/shifts/2026-11-24-night/lanes/K2-figure/STANDUP.md:5`). The Director ruled on 11 Nov that 1.0 ms stands and
  "a physics-heavy game that needs more must say so in its manifest when that field exists"
  (`docs/reports/P1-MEASURE.md:192-193`). The field does not exist.
- The gate's clock markers do not know the check: `devx/lib/gate/flaky.mjs:10` lists `tick_timeout`,
  `invariants.frame_budget` and `starved`, not `many_budget`, `solo_budget` or `solo_frame_budget`. The `packs` step
  has no clock handling at all (`devx/lib/gate/steps/packs.mjs:53-67`), although `contracts/RUNNER.md:103-104` says
  "A caller re-runs a verdict whose only failure is clock-based once".
- The classifier tests for the presence of a marker, not for the absence of other failures
  (`devx/lib/gate/flaky.mjs:18-24`): a report with `invariants.determinism` false and `invariants.frame_budget`
  false is "clock-only", is retried, and passes as `flaky-retry-passed` if the second run happens to agree. No test
  covers that case (`devx/test/check.test.mjs:78-88`, `devx/test/p1_limits.test.mjs:10-20`). The second test file
  also pins a `tick_timeout` with `cpu_ms` as clock-only, which `contracts/RUNNER.md:122` calls "the pack's failure".
- 27 cases of the kernel suite run the `invariants` verb and expect exit 0, so each inherits the same clock check
  although it is about something else: `engine/tools/selftest.d/190-k2b.sh:11` (`k2.down_invariants`),
  `713-pushbox-lab.sh:7` (`feel.pushbox_invariants`); both are named as known reds in
  `docs/shifts/2026-11-27-day/lanes/M6-COMMON.md:16` and `standups/1344.md:4`.
- 109 wall-clock `timeout N` limits (60 to 900 s) sit on engine launches in 73 blocks, for example
  `845-budget-class.sh:12` (120 s) and `719-ball-gain.sh:10` (300 s), against "No case reads the wall clock"
  (`engine/tools/selftest.sh:4`, `engine/tools/selftest.d/README.md:5`). At 23.4 s per case under load a 60 to 120 s
  guard can end a healthy case. I found no record that proves one did. (measured; the consequence is inferred)

**F3. The kernel suite has no list of its cases, and its verdict logic is hand-copied per block.** (read, measured)
- `docs/GATE-HONESTY.md:79-83` says it: a case the script never ran is counted by nobody; "The scripts in
  `engine/tools/` have no case manifest."
- 174 blocks, 7,845 lines (`engine/tools/selftest.d/*.sh`). 40 use the shared `check` helper
  (`engine/tools/selftest.sh:22-51`); 132 carry the machine's Godot path as a literal and start the engine
  themselves with about 15 lines of launch, marker and stopped-run logic each, under block-unique variable names
  (shape: `796-walker-grid-hop.sh:7-45`).
- By a text heuristic 24 of those blocks never look for `SCRIPT ERROR` in the engine's output. Two read and
  confirmed: `270-life.sh:43-45` pipes the output through `grep '^LIFECASE'` and passes on "LIFECASE ok";
  `845-budget-class.sh:12-15` reads one verdict line. A script error printed before the marker is thrown away.
- This class has already produced false passes: bugfix-37 found "`world.same` says PASS when the world child
  stopped", "a filter selecting 0 cases exits 0" and "a filtered `rig.*` claim reads a stale kit.bot.json"
  (`docs/reports/bugfix-37/REPORT.md:15`, `:22`, `:41`), each fixed block by block. The suite had 219 cases that
  night (`REPORT.md:62`); it has 817 now, written by many lanes in the same hand-rolled way.
- Two numbers are used twice (`803-home-play-shows.sh` and `803-rink-refused.sh`; `812-create-juice.sh` and
  `812-skater-verbs.sh`): nothing checks the directory.
- Declared cross-block dependencies are few: `070` needs `060`; `130`, `170`, `200`, `210`, `240`, `260` need
  `110-p7.sh` (`# needs:` lines). That makes sharding feasible. Undeclared ones are not ruled out. (not verified)

**F4. The packs gate counts games, not runs, and compares no hash.** (read)
- `found` is the number of pack folders (`devx/lib/gate/steps/packs.mjs:70`), 10 today, while the work is 257 verb
  runs (227 manifest bots plus lint, smoke and invariants per pack; counted from the ten `pack.json` files). A bot
  dropped from a manifest is invisible to the count-drop law. It happened on 30 Nov: "shield's manifest held 30
  ladder cells (removed)" (`docs/shifts/2026-11-29-night/VERDICT.md:134`).
- Every bot's `state_hash` is collected and printed (`packs.mjs:58`, `:87`) and compared with nothing.
  `invariants` replays only the first bot of a manifest twice (`engine/kernel/host/host.gd:199`), so 217 of 227
  manifest bots are never checked for run-to-run determinism, and no run is compared with the commit before it.
- People do it by hand at each landing: "the 72 hashed pack verb runs are IDENTICAL to base"
  (`docs/shifts/2026-11-22-night/lanes/N1-kit/STANDUP.md:6`), "The 59 pre-existing bot scenarios kept their full
  hashes and frame counts against the original engine" (`engine/JOURNAL.md`, Timber Run entry of 18 Nov, 15:33).
- There is no way to gate one pack: `tl watch --once` runs lint, smoke and the first bot only
  (`devx/lib/commands/watch.mjs`), `tl check --only packs` runs all ten.

**F5. A quarter of the game code is copies, with no tool that sees drift.** (measured, read)
- Of 595 `.gd` files (61,646 lines) under `engine/packs`, `engine/templates`, `engine/seeds`, 154 files sit in 56
  byte-identical groups; the copies beyond the first are 15,104 lines, 24.5 %.
- Rink family against `engine/templates/rink_game` (29 `.gd` files): `hokej` holds 26 identical files (5,967
  lines), 0 changed, 0 game files of its own, and declares no base; `arsenal_hockey` holds 26 identical (5,376
  lines), 3 changed, and declares no base; `robot_soccer` declares the base, 19 identical, 10 changed.
- Six of robot soccer's 10 changed files changed only words: "WITH THE PUCK" to "WITH THE BALL", "PERIOD" to
  "ROUND", the verb labels (`engine/packs/robot_soccer/scripts/hud/front.gd:161-162`, `panel.gd:37`,
  `pausecard.gd:84,99,101`, `rules.gd:86,115,274-275`, `flow.gd:241`, `captions.gd:584`). A seventh, `skin.gd`,
  holds the data mechanism the pack built for exactly this, in its own copy only (`scripts/hud/skin.gd:18-44`,
  `GameSkin.say`, `data/skin.json` "words").
- Fixes live in one copy. Arsenal hockey fixed a key that does not answer ("a poke at open ice is drawn") in its
  copy of a base file (`engine/packs/arsenal_hockey/scripts/match_view.gd:167-174`); the template, hokej and robot
  soccer still have the old file. The lane asked where it belongs
  (`docs/shifts/2026-11-29-night/VERDICT.md:108`).
- Fight family, no base at all: `shield_wall` is `duel` copied and evolved. Shared code lines by file (comments
  and blank lines left out; the larger file is the divisor): `brain.gd` 504 of 524 (96 %), `fighter.gd` 441 of 470
  (94 %), `contact.gd` 283 of 321 (88 %), `feel.gd` 130 of 151, `show.gd` 297 of 393, `main.gd` 272 of 519,
  `gen/arms.gd` identical, 16 contact bots identical. The verdict of 30 Nov records the cost: the shield pilot
  "pressed twice per reaction, which hid what the verbs were worth; that is fixed" and "The duel's test pilot has
  the same double-reaction bug" (`docs/shifts/2026-11-29-night/VERDICT.md:83-84`, `:93`).
- A pack cannot load another pack's script (the fence allows `res://kits/`, `rigs/`, `style/`, `kernel/api/` only:
  `engine/kernel/runner/lint.gd:15`), so the reuse routes are the kernel, a core part (`ctx.cores.part`,
  `engine/kernel/api/tl_cores.gd:112-122`) or a base copy. `foreman rebase` moves Foreman jobs to a newer base
  (`engine/tools/selftest.d/866-create-rebase.sh:1-3`); nothing does it for house packs.

**F6. Ladder cells are invisible to their own tool in six of ten games.** (read, measured)
- `contracts/PACK.md:205`: ladder tests are "each also listed in `tests`" and "the gate runs one seed of each".
- `tl ladder` therefore reads cells from the manifest (`devx/lib/commands/ladder.mjs:35-40`; its own header at `:6`
  says "cells are found by file name"). 183 cell files exist; 37 are listed (duel 16, hockey 15, parkour 6). The
  other 146 are in arsenal_hockey (15), biplane_duel (35), bumper_kart_football (23), half_court (15), robot_soccer
  (28), shield_wall (30). For those six `tl ladder --pack ...` ends "found 0 cells" (`ladder.mjs:114`).
- The two halves of the contract sentence pull apart: listed cells are must-pass gate bots, 146 more of them would
  add 146 full matches to `packs`, and the Director removed 30 at a landing instead (F4).
- The tool's table is hockey-shaped (goals, periods, passes: `ladder.mjs:52-53`, `:109-111`). That is planner 05's.

**F7. The determinism fence has open doors, and the state hash is silently blind to some values.** (read; one
point inferred)
- The fence row is `(?<![\w.])randomize\s*\(` (`engine/kernel/runner/lint.gd:64`): the lookbehind excludes a dot,
  so `rng.randomize()` passes lint. `RandomNumberGenerator.new()` is not fenced. Per the Godot 4 class reference a
  new generator has a pseudo-random seed (inferred from the reference, not run here), so a pack that makes one and
  never seeds it is random and passes lint. House code does seed by hand:
  `engine/templates/rink_game/scripts/hud/barks.gd:21,48`, `captions.gd:27,102` beside it,
  `engine/packs/half_court/scripts/brain.gd:10,19` (9 game-script sites with the copies in three packs).
- Those private generators are outside the hash: it covers bodies, `_pack_state()`, `ctx.rng` and input
  (`engine/kernel/host/statehash.gd:53-70`).
- Two kernel fallbacks make an unseeded generator when no context is found: `engine/kernel/api/tl_fracture.gd:92`,
  `engine/kernel/api/tl_spawner.gd:57`.
- `canon()` hashes a value of a type it does not know as the type's name (`statehash.gd:157`): a `Vector2i`,
  `Color`, `Quaternion` or `Transform3D` inside `_pack_state()` contributes the same bytes whatever its value, with
  no warning.
- The fence applies to packs at lint time only. No static rule holds G3 and G4 for the kernel API, cores,
  templates, kits, rigs and style.

**F8. A worktree cannot run the full gate, and two steps read an untracked job.** (read)
- `item.selftest` and `ui.selftest` need `site/marble-run-three-marbles-20261110-2`, which is gitignored job output
  (`devx/lib/gate/steps/selftests.mjs:9-16`, `engine/tools/item.sh:108-110`, `engine/ui/selftest.gd:34`): NOT RUN
  in every worktree. Two devx tests skip without it and one of them fails when only one of the two jobs was copied
  (`devx/test/ledger.test.mjs:95-110`: the guard looks for job 2, the second test reads job 1). A skipped test
  counts as completed (`devx/lib/gate/counts.mjs:20`).
- Preparing a worktree is a four-step manual ritual, "hit twice": `npm ci`, plain copies of two `site/` jobs, the
  ignored rink binaries copied "BY CONTENT", `npm run build` (`.claude/spark/config.md:28-31`). The parts the two
  selftests read are small: `job.jsonl` 52 KB, `state.json` 25 KB, `children.jsonl` 4 KB, `promoted/` 43 KB; the
  10 MB is pictures (7.3 MB) and reports (2.4 MB).

**F9. The API grows by accretion and nothing measures use.** (measured by name match)
- `KERNEL_API` went from 1.5 on 17 Nov (`contracts/README.md:3`) to 1.31 (`engine/kernel/runner/manifest.gd:7`).
  `docs/generated/API-V1.json` holds 794 members in 51 classes; rule `api-v1` forbids removing one without a major
  version (`devx/arch.rules.json`).
- Counting a member as used when `.name(` or `Class.name` appears anywhere (generous): 376 members have no user in
  any pack, seed, template, kernel example or core; 267 have none anywhere outside the API layer, test cases
  included. Whole areas: `TLVehicle` 22 of 40 unused anywhere, `TLRules` 16 of 46, `TLSpawner` 10 of 19.
- `engine/kernel/API.md` is 1,386 lines, 128,548 bytes; sections 18 to 29 are appended in landing order.
- Cost: every unused member is prompt weight and an untested path for an LLM builder. Removal is an owner matter;
  stopping further growth without a consumer is cheap (WP-06-12).

**F10. Smaller items, each real.** (measured, read)
- Test code is 26.5 % of `engine/kernel` by file name (91 of 309 files, 19,556 of 73,707 lines outside examples),
  and the export ships everything (`engine/export_presets.cfg:9-11`: `all_resources`, empty exclude filter).
  Export size is planner 07's; the wall rule is WP-06-11.
- The 600-line rule (`devx/arch.rules.json`, `size-ratchet`) is met by packing: 11 non-Foreman files sit at exactly
  600 lines, 41 within 570 to 600; `engine/kernel/runner/lint.gd` is at 600 with lines up to 301 characters, so
  the fence table cannot take one more row without a split (WP-06-08 does the split).
- `tl.sh import` always exits 0 (`engine/tools/tl.sh:88-89`). The window lock is written twice
  (`engine/tools/world.sh:67-73`, `engine/tools/view.sh:35-41`). The machine's Godot path is a literal in 193
  places outside docs and frozen history.

## 3. Targets and how they are measured

Machine time below is wall time of tools on this machine, not game time. Game time stays physics frames at 60 Hz.

| # | Target | Instrument | Baseline in the repo |
|---|---|---|---|
| T1 | `tl check --tier full` carries every kernel case to a verdict inside the gate: no step cut by a cap, `units_found == units_completed`. Each shard under 900 s on a quiet machine. | the gate's own JSON line and `.tl/gate-history.jsonl`; `.tl/gate-kernel/shard-<i>.log` (WP-06-05) | last green `kernel.selftest` 19 Nov, 324 cases; last five rows FAIL, four cut at 1,800 s; 817 cases on 30 Nov. House estimate 572 to 694 s per shard of four. |
| T2 | The suite's cases are a committed list: lines of `engine/tools/selftest.manifest.tsv` equal cases run, in any checkout, with no history file. | `selftest.sh` manifest law and cases `gate.manifest_*` (WP-06-01) | no list. 815 passed and 2 failed on 30 Nov, read from a trailer line. |
| T3 | No FAIL whose only failed checks are clock checks on a busy machine (it reads NOT RUN, exit 2); a failure that mixes a clock check with a real one is never retried as a flake. | `devx/test/flaky.test.mjs`, `devx/test/packs.test.mjs`; field `not_run` of the gate line (WP-06-04, -05, -06) | hockey `invariants.many_budget` red in every full run since 22 Nov; 27 kernel cases exposed; the mixed case classifies as clock-only today. |
| T4 | Every manifest bot of the ten house games has a recorded hash, read equal in two runs, and `tl hashes diff` is clean on an unchanged tree. | `devx/hashes/<pack>.json`, `tl hashes diff`, the `packs` step (WP-06-07) | 0 of 227 compared between commits; 10 of 227 run twice (the first bot of each pack). |
| T5 | Copies are declared and drift-free: 0 packs with an undeclared base, 0 stale base copies, robot soccer at most 4 changed base files. | `tl base status`, arch rule `base-drift` (WP-06-09, -10) | 2 undeclared (hokej 26 files, arsenal_hockey 26 files); robot_soccer 10 changed. |
| T6 | The tools reach their inputs: `tl ladder --list` finds 183 of 183 cells; a prepared worktree runs the full gate with 0 steps NOT RUN for a missing input. | `tl ladder --list --pack <dir>`; the gate line's `not_run` (WP-06-02, -03, -14) | 37 of 183 cells; `item.selftest` and `ui.selftest` NOT RUN in every worktree; 2 devx tests skipped. |

Not a target this week: exit 0 of the whole full gate. It needs hockey under its budget on a quiet machine, which is
planner 07's work or the owner's ruling (section 7, question 3).

## 4. Work packages

Rules for every builder of this plan (they come from `CLAUDE.md`, `contracts/README.md` and
`.claude/spark/config.md`; they are not optional):
- One worktree per package, made by the Director. Builders run no git command. Claim the package's file globs in
  `.claude/sessions.json` first; `tl arch` fails on an overlap.
- Never edit `contracts/*`, `docs/generated/**` by hand, `spike/`, `kitlab/`, or another session's files.
- CPU: the owner's rule of 29 Nov is "under 70 %" (`docs/shifts/STATE.md:591`). One Godot at a time per builder
  unless the package says otherwise. Never kill a process you did not start; end every process you start.
- Scripts and files with quoted passages are written with the Write tool, never as a bash heredoc. Bash `grep` has
  crashed on this machine: use `git grep` and leave no `*.stackdump` file behind.
- Keep each file's line endings as git has them. New text files use LF.
- Before "done": `node devx/bin/tl.mjs check --tier fast` exits 0 (exit 2 for `foreman.typecheck` without
  `foreman/node_modules` is reported, not hidden), plus the package's own acceptance commands. Report what ran,
  what failed and what was not evaluated. The report is the final message; builders cannot write report files.
- A hash that moves and a case that turns red are findings to report, never things to mute.

### WP-06-01 Kernel suite: whole-block selection, shards, a committed case list

- **Goal**: `engine/tools/selftest.sh` can run a named set of blocks or shard i of n, and an unfiltered run fails
  when the cases it ran differ from a committed list.
- **Why**: F1, F3. **Size**: M, plus about 90 minutes of machine time (house estimate: two passes of four shards).
- **Files and symbols**: `engine/tools/selftest.sh` (`check` at `:22-51`, `verdict` at `:53-56`, the block loop
  at `:62-72`, the trailer at `:76-82`); new `engine/tools/selftest.plan.mjs`; new
  `engine/tools/selftest.manifest.tsv` and `engine/tools/selftest.weights.tsv`; new block
  `engine/tools/selftest.d/355-gate-manifest.sh`; new fixture folder `engine/tools/selftest.d/_fixture_manifest/`
  (three blocks that only call `verdict`, and a manifest); `engine/tools/selftest.d/README.md`;
  `engine/tools/world.sh` and `engine/tools/view.sh` (`win_lock`, one added line each); header tags in blocks.
- **Approach** (decisions made):
  1. Options, in any order before or after the positional name filter: `--blocks=<a.sh,b.sh>` (whole blocks by
     file name), `--shard=<i>/<n>` (i from 1), `--list` (print the plan, start nothing, exit 0),
     `--write-manifest`. An unknown `--x` prints usage and exits 2. Test seams: `TL_SELFTEST_BLOCKS_DIR`,
     `TL_SELFTEST_MANIFEST`, `TL_SELFTEST_WEIGHTS` (defaults next to the script).
  2. `selftest.plan.mjs` is pure Node with a small CLI. `planShards(blocks, weights, n)`: a unit is a block plus
     every block that names it in `# needs: ... from NNN-x.sh` (transitively); all blocks tagged `# window: yes`
     form one unit pinned to shard 1; units sorted by weight descending (ties by name) go to the lightest shard;
     inside a shard the C sort order is kept. A block without a weight counts 30 s. Same input, same plan.
  3. The runner exports `TL_SELFTEST_BLOCK` (the block's file name) around each block and writes
     `$OUT/blocks.tsv` (`block`, cases, seconds from bash `SECONDS`). `verdict` appends `block<TAB>case` to
     `$OUT/cases.tsv` for every case that is not one of the runner's own (`selftest.*`).
  4. The law, applied when no name filter is set, over the blocks that ran: a case in the list that did not run is
     `FAIL selftest.manifest.missing`; a case that ran and is not listed is `FAIL selftest.manifest.unlisted` (the
     message names the command of step 6); a name that ran twice is `FAIL selftest.manifest.duplicate`; a block
     that ran no case is `FAIL selftest.manifest.empty`; otherwise one `PASS selftest.manifest  (N cases of B
     blocks as listed)`. These lines go through `verdict`, so the trailer and the gate count them. No list file at
     all is a FAIL in an unfiltered run. A run with a name filter prints "manifest not checked (name filter)".
  5. Trailer form unchanged: `selftest: N passed, M failed (shard i/n; reports in ...)`. Exit codes unchanged.
  6. `--write-manifest` rewrites the rows of the blocks that ran whole (other rows are kept), sorted by block and
     run order, and their rows in the weights file. It refuses a name filter (exit 2). Weights are machine time
     used only to balance shards; the README says that no verdict reads them.
  7. Windowed blocks: `win_lock` in `world.sh` and `view.sh` appends `${TL_SELFTEST_BLOCK:-?}` to `$TL_WINDOW_LOG`
     when that variable is set. Tag with `# window: yes` every block in that log after the first pass, plus the
     blocks that start a window themselves. The static floor I found: `010-min.sh`, `200-k2c.sh`, `240-k5.sh`,
     `867-rink-voice-none.sh`, `868-rink-hint.sh` (the `capture` verb), `300-rig.sh` (`look.sh`),
     `812-skater-verbs.sh` (`view.sh`), `532-flight-dust.sh`, `801-scripted-window.sh`, `802-dungeon-quit.sh` (an
     engine start without `--headless`). Expect more.
  8. Block `355-gate-manifest.sh` runs the real runner nested on the fixture folder (no Godot): cases
     `gate.manifest_ok`, `gate.manifest_missing`, `gate.manifest_unlisted`, `gate.manifest_duplicate`,
     `gate.shard_union` (every fixture block in exactly one shard, a `# needs:` pair together, the tagged block in
     shard 1), `gate.shard_trailer` (a shard counts and checks only its own blocks).
  9. Generate the list: in a prepared tree (WP-06-02, or the copies of `.claude/spark/config.md:28-31`) run
     `bash engine/tools/selftest.sh --shard=i/4 --write-manifest` for i = 1..4, one after the other, with
     `TL_WINDOW_LOG` set. Tag the windowed blocks, read `--list` again, then run the four shards once more without
     `--write-manifest`: that second pass is the proof.
  10. A case that is red in a shard: run its block alone (`--blocks=<file>`). Red alone and green after its
      predecessors are added means a hidden dependency: add the `# needs:` line. Red alone and red on `main` is a
      real red: name it in the report.
- **Not to do**: rename, merge or split a case; change what `check` accepts; add a switch that skips the law; run
  two shards at once (WP-06-15 and the owner decide that); edit a block beyond its header tags and `# needs:` lines.
- **Acceptance**:
  - `bash engine/tools/selftest.sh gate.manifest` prints `PASS gate.manifest_ok`, `PASS gate.manifest_missing`,
    `PASS gate.manifest_unlisted`, `PASS gate.manifest_duplicate` and `selftest: 4 passed, 0 failed`.
  - `bash engine/tools/selftest.sh gate.shard` prints `PASS gate.shard_union`, `PASS gate.shard_trailer`.
  - `bash engine/tools/selftest.sh --list --shard=1/4` prints four `shard i/4:` lines and starts no engine.
  - Each of `bash engine/tools/selftest.sh --shard=i/4` (i = 1..4) ends `selftest: N passed, 0 failed (shard i/4;`
    and contains `PASS selftest.manifest`. The four N sum to the list's line count plus 4. Record the figure.
- **Red first**: with block 355 added and the old runner, `bash engine/tools/selftest.sh gate.manifest_missing`
  prints `FAIL gate.manifest_missing` (the nested run exits 0 and prints no `FAIL selftest.manifest.missing`).
- **Depends on**: nothing. WP-06-02 makes the tree; without it use the manual copies.
- **Risk and rollback**: hidden cross-block dependencies and windows that overlap are found in step 9 and 10, not
  before. Rollback is one file (`selftest.sh`); the tags are comments.
- **Context**: engine-tools. Rule: "usage headers agree with verbs.json (`tl arch` verbs-contract);
  `tl check --tier full`".

### WP-06-02 `tl trees prep`: a worktree that can run the full gate

- **Goal**: one command gives a worktree the ignored inputs the gate needs, by content, never by link.
- **Why**: F8. **Size**: S.
- **Files and symbols**: `devx/lib/commands/trees.mjs` (`parse` at `:19-37`, `execute`), `devx/lib/trees/core.mjs`
  (new `prepTree`, next to `removeTree` at `:125`), `devx/test/trees.test.mjs`, `engine/tools/tl.sh:88-89`,
  `CLAUDE.md` (the `tl trees` line of the command list).
- **Approach**:
  1. `tl trees prep <name> [--apply] [--no-foreman] [--no-import]`, a dry run unless `--apply`, as `remove` is.
  2. One table `PREP_INPUTS` in `core.mjs`: `site/marble-run-three-marbles-20261110-1`,
     `site/marble-run-three-marbles-20261110-2`, `engine/cores/rink/bin`, `engine/cores/rink/lab/bin`. Copy file
     by file from the main checkout; never overwrite a file the tree already has; never create a link; refuse when
     a destination folder holds a junction or symbolic link (`scanTree(...).links`) and refuse the main checkout
     as the target.
  3. Then `npm ci` and `npm run build` in the tree's `foreman/` when `node_modules` or `dist` is missing, then
     `bash <tree>/engine/tools/tl.sh import`. No Godot: that step is NOT RUN. One PASS, FAIL or NOT RUN line per
     input with "copied N files (M already there)".
  4. `tl.sh import` returns the engine's exit code and prints its error lines instead of `exit 0`.
- **Not to do**: no `git` call beyond what `listWorktrees` already does; no `cp -r` of a folder into a folder that
  exists (`.claude/spark/config.md:30-31` records what that did); no deletion of anything.
- **Acceptance**: `node --test devx/test/trees.test.mjs` reports `fail 0` in its summary and includes the new
  tests "prep copies the ignored inputs by content", "prep is a dry run unless --apply", "prep never overwrites a
  file of the tree".
  `node devx/bin/tl.mjs trees prep <a worktree>` prints the plan and the line
  `# tl trees prep is a dry run unless --apply is given`.
- **Red first**: the new tests fail before the verb exists (`unknown verb 'prep'`, exit 2).
- **Depends on**: nothing. **Risk and rollback**: copying 20 MB of `site/` per tree; `--no-foreman` for a tree that
  needs no Foreman. Revert the two devx files.
- **Context**: devx (rule: "`tl check --tier fast`"); `tl.sh` is engine-tools.

### WP-06-03 Ladder cells are found on disk; every bot file is reachable

- **Goal**: `tl ladder` runs the ladder of every house game; a bot file that nothing runs is a finding.
- **Why**: F6. Planners 01 and 05 need this command on Day 1. **Size**: S.
- **Files and symbols**: `devx/lib/commands/ladder.mjs` (`findCells` at `:35-41`, `parseArgs`, `execute`),
  `devx/test/ladder.test.mjs:27-31`, new `devx/lib/arch/tests.mjs` (checker `testsReachable`),
  `devx/lib/arch/checkers.mjs`, `devx/arch.rules.json`, `devx/test/arch.test.mjs`.
- **Approach**:
  1. `findCells(packDir, only)` returns the union of `tests/bot_ladder_<level>_<hand>.gd` files on disk and the
     manifest entries of that name, sorted, each with `listed: true|false`. A listed cell without a file stays a
     cell, so its runs fail in sight. This follows the contract's own sentence "The cells are found by this name".
  2. `tl ladder --pack <dir> --list` prints the cells and their count and starts no engine.
  3. Rule `tests-reachable` (error): for each folder of `engine/packs/*` and `engine/templates/*`, a top-level
     `tests/*.gd` must be listed in `pack.json`, or be a ladder cell by name, or be named by an `extends "..."`,
     `preload("...")` or `load_script("...")` of another file of the same pack, or be byte-equal to the file at
     the same path of a template, or be named as `tests/<file>` in a block of `engine/tools/selftest.d/`. A ladder
     cell's `extends` target must exist and its hand suffix must be one of idle, newcomer, regular, sharp, perfect
     (all 183 pass today: 22, 28, 69, 38, 26). Expected findings today: none. The rule prints one note: the count
     of ladder cells not listed in their manifest (146 today), for question 2 of section 7.
- **Not to do**: do not edit any `pack.json`; do not change the table's columns (planner 05's); do not make an
  unlisted cell an error before the owner answers question 2.
- **Acceptance**: `node --test devx/test/ladder.test.mjs devx/test/arch.test.mjs` reports `fail 0` in its
  summary. For each of the ten packs
  `node devx/bin/tl.mjs ladder --pack engine/packs/<name> --list` prints its count: arsenal_hockey 15,
  biplane_duel 35, bumper_kart_football 23, duel 16, half_court 15, hockey 15, hokej 0 (exit 1, "found 0 cells"),
  parkour 6, robot_soccer 28, shield_wall 30. `node devx/bin/tl.mjs arch` prints `PASS  tests-reachable`.
- **Red first**: a new test "cells on disk that the manifest does not list are found" fails on today's `findCells`.
- **Depends on**: nothing. **Risk and rollback**: a ladder of 35 cells by 20 seeds is long; the command already
  takes `--cells` and `--par`. Under the CPU rule use `--par 3` at most. Revert two files.
- **Context**: devx. Rule: "`tl check --tier fast`".

### WP-06-04 A clock-only verdict means only clock checks failed

- **Goal**: the classifier reads the report, not a text marker; it knows all four budget checks.
- **Why**: F2. **Size**: S.
- **Files and symbols**: `devx/lib/gate/flaky.mjs` (`CLOCK_MARKERS` at `:10`, `classify` at `:18-25`),
  `devx/lib/gate/steps/selftests.mjs:28`, `devx/test/check.test.mjs:78-88`, `devx/test/p1_limits.test.mjs`, new
  `devx/test/flaky.test.mjs`, `docs/GATE-HONESTY.md` (one paragraph under "The law").
- **Approach**:
  1. Export `CLOCK_CHECKS`: `invariants.frame_budget`, `invariants.many_budget`, `invariants.solo_budget`,
     `invariants.solo_frame_budget`.
  2. Export `clockOnlyReport(report)`: true when (a) outcome is `failed`, at least one check failed, every failed
     check id is in `CLOCK_CHECKS` and no error has a kind other than `budget`; or (b) outcome is `not_run` and an
     error message starts with `starved:`; or (c) `watchdog.reason` is `tick_timeout` and `watchdog.cpu_ms` is
     absent (the wall-time fallback of a machine without a process clock). A `tick_timeout` that carries `cpu_ms`
     is the pack's failure (`contracts/RUNNER.md:122`): not clock-only.
  3. `classify` parses each failed case's report as JSON and asks `clockOnlyReport`; a report that does not parse
     is real. Add the three new check ids to the text markers that `selftests.mjs` applies to FAIL lines.
  4. Change the assertion of `devx/test/p1_limits.test.mjs` for the `cpu_ms` report and say why in the test's name.
- **Not to do**: do not widen the rule (an unknown failure stays real); do not retry more than once anywhere.
- **Acceptance**: `node --test devx/test/flaky.test.mjs devx/test/check.test.mjs devx/test/p1_limits.test.mjs`
  reports `fail 0` in its summary; the new file has at least: only `many_budget` failed is clock-only;
  `determinism` plus `frame_budget` failed is not; `tick_timeout` with `cpu_ms` is not; `starved` is.
- **Red first**: on today's code the first two assertions fail (the marker is missing at `flaky.mjs:10`; presence
  is enough at `:21-24`).
- **Depends on**: nothing. **Risk and rollback**: a real runaway is no longer retried, which is the contract.
  Revert one file.
- **Context**: devx. Rule: "`tl check --tier fast`".

### WP-06-05 The gate runs the kernel suite in shards and rereads clock cases alone

- **Goal**: `tl check --tier full --only kernel.selftest` completes and judges every case.
- **Why**: F1, F2. **Size**: M, plus about 45 minutes of machine time for one run.
- **Files and symbols**: `devx/lib/gate/steps/kernel.mjs` (6 lines today), `devx/lib/gate/godot-step.mjs`
  (`TIMEOUT_MS`, `judgeScript`, `runScriptStep`), new `devx/test/kernel-shards.test.mjs`, `docs/GATE-HONESTY.md`
  (the `kernel.selftest` row of the audit table and the first bullet of "What this does not catch").
- **Approach**:
  1. One step id, `kernel.selftest` (history and `--only` stay valid). `TL_SELFTEST_SHARDS`, default 4.
  2. First `bash engine/tools/tl.sh import` once; a failure is NOT RUN ("the class cache could not be built").
  3. Shards run one after the other with `selftest.sh --shard=i/n`, each with its own `TL_SELFTEST_DIR`. Cap per
     shard: the larger of 30 minutes and 8 times the shard's recorded seconds in `selftest.weights.tsv` (8 is the
     measured ratio of 21 Nov: 23.4 s per case at load 15.78 against 2.8 s quiet). `judgeScript` per shard.
  4. The step's found and completed are the sums. A shard without its trailer or past its cap fails the step and is
     named: `shard 3/4 timed out after 2400 s after 151 cases`. A shard killed from outside is NOT RUN.
  5. Clock reread: when every failed case of the whole step is clock-only (`clockOnlyReport` on its report in the
     shard's folder), rerun those cases after the last shard, one name filter at a time, alone. Green on the
     reread counts as passed and the detail starts `flaky-retry-passed: <case>`. Red again on clock checks only:
     sample the machine twice with `devx/lib/perf/quiet.mjs` (`sample`, `judge`); busy gives NOT RUN ("could not
     run: <case> is a clock check and the machine is busy (use 87 %, probe 0.71): not judged"), quiet gives FAIL.
     Any failed case that is not clock-only fails the step with no reread.
  6. The step never returns `clockOnly: true` to the engine (that would rerun the whole suite).
  7. Each shard's whole output is kept in `.tl/gate-kernel/shard-<i>.log` on every run. Detail on a pass:
     `820 cases passed in 4 shards (612 s, 598 s, 640 s, 575 s)` with the real figures.
- **Not to do**: no parallel shards here; no change to `engine.mjs`; no cap removal.
- **Acceptance**: `node --test devx/test/kernel-shards.test.mjs` reports `fail 0` in its summary with tests for:
  four shards pass and the counts add; a shard without a trailer fails and is named; a killed shard is NOT RUN; a
  clock-only case
  green on the reread passes with the flaky text; clock-only twice on a busy machine is NOT RUN; a real failure
  beside a clock failure is FAIL with no reread; a failed import is NOT RUN. Then
  `node devx/bin/tl.mjs check --tier full --only kernel.selftest` prints
  `PASS  kernel.selftest ... [N/N] N cases passed in 4 shards` and exits 0. Exit 2 with "machine is busy" is an
  accepted result on a loaded machine; exit 1 must name real red cases, each rerun alone before it is reported.
- **Red first**: the same command on `main` today ends `FAIL  kernel.selftest` with "timed out after 1800 s and was
  killed" (the state of the rows of 20 and 21 Nov and of every shift report since).
- **Depends on**: WP-06-01, WP-06-04.
- **Risk and rollback**: under heavy load a shard can still pass its cap; the verdict is then an honest FAIL that
  says so. Rollback: restore the 6-line `kernel.mjs`.
- **Context**: devx. Rule: "`tl check --tier fast`".

### WP-06-06 The packs step counts runs, handles clock checks per run, and one pack can be gated alone

- **Goal**: a dropped bot is a count drop; a clock check costs one rerun of one verb, not a hand A/B; `tl pack
  check <name>` runs the gate's units for one game.
- **Why**: F2, F4. Every game lane of the week needs the one-pack command. **Size**: M.
- **Files and symbols**: `devx/lib/gate/steps/packs.mjs` (`unitsOf`, `gatePacks` at `:44-71`, `run`), new
  `devx/lib/commands/pack.mjs`, `devx/test/packs.test.mjs`, new `devx/test/pack-cmd.test.mjs`,
  `docs/GATE-HONESTY.md` (the `packs` row), `engine/packs/README.md` and `CLAUDE.md` (one line each for the command).
- **Approach**:
  1. `found` is the number of verb runs, `completed` the runs done; the detail keeps "10 games". The first run
     after the change reads 257, a rise, so nothing drops. From then on a removed bot needs
     `tl check --tier full --expect-drop packs`.
  2. `gatePacks` becomes async and takes `{machine}`. A unit whose verify line is clock-only (`clockOnlyReport`)
     is run once more (both outputs kept: `<pack>.<verb>.log`, `<pack>.<verb>.retry.log`). Green: done, listed as
     retried. Clock-only again: `machine()` (two samples and `judge` of `quiet.mjs`); busy puts the unit in
     `notJudged`, quiet makes it a failure.
  3. The step: any failure is FAIL as today; else any `notJudged` is NOT RUN with
     "could not run: hockey invariants (invariants.many_budget 1.33 ms, budget 1.0) is a clock check and the
     machine is busy: not judged; 256 of 257 verb runs done"; else PASS, starting `flaky-retry-passed:` when a
     unit was retried.
  4. `tl pack check <dir|name> [--verbs lint,smoke,bot,invariants] [--test tests/x.gd]`: the same units through
     the same core, one PASS or FAIL line per unit, the `tl.devx/1` line last, outputs under
     `.tl/pack-check/<pack>/`, no gate history row. A bare name resolves to `engine/packs/<name>`, then
     `engine/seeds/<name>`.
- **Not to do**: do not add a pack filter to `tl check` (a partial run must never become a count baseline); do not
  rerun a unit whose failure is not clock-only.
- **Acceptance**: `node --test devx/test/packs.test.mjs devx/test/pack-cmd.test.mjs` reports `fail 0` in its
  summary. `node devx/bin/tl.mjs pack check parkour` prints 21 PASS lines (lint, smoke, 18 bots, invariants) and a last
  line with `"ok":true`. `node devx/bin/tl.mjs check --tier full --only packs` prints `[257/257]` on a pass; with
  hockey at 0.989 to 1.059 ms the expected result today is NOT RUN on a busy machine and PASS or FAIL on a quiet
  one. Report which, with the figure.
- **Red first**: the new test "a unit that fails only `invariants.many_budget` is run once more and, still over on
  a busy machine, is not judged" fails on today's `gatePacks`, which returns a failure.
- **Depends on**: WP-06-04.
- **Risk and rollback**: the PASS line changes from `[10/10]` to `[257/257]`; anything that parses the old figure
  breaks (the gate engine does not; I did not search shift tools or the Foreman for a reader). Revert two files.
- **Context**: devx. Rule: "`tl check --tier fast`".

### WP-06-07 A committed hash ledger: every bot's hash is compared

- **Goal**: a hash that moved is a FAIL until it is accepted with one command; a pure refactor is proven by a
  clean diff.
- **Why**: F4. It is also the acceptance instrument of WP-06-08, -09, -10 and of every kernel change of the other
  areas. **Size**: M, plus about 60 minutes of machine time (two recordings of all ten packs, house estimate from
  535 s for 2 packs on 21 Nov).
- **Files and symbols**: new `devx/lib/gate/hashes.mjs`, new `devx/lib/commands/hashes.mjs`,
  `devx/lib/gate/steps/packs.mjs` (the compare, after the run), `devx/lib/commands/pack.mjs`, new
  `devx/hashes/<pack folder>.json` (ten files), new `devx/test/hashes.test.mjs`, `docs/GATE-HONESTY.md` (a section
  "Hash moves"), `CLAUDE.md` (one command line).
- **Approach**:
  1. One file per pack so that lanes on different games do not collide:
     `{"schema": "tl.hashes/1", "machine": "<machineId()>", "kernelApi": "1.31", "rows": {"smoke":
     "<16 hex>@<frames>", "bot:bot_x": "...", "invariants": "...", "invariants.bot": "..."}}`, keys sorted, one
     row per line. `machineId` is the one of `devx/lib/commands/perf.mjs:18`. `kernelApi` is information only.
  2. Every packs run (gate or `tl pack check`) writes what it saw to `.tl/gate-packs/hashes.observed.json` with
     `complete: true|false` per pack.
  3. The judge, per pack: same machine and a row differs gives `moved`; a run with no row gives `new`; a row with
     no run gives `gone`. Another machine: no comparison, the detail says "hashes not compared: the ledger is for
     <machine>". `moved` fails the step: "hashes moved: hockey bot:bot_match 1a2b.. -> 3c4d.. (+3 more); if
     intended: node devx/bin/tl.mjs hashes accept --pack hockey, and say why in the commit". `new` and `gone` are
     notes in the detail, not failures.
  4. `tl hashes diff [--pack <name>]` prints the table and exits 1 on a move. `tl hashes accept [--pack <name>]`
     writes the observed rows; it refuses a pack whose observed run was not complete. `tl hashes show`.
  5. First ledger: record every pack twice with `tl pack check <name>` (one pack per call keeps calls short). A
     row that differs between the two recordings is a determinism finding: do not accept it, list it under
     `"unstable"` in that pack's file with both values, and name it first in the report.
- **Not to do**: do not accept a move without reading why it moved; do not compare across machines; do not put the
  ledger inside a pack folder (lint owns that layout).
- **Acceptance**: `node --test devx/test/hashes.test.mjs` reports `fail 0` in its summary. After
  `node devx/bin/tl.mjs pack check parkour`, `node devx/bin/tl.mjs hashes diff --pack parkour` prints
  `PASS  hashes:parkour` with `[21/21] as recorded` (smoke, 18 bots, invariants, invariants.bot: the figure the
  run gives is the one to record) and exits 0. `tl check --tier full --only packs` on the unchanged tree shows no
  move.
- **Red first**: the test "a unit whose hash differs from the ledger fails the step" fails today: the step prints
  hashes and compares nothing (`packs.mjs:58`, `:87`).
- **Depends on**: WP-06-06.
- **Risk and rollback**: unknown until run: whether all 227 bots hash the same in two processes. The `unstable`
  list keeps the ledger usable. Friction: every lane that changes a game or the kernel must accept its moves;
  that is the point, and it is one command. Rollback: delete `devx/hashes/`; the judge then says "no ledger".
- **Context**: devx. Rule: "`tl check --tier fast`".

### WP-06-08 Shut the fence's three doors; warn where the hash is blind

- **Goal**: `rng.randomize()` and a never-seeded generator fail lint; the kernel never falls back to an unseeded
  generator; a `_pack_state()` value the hash cannot read is named in a warning.
- **Why**: F7, F10. **Size**: M.
- **Files and symbols**: `engine/kernel/runner/lint.gd` (tables at `:27-200`, their use at `:383-424`), new
  `engine/kernel/runner/lint_tables.gd` (and the `.uid` the import writes),
  `engine/kernel/examples/bad_fence/scripts/fence.gd` (two lines before `# FENCE END`),
  `engine/kernel/api/tl_fracture.gd:92`, `engine/kernel/api/tl_spawner.gd:57`,
  `engine/kernel/host/statehash.gd` (new static `unreadable`),
  `engine/kernel/runner/pack_life.gd` (one call, into `warnings`), new example
  `engine/kernel/examples/bad_state_types/` (`pack.json`, `scripts/main.gd`, `tests/bot_idle.gd`), new block
  `engine/tools/selftest.d/022-fence-rng.sh` (and its rows in the case list), `engine/kernel/API.md` (the fence's
  kernel extensions and section 22), `engine/JOURNAL.md`.
- **Approach**:
  1. Split first: move `FENCE`, `BYPASS`, `BYPASS_STYLE`, `BYPASS_GEOMETRY`, `BYPASS_RULES`, `CAPABILITY_USE`,
     `GEOMETRY_RE` and `NODE_PATH_CALLS` to `lint_tables.gd` as constants and read them as `Tables.FENCE` and so
     on at the use sites. No global class name (the supervisor rule of `lint.gd:4`). `lint.gd` is at 600 lines,
     the arch budget. `git grep` finds `FENCE`, the `BYPASS` tables, `CAPABILITY_USE` and `GEOMETRY_RE` used in
     `lint.gd` only; check `NODE_PATH_CALLS` the same way before moving it.
  2. One new row: `\.\s*randomize\s*\(`, label `.randomize(`, hint "a generator seeded from the clock: set its
     seed from ctx.seed, or use ctx.rng". 0 uses in house code today.
  3. One file-level check: a script that contains `RandomNumberGenerator.new(` and no assignment to `.seed` or
     `.state` anywhere in the file is a fence error at the line of the `.new(`: "a RandomNumberGenerator that is
     never seeded draws from the clock: set its seed from ctx.seed in this file, or use ctx.rng". All 13 house
     sites pass (the 9 game-script sites of F7 and the 4 test pilots assign `rng.seed`).
  4. Kernel fallbacks: with no context, seed the generator with a constant and say so once with `push_warning`
     ("TLSpawner without a pack context: fixed seed"). No silent randomness.
  5. `StateHash.unreadable(value, path)` returns the key paths whose type `canon` hashes as a type name.
     `pack_life.gd` calls it once, after the pack's first `_pack_state()`, and appends one warning per path:
     "_pack_state().cell holds a Vector2i: the state hash reads only its type; return numbers, strings, Vector2,
     Vector3, arrays or dictionaries". A warning fails nothing (`contracts/RUNNER.md:115-116`); no hash changes.
  6. Example `bad_state_types` returns a `Vector2i` and a `Color` in `_pack_state()`. Block 022 has the cases
     `state.types_warned` (`check ... 0 smoke "--pack=$EX/bad_state_types" --frames=60` with the warning text as
     the pattern) and `fence.kernel_fallback` (neither API file holds `else RandomNumberGenerator.new()`).
- **Not to do**: do not fence `RandomNumberGenerator.new(` outright (9 house sites use it correctly); do not
  extend `canon` (it would move hashes: question 4 of section 7); do not touch `contracts/PACK.md` (put proposed
  wording for its fence list in the report); do not bump `KERNEL_API` (no member changes).
- **Acceptance**: `bash engine/tools/selftest.sh bad.fence` prints `PASS bad.fence` and
  `PASS bad.fence_each_line` with a count two higher than before. `bash engine/tools/selftest.sh state.types`
  and `... fence.kernel` print PASS. `node devx/bin/tl.mjs arch` prints `PASS  size-ratchet` and
  `PASS  uid-orphans`. `node devx/bin/tl.mjs pack check hokej`, `... half_court`, `... robot_soccer`,
  `... arsenal_hockey` stay green and `node devx/bin/tl.mjs hashes diff` shows no move.
- **Red first**: add the two example lines before touching lint: `bash engine/tools/selftest.sh bad.fence` prints
  `FAIL bad.fence_each_line: fence lines reported [...] expected [...]` (the check is built from the example file
  itself: `engine/tools/selftest.d/020-v0v1.sh:9-14`).
- **Depends on**: WP-06-01 for the case rows, WP-06-07 for the hash proof (without it, compare the hashes printed
  by two `tl pack check` runs by hand and say so).
- **Risk and rollback**: a Foreman-made game under `site/` that uses `.randomize()` or an unseeded generator fails
  lint from now on; that is the purpose, and planner 09 should know (section 6). Rollback: revert the kernel files;
  the table split is behavior-free and can stay.
- **Context**: kernel. Rule: "`engine/tools/selftest.sh` stays green; API additions update `engine/kernel/API.md`;
  `engine/JOURNAL.md` is the engine's history".

### WP-06-09 `tl base`: copies are declared, and a stale copy is an error

- **Goal**: every pack that is a copy of a template says so, and a template change that did not reach a pack is
  seen in the fast tier and fixed by one command.
- **Why**: F5. **Size**: M.
- **Files and symbols**: new `devx/lib/base/core.mjs`, new `devx/lib/commands/base.mjs`, new
  `devx/lib/arch/base.mjs` (checker `baseDrift`), `devx/lib/arch/checkers.mjs`, `devx/arch.rules.json`, new
  `devx/test/base.test.mjs`, `engine/packs/hokej/pack.json` and `engine/packs/arsenal_hockey/pack.json` (add
  `"base": "rink_game"`), `engine/packs/README.md` (one paragraph), `CLAUDE.md` (one command line).
- **Approach**:
  1. `status(packDir)`: for each `.gd` of the base, the pack's file is `same` (byte-equal after LF
     normalization), `missing`, `stale` (it differs and its git blob equals an earlier committed version of the
     base's file: the base moved on, the pack did not follow) or `edited` (it differs and never was a version of
     the base's file). Stale detection uses `git hash-object <pack file>` and the blob column of
     `git log --format= --raw --no-abbrev -- <base file>`, for differing files only. Outside a git work tree
     (test fixtures without one) a differing file is `edited` and the output says that stale was not checked.
  2. `tl base status [--pack <name>]`: one line per pack, for example
     `PASS  base:robot_soccer   rink_game: 19 same, 10 edited, 0 stale, 0 missing`; exit 1 on a stale file or an
     undeclared base. `tl base sync [--pack <name> | --all] [--apply]`: a dry run by default; writes the base's
     current bytes over `stale` files only; never touches an `edited` file.
  3. Rule `base-drift` (error): `undeclared:<pack>` when a pack without `base` holds 10 or more `.gd` files
     byte-equal to the files of one template at the same paths; `stale:<pack>:<file>` for each stale copy. The
     note lists each pack's counts.
  4. Declare the base in the two manifests. Lint then counts only their own lines; nothing else changes.
- **Not to do**: do not sync an `edited` file; do not move Arsenal's or robot soccer's edits into the template
  here (WP-06-10 does the words; the game fixes of F5 are the owner's and planner 01's call); do not invent a base
  for duel and shield wall (question 6).
- **Acceptance**: `node --test devx/test/base.test.mjs` reports `fail 0` in its summary (a temp repository:
  template v1 copied to a pack, template v2 committed, the copy reads `stale`, `sync --apply` clears it, an edited
  file is left alone).
  `node devx/bin/tl.mjs base status` prints three PASS lines: hokej `26 same, 0 edited, 0 stale, 3 missing`,
  arsenal_hockey `26 same, 3 edited, 0 stale`, robot_soccer `19 same, 10 edited, 0 stale` (if a file reads stale
  instead of edited, that is a finding: report it before syncing). `node devx/bin/tl.mjs arch` prints
  `PASS  base-drift`. `bash engine/tools/selftest.sh hokej.` and `... rink.` stay green;
  `node devx/bin/tl.mjs hashes diff --pack hokej` and `--pack arsenal_hockey` show no move.
- **Red first**: with the rule added and the manifests untouched, `node devx/bin/tl.mjs arch` prints
  `FAIL  base-drift` naming `engine/packs/hokej/pack.json` and `engine/packs/arsenal_hockey/pack.json`.
- **Depends on**: WP-06-07 for the hash proof.
- **Risk and rollback**: a selftest pattern that matches the old `lint.size` detail of hokej; the acceptance runs
  find it. Rollback: remove the rule and the two manifest keys.
- **Context**: devx (rule: "`tl check --tier fast`") and packs (rule: "every house game passes all verbs
  (`tl check --tier full --only packs`); `engine/packs/README.md`").

### WP-06-10 Rink family: the sport's words are data in the base

- **Goal**: a rink game changes its words in `data/skin.json`; seven of robot soccer's ten edited base files
  return to the base's bytes.
- **Why**: F5. **Size**: M.
- **Files and symbols**: `engine/templates/rink_game/scripts/hud/skin.gd` (take `WORDS`, `say`, the "words" key
  and the bark rows from `engine/packs/robot_soccer/scripts/hud/skin.gd:18-44`, `:85-91`, `:183-188`); the base's
  `front.gd:161-162`, `panel.gd:37`, `pausecard.gd:84,99,101`, `rules.gd:86,115,274-275`, `flow.gd:241`,
  `captions.gd:584`, `cards.gd:64` under `engine/templates/rink_game/scripts/hud/`; new
  `engine/templates/rink_game/tests/bot_words.gd`; `engine/packs/robot_soccer/data/skin.json` ("words", at `:33`);
  seven files of `engine/packs/robot_soccer/scripts/hud/` (`captions.gd`, `flow.gd`, `front.gd`, `panel.gd`,
  `pausecard.gd`, `rules.gd`, `skin.gd`); `engine/packs/robot_soccer/pack.json` (list the new test); the copies
  in hokej and arsenal_hockey through `tl base sync`.
- **Approach**:
  1. In the base, every hard-coded hockey word on screen goes through `GameSkin.say(...)`: the strings on the
     lines above and the values of the `LABEL` table (wrap the lookup, not the table). With no "words" in the
     skin `say` returns its input, so hokej and Arsenal hockey draw the same text as before.
  2. Robot soccer's "words" must turn each base string into the text its own files draw today: PUCK to BALL,
     PERIOD to ROUND, FACEOFF to KICKOFF, SHOOT to KICK, CROSS-CHECK to SHOVE, CHECK to BUMP, POKE to TACKLE, DEKE
     to FEINT, SPRINT to BOOST, SKATE to DRIVE. `say` matches whole words, longest key first, and keeps the case.
     Read the table the pack has today first: it already serves the commentary and bark banks.
  3. `tests/bot_words.gd` (base) asserts `say` on each of those strings, once with robot soccer's table and once
     with none; robot soccer lists it in its manifest, so the gate runs it.
  4. Replace the seven robot soccer files with the base's bytes, then
     `node devx/bin/tl.mjs base sync --all --apply` brings hokej and Arsenal hockey to the new base (their copies
     read `stale` the moment the base changes; that is the designed flow).
  5. Robot soccer's logic edits stay: `hud.gd` (the golden-goal line), `cards.gd` (the clock's take; its one word
     line goes through `say`), `main.gd`.
- **Not to do**: no change to the cartridge, the core, the camera or any game rule; no new kernel API; do not
  upstream Arsenal's `match_view.gd` and `rink_toys.gd` edits (the lanes asked the owner:
  `docs/shifts/2026-11-29-night/VERDICT.md:108`).
- **Acceptance**: `node devx/bin/tl.mjs pack check robot_soccer` is green including `bot:bot_words`;
  `node devx/bin/tl.mjs pack check hokej` and `... arsenal_hockey` are green;
  `node devx/bin/tl.mjs hashes diff --pack hokej`, `--pack arsenal_hockey`, `--pack robot_soccer` show no move
  besides the one new row; `node devx/bin/tl.mjs base status` reads robot_soccer `edited` 4 or fewer and 0 stale
  everywhere; `bash engine/tools/selftest.sh rink.` and `... hokej.` stay green (blocks 830, 851, 852, 868).
- **Red first**: `bot_words.gd` added to the base before the change fails (the base has no `say`).
- **Depends on**: WP-06-07, WP-06-09.
- **Risk and rollback**: on-screen text is not in any hash; `bot_words.gd` and the four selftest blocks are the
  net, and a windowed look at robot soccer's front card is worth two minutes of the Director's time. Rollback:
  restore the seven files and the base from git.
- **Context**: cores (`engine/templates/**`; rule: "`engine/tools/selftest.sh rink` stays green") and packs.

### WP-06-11 Two static rules that hold laws the code already keeps

- **Goal**: the fast tier fails when kernel-side code reaches for the global generator or the viewport's physics
  space, or when production code loads a test case.
- **Why**: F7, F10, G3, G4, G6. **Size**: S.
- **Files and symbols**: new `devx/lib/arch/determinism.mjs` (checkers `determinismSources`, `caseWall`),
  `devx/lib/arch/checkers.mjs`, `devx/arch.rules.json`, `devx/test/arch.test.mjs`.
- **Approach**: both read GDScript through `stripGd` (`devx/lib/arch/util.mjs:46-70`).
  1. `determinism-sources`, over `engine/kernel` (not `examples/`), `engine/cores`, `engine/templates`,
     `engine/kits`, `engine/rigs`, `engine/style`, `engine/ui`, `engine/boot`: (a) no `randf(`, `randi(`,
     `randf_range(`, `randi_range(`, `randfn(`, `randomize(` without a receiver, no `.shuffle(`, no
     `.pick_random(`; (b) in production files of `engine/kernel/api`, `world`, `feel`, `standin`, `dungeon`: no
     `get_world_3d().direct_space_state` and no `get_world_3d().space`, except
     `engine/kernel/api/tl_context.gd`; (c) a file with `RandomNumberGenerator.new(` and no assignment to `.seed`
     or `.state`. Expected findings today: 0 for (a) and (b). For (c) I did not read past line 14 of
     `engine/ui/editor/map_landscape.gd:11`; if the rule flags a file that does seed in another way, narrow the
     rule, do not grandfather.
  2. `case-wall`: a production `.gd` under `engine/kernel`, `engine/boot`, `engine/ui`, `engine/cores`,
     `engine/kits`, `engine/rigs`, `engine/style` may not `load` or `preload` a file named `*_case.gd`,
     `*_probe.gd`, `*_oracle.gd`, `*_test.gd`, `bugfix_*.gd`, `selftest*.gd` or under `fixtures/`. A file with such
     a name is itself a case and is exempt. Expected findings today: 0.
- **Not to do**: no baseline entries; if a finding is real, fix the code in a follow-up and report it.
- **Acceptance**: `node --test devx/test/arch.test.mjs` reports `fail 0` in its summary (one positive and one
  negative fixture per sub-rule). `node devx/bin/tl.mjs arch` prints `PASS  determinism-sources` and
  `PASS  case-wall`.
- **Red first**: the fixture tests fail before the checkers exist ("unknown checker").
- **Depends on**: WP-06-08 (the two kernel fallbacks must be seeded, or (c) flags them: then land -08 first).
- **Risk and rollback**: a false alarm blocks every lane's fast tier, so run the rule on `main` before it lands.
  Rollback: remove the two rule lines.
- **Context**: devx. Rule: "`tl check --tier fast`".

### WP-06-12 An API member needs a user: the `api-use` ratchet

- **Goal**: adding a public member that nothing uses fails the fast tier; the unused list can only shrink.
- **Why**: F9. **Size**: S.
- **Files and symbols**: new `devx/lib/arch/apiuse.mjs` (checker `apiUse`), `devx/lib/arch/checkers.mjs`,
  `devx/arch.rules.json`, `devx/arch.baseline.json` (`grandfathered["api-use"]`), `devx/lib/commands/arch.mjs`
  (flag `--api-use`), `devx/test/arch.test.mjs`.
- **Approach**: read the members from `docs/generated/API-V1.json`. Build once the set of `.name` tokens and of
  `Class.name` tokens from every engine `.gd` outside `engine/kernel/api`, `engine/kits`, `engine/rigs`,
  `engine/style` (comments and strings blanked). A member with no token is a finding keyed `Class.member`.
  Today's findings go into the baseline with `tl arch --update-baseline` (my scratch count was 267; the checker's
  own count is the one to commit and to quote). `tl arch --api-use` prints, per class: members, used by pack-side
  code (packs, seeds, templates, examples, cores), used anywhere.
- **Not to do**: no generated file (a "fresh" rule would turn red on every pack edit); remove nothing from the API.
- **Acceptance**: `node devx/bin/tl.mjs arch` prints `PASS  api-use` with the grandfathered count;
  `node devx/bin/tl.mjs arch --api-use` prints 51 class lines; a fixture test shows a new unused member is a
  finding whose message names it and says "add a use: an example, a seed or a selftest case".
- **Red first**: the fixture test fails before the checker exists.
- **Depends on**: nothing. Land after the other rule packages to keep `checkers.mjs` edits serial.
- **Risk and rollback**: a name match is generous (a common name such as `update` counts as used); the ratchet
  only catches members with a fresh name, which is still most additions. Rollback: remove the rule line.
- **Context**: devx. Rule: "`tl check --tier fast`".

### WP-06-13 One launch helper for the suite; the blocks that ignore script errors use it

- **Goal**: the launch, guard and verdict logic of a script-driven case exists once; a new block cannot hand-roll
  it; the blocks that discard `SCRIPT ERROR` lines stop doing so.
- **Why**: F2, F3. **Size**: M.
- **Files and symbols**: `engine/tools/selftest.sh` (new `godot_run`, `marker_verdicts`; `TL_GODOT` resolved and
  exported once), `engine/tools/selftest.d/README.md`, new `engine/kernel/examples/bad_helper_case/err_case.gd`
  (a fixture script: prints `HELPER a ok` after a provoked script error), new cases in
  `engine/tools/selftest.d/356-gate-helper.sh`, new `devx/lib/arch/selftests.mjs` (checker `selftestLaunches`),
  `devx/arch.rules.json`, `devx/arch.baseline.json`, and the blocks of step 4.
- **Approach**:
  1. `godot_run <log> [--window] <engine args...>`: starts `$TL_GODOT` once for the engine folder, headless at
     `--fixed-fps 60` unless `--window`, with `MSYS_NO_PATHCONV=1`, the whole output with CR removed in `<log>`.
     Returns the engine's exit code, or 124 when the one wall-clock guard (`TL_SELFTEST_GUARD_S`, default 900, the
     largest value in use today) ended it.
  2. `marker_verdicts <log> <rc> <PREFIX> [--done "<line>"] [--allow-error <ERE>] <case>=<marker> ...`: one
     verdict per case, in this order: "stopped by the wall-clock guard after N s" (rc 124); "stopped run (exit
     rc, no <done line>)"; "script error: <first SCRIPT ERROR line>" unless it matches `--allow-error`; the
     marker's own line unless it reads `<PREFIX> <marker> ok`; "no <PREFIX> <marker> line". Else PASS with the
     rest of the line as the note.
  3. The runner resolves `TL_GODOT` once (the variable, else `.tl/local.json` `godot`, else the machine default
     that `engine/tools/tl.sh:22` already holds) and exports it, so the 132 literals in blocks become dead defaults.
  4. Read each of these 24 blocks: `140-p13`, `150-p12`, `270-life`, `280-walk`, `290-ground`,
     `340-bugfix-runner`, `350-bugfix-gate`, `420-walker-body`, `450-walker-body2`, `500-editor-joblot`,
     `510-blend-footprint`, `511-blend-shoulder`, `512-blend-pigment`, `513-blend-car-origin`, `560-style-switch`,
     `800-rink-core`, `801-scripted-window`, `802-dungeon-quit`, `803-rink-refused`, `814-rink-bot-abilities`,
     `830-hokej-hud`, `845-budget-class`, `865-rink-pickups`, `867-rink-voice-none`. Where an engine start's
     verdict ignores `SCRIPT ERROR` lines (confirmed for `270-life.sh:43-45` and `845-budget-class.sh:12-15`),
     route it through the helper, with `--allow-error` only for an error the case provokes on purpose. Where my
     heuristic was wrong (the block scans in another way or only uses `check`), leave it and say so. Case names do
     not change.
  5. Rule `selftest-launches`: a block that holds the Godot path literal or the text `--script res://` outside
     `godot_run` is a finding keyed by its file; today's blocks are grandfathered in the baseline, so a new block
     with a hand-rolled launch fails and the count only goes down.
  6. The gate's clock reread (WP-06-05) also treats a FAIL line that says "stopped by the wall-clock guard" as
     clock-only: add that text to the markers of `devx/lib/gate/flaky.mjs`.
- **Not to do**: do not convert the other 108 blocks this week; do not loosen a verdict; do not mute a script error
  that the conversion uncovers: report it with its block and line.
- **Acceptance**: `bash engine/tools/selftest.sh gate.helper` prints `PASS gate.helper_script_error`,
  `PASS gate.helper_stopped`, `PASS gate.helper_guard`. `bash engine/tools/selftest.sh --blocks=<each converted
  block>` ends with the same case names as the list and `PASS selftest.manifest`. `node devx/bin/tl.mjs arch`
  prints `PASS  selftest-launches` with the grandfathered count (132 minus the converted blocks).
- **Red first**: the fixture script through the old pattern (`grep '^HELPER'` on the output) passes although a
  script error was printed; `gate.helper_script_error` asserts that `marker_verdicts` fails it.
- **Depends on**: WP-06-01, WP-06-05.
- **Risk and rollback**: stricter verdicts can turn existing cases red; each is a finding, and the package may end
  with reds that are reported instead of fixed. Rollback: per block.
- **Context**: engine-tools. Rule: "usage headers agree with verbs.json (`tl arch` verbs-contract);
  `tl check --tier full`".

### WP-06-14 A tracked job fixture: `item.selftest`, `ui.selftest` and two devx tests run anywhere

- **Goal**: no step of the full gate and no devx test depends on gitignored `site/` output.
- **Why**: F8. **Size**: M. Touches files of areas 08 and 10 (section 6); run it only with their order agreed.
- **Files and symbols**: new `engine/ui/fixtures/marble_job/` (`job.jsonl`, `state.json`, `children.jsonl`,
  `promoted/game.marble_run_three_marbles/`, six placeholder pictures under the names the log gives) and
  `engine/ui/fixtures/marble_job_1/job.jsonl`; `engine/ui/selftest.gd:34-37`; `engine/tools/item.sh:108-110`;
  `engine/tools/ui.sh:106`; `devx/lib/gate/steps/selftests.mjs` (`marbleJob` at `:13-16`, the check at `:22`);
  `devx/test/ledger.test.mjs:95-110`; `devx/test/gate-honesty.test.mjs:116`; `devx/lib/trees/core.mjs`
  (`PREP_INPUTS`: drop the two `site/` entries).
- **Approach**: copy the parts the readers use (about 130 KB; the 7.3 MB of pictures become 1 by 1 pixel files
  because the selftest checks only that they exist, `engine/ui/selftest.gd:59-62`). Every reader takes the fixture,
  always; the `site/` path is removed, so there is one input in every checkout. Before staging, search the copied
  files for secrets (`sk-`, `api_key`, `"token":"`); a hit stops the package and goes to the owner. Run both
  selftests in a prepared worktree and in the main checkout and compare the counts with the last green ones (91
  and 219).
- **Not to do**: do not edit what the selftests assert; do not keep two sources; do not track the real pictures.
- **Acceptance**: in a worktree, `node devx/bin/tl.mjs check --tier full --only item.selftest,ui.selftest` prints
  `PASS  item.selftest ... [91/91]` and `PASS  ui.selftest ... [219/219]`; `node --test devx/test/ledger.test.mjs`
  reports 0 skipped.
- **Red first**: the same gate command in a worktree today prints `NOT RUN  item.selftest` and
  `NOT RUN  ui.selftest` ("needs site/marble-run-three-marbles-20261110-2").
- **Depends on**: WP-06-02 (prep still brings the rink binaries and the Foreman build).
- **Risk and rollback**: `ui.sh selftest` once hung for 10 minutes in a worktree with `foreman/dist` and no job
  (`devx/lib/gate/steps/selftests.mjs:9-12`); the cause is unknown and may not be the missing job. If it hangs
  with the fixture, stop, keep the step NOT RUN in worktrees, and report. Rollback: restore the three readers.
- **Context**: ui (rule: "`engine/tools/ui.sh selftest`; reads job directories as `contracts/JOB.md` defines
  them"), engine-tools, devx.

### WP-06-15 Shards and packs in parallel under the machine's Godot budget (only with a yes to question 1)

- **Goal**: the full gate's wall time falls to roughly a third for its two long steps without breaking the
  owner's CPU rule.
- **Why**: F1. **Size**: M.
- **Files and symbols**: new `devx/lib/slots.mjs`, `devx/lib/ctx.mjs` (new `bashAsync`, next to `bash` at
  `:47-51`), `devx/lib/gate/steps/kernel.mjs`, `devx/lib/gate/steps/packs.mjs`, tests.
- **Approach**: `TL_GATE_PAR`, default 1, at most 3 ("Never more than 3 per lane",
  `docs/shifts/2026-11-29-night/tools/slot.sh`). `slots.mjs` speaks that script's protocol so the gate and the
  shifts share one pool: a slot is a folder `s<i>` with `pid` and `who` under the main checkout's `.tl/slots`
  (found through `commonGitDir`, `devx/lib/trees/core.mjs:17`), 5 slots, a start only under 50 % CPU, a dead
  holder's slot is taken back. Kernel shards and packs (one pack per worker) take one slot each. The windowed
  shard never overlaps another window (the tools' own lock). `perf` stays alone and last
  (`docs/PERF.md:176`). The clock reread of WP-06-05 and the clock rerun of WP-06-06 run after the parallel part,
  alone.
- **Not to do**: no parallel run without a slot; no change to the default of 1 without the owner's word.
- **Acceptance**: tests with fake workers: never more than `TL_GATE_PAR` at once; a slot is freed on a failure; a
  dead holder is reaped. `TL_GATE_PAR=3 node devx/bin/tl.mjs check --tier full --only kernel.selftest` gives the
  same found count as the serial run.
- **Red first**: not applicable (a speed feature); the proof is the equal count.
- **Depends on**: WP-06-05, WP-06-06, and question 1.
- **Risk and rollback**: clock checks inside a parallel shard read higher; the reread alone absorbs that, at the
  price of more rereads. Rollback: `TL_GATE_PAR=1`.
- **Context**: devx. Rule: "`tl check --tier fast`; `perf/` measures under load and starts only processes it ends".

## 5. Day-by-day schedule

Two builders (A and B) at once is the most this plan asks for, so that ten plans can share the owner's cap of 5
agents (`docs/shifts/STATE.md:395`). "Serial" means the second package starts from a tree that holds the first.

| Day | Builder A | Builder B | End-of-day check |
|---|---|---|---|
| 1 | WP-06-01 (suite: blocks, shards, case list) | WP-06-02 (trees prep), then WP-06-03 (ladder, tests-reachable), then WP-06-04 (clock classifier). Serial in one worktree: -03 and -04 are small devx edits. | `tl check --tier fast` green on the merged tree; the four shards each print `PASS selftest.manifest`; `tl ladder --list` counts as in WP-06-03. |
| 2 | WP-06-05 (gate runs shards; needs -01 and -04 merged) | WP-06-06 (packs: units, clock rerun, `tl pack check`; needs -04) | `tl check --tier full --only kernel.selftest` reaches a verdict with no cut; `tl pack check parkour` green. |
| 3 | WP-06-07 (hash ledger; needs -06; its two recordings run in the background) | WP-06-08 (fence, kernel fallbacks, hash warning; needs -01) | `tl hashes diff` clean; `bash engine/tools/selftest.sh bad.fence` green; fast tier green. |
| | **Cut line.** If only three days happen, the week ships: a full gate that completes, a committed case list, clock checks that read NOT RUN on a busy machine, a hash ledger, `tl pack check`, `tl ladder` on every game, `tl trees prep`, the fence's doors shut. | | |
| 4 | WP-06-09 (`tl base`, declare bases), then WP-06-10 (rink words; serial after -09) | WP-06-11 (two arch rules; after -08 is merged), then WP-06-12 (api-use). Serial: both edit `devx/lib/arch/checkers.mjs` and `devx/arch.rules.json`. | `tl base status` 0 undeclared, 0 stale; `tl arch` green with the new rules; `tl hashes diff` clean for the three rink games. |
| 5 | WP-06-13 (launch helper, 24 blocks) | WP-06-14 (tracked job fixture), if areas 08 and 10 agreed the order; else B takes the first reds of Day 6 | the converted blocks keep their case names; in a worktree `item.selftest` and `ui.selftest` are judged. |
| 6 | Buffer. WP-06-15 if question 1 was answered yes. Otherwise: reds found by -01, -07 and -13 (hidden block dependencies, unstable hashes, uncovered script errors), each rerun alone and either fixed in the owning context or named for it. | Case-list rows and ledger rows for what the other nine areas landed this week (see section 6). | every red has a name, a file and an owner. |
| 7 | Integration on one tree: merge order -01, -02, -03, -04, -05, -06, -07, -08, -09, -10, -11, -12, -13, -14, (-15). Then, on a quiet machine: `tl arch --index` if any API changed elsewhere, the four shards with `--write-manifest` for new blocks, `tl hashes diff` and an accept per reasoned move, then `node devx/bin/tl.mjs check --tier full`. | Handoff, returned as text for the Director to save: T1 to T6 before and after with the commands; every red by name; every accepted hash move with its reason; the `unstable` list; the blocks tagged `# window: yes`; hidden dependencies found; the audit of the 24 blocks; open questions. Update the two rituals this plan retires in `.claude/spark/config.md:28-31` and `:39-42`, and `docs/GATE-HONESTY.md` ("What this does not catch", the audit table). | The gate line: no step cut by a cap, `units_found == units_completed`, `not_run` empty or naming only `perf` or a clock check on a busy machine. |

Parallel or serial: on Day 1 A and B touch disjoint files. On Day 2 A owns `kernel.mjs` and `godot-step.mjs`, B
owns `packs.mjs`. WP-06-06 and WP-06-07 both edit `packs.mjs` and are serial. WP-06-01 and WP-06-13 both edit
`selftest.sh` and are serial. The five packages that add arch rules (-03, -09, -11, -12, -13) each add one import
and one rule line; they land on different days to keep those merges trivial.

## 6. Cross-area dependencies and collisions

What this plan changes for everyone, from the day it lands:
- **A new or changed selftest block needs its rows in the case list** (from WP-06-01, Day 1):
  `bash engine/tools/selftest.sh --blocks=<file> --write-manifest`. Without them the unfiltered suite fails
  `selftest.manifest.unlisted`. Areas 02, 03, 04, 07, 08 and 10 add blocks routinely.
- **A moved hash fails `packs` until it is accepted** (from WP-06-07, Day 3):
  `node devx/bin/tl.mjs hashes accept --pack <name>` after reading why it moved. Areas 01, 03, 04, 05 and 07 will
  move hashes on purpose this week. Each lane accepts its own game; kernel lanes accept what they moved, with the
  reason in the commit.
- **A bot removed from a manifest is a count drop** (from WP-06-06, Day 2): `--expect-drop packs`.
- **A new public API member needs a user** (from WP-06-12, Day 4), or `tl arch` fails `api-use`.
- **`tl pack check <name>`** exists from Day 2 for every game lane; `tl ladder` works on all ten games from Day 1.

What this plan needs from other areas:
- **07 performance**: hockey's frame p50 with margin under 1.0 ms on a quiet machine (0.989 to 1.059 today), or a
  finding that it cannot be had (then question 3). Also: `engine/kernel/host/host.gd:191` takes extra idle runs
  only for the p99 budget; the p50 budgets are judged on two runs. I ask 07 to extend that loop to the p50
  budgets. If plan 07 does not touch `engine/kernel/host/invariants.gd` or `host.gd:177-196`, it is a 2-hour
  addition to WP-06-06's builder on Day 6; two areas must not edit those lines in the same week. The export's
  test code (F10) is 07's to weigh.
- **05 bot-ai**: the duel pilot's double-reaction bug that shield wall's copy already fixed
  (`docs/shifts/2026-11-29-night/VERDICT.md:93`); the hockey-shaped columns of `tl ladder`
  (`devx/lib/commands/ladder.mjs:52-53`); what a ladder must satisfy to be gated (no win-or-lose test enters the
  gate before 20 of 20 seeds: `.claude/spark/config.md:33-34`). WP-06-03 edits `ladder.mjs:35-41` only; if 05
  edits the same file, 06 goes first on Day 1.
- **01 game-design**: whether Arsenal's edits of base files (the drawn open-ice poke, the smaller boost marker)
  move to `engine/templates/rink_game` for every rink game (`VERDICT.md:108`). After WP-06-09, an edit to a base
  file belongs in the template, followed by `tl base sync --all --apply`; an edit in one pack's copy shows as
  `edited` in `tl base status`.
- **09 foreman-pipeline**: the fence gets two rows (WP-06-08); a Foreman-made game that calls `.randomize()` or
  never seeds a generator now fails lint, and the builder prompt may want a sentence on it. `tl trees prep` runs
  `npm ci` and `npm run build` in a tree's `foreman/`. The `foreman.test` step counts 6 skipped tests as
  completed (`docs/shifts/2026-11-22-night/VERDICT.md:187`): 09's to judge (question 5).
- **08 world-sandbox** and **10 designer-ux**: WP-06-14 changes the input path in `engine/tools/item.sh:108-110`
  and `engine/ui/selftest.gd:34-37` and nothing else in those files. WP-06-01 adds one line to `win_lock` in
  `engine/tools/world.sh` and `engine/tools/view.sh`. `engine/kernel/world/build` (122 files, 32,602 lines, four
  files at 596 to 600 lines) is not touched by this plan.

Files likely to be touched by more than one plan: `devx/arch.rules.json`, `devx/arch.baseline.json`,
`devx/lib/arch/checkers.mjs`, `docs/GATE-HONESTY.md`, `CLAUDE.md`, `engine/tools/selftest.sh`,
`engine/kernel/API.md`, `engine/packs/*/pack.json`, the rink HUD files in three packs and the template.
Ordering I need: WP-06-01 and WP-06-05 before any other area's full-gate run of Day 7; the first ledger (Day 3)
before other areas' kernel changes merge, or their moves are folded into the first recording unseen; WP-06-09 and
WP-06-10 (Day 4) before any other area edits a rink HUD file in a pack.

## 7. Owner decisions needed

1. **May the gate run kernel shards and packs in parallel, at most 3 at once, under the slot budget?** The Director
   said on 11 Nov: "Running gate steps in parallel: not tonight. The steps are independent now, but the `perf`
   step needs a quiet machine and the round is about trusting figures" (`docs/reports/P1-MEASURE.md:195-196`).
   Since then the suite grew tenfold and the owner set a CPU rule. Recommendation: yes, with `perf` alone and last
   and clock checks reread alone. Without an answer: shards run one after the other (WP-06-05); the gate
   completes; the full tier takes roughly 90 minutes (house estimate: 38 to 46 for the kernel suite, about 30 for
   257 pack runs, the rest from the 21 Nov rows).
2. **`contracts/PACK.md:205` says each ladder cell is listed in `tests` and the gate runs one seed of each; six
   games do not follow it (146 cells).** Enforce it, or amend it? Recommendation: amend. Cells are found by file
   name on disk; `tests` holds the must-pass bots; the gate runs two cells per game (easiest and hardest level,
   newcomer hand) for liveness and checks the rest statically. Without an answer: `tl ladder` reads the disk
   (WP-06-03), the rule reports the 146 as a note, the gate runs only listed cells as today.
3. **Hockey and the one-of-many budget.** The ruling of 11 Nov keeps 1.0 ms and expects a manifest field for a
   physics-heavy game "when that field exists" (`docs/reports/P1-MEASURE.md:192-193`). Recommendation: let 07
   measure first; if hockey cannot reach 0.85 ms on a quiet machine, add the field (a contract change, the
   Director's). Without an answer: the check stays a real FAIL on a quiet machine whenever it reads over 1.0, and
   NOT RUN on a busy one.
4. **Should `canon()` learn `Vector2i`, `Vector3i`, `Color`, `Quaternion`, `Basis`, `Transform3D`?** It would move
   the hash of every game that returns one in `_pack_state()`. Recommendation: decide after WP-06-08's warning
   names the affected games; if none of the ten is affected, extend it at once. Related: declare the ledger's
   `tl.hashes/1` in a contract page (it lives under `devx/`, which rule `schema-versions` does not scan).
   Without an answer: warning only.
5. **Is a skipped test a pass?** `devx.test` and `foreman.test` count a skip as completed
   (`devx/lib/gate/counts.mjs:20`). Recommendation: after WP-06-14 removes the two legitimate skips, a skip in
   `devx.test` makes the step NOT RUN; `foreman.test` is planner 09's call. Without an answer: unchanged.
6. **Where does shared game code live next?** Two candidates after this week's drift data: a `fight_game` base for
   duel and shield wall (8 files share 52 to 96 % of their code lines), and the rink HUD as a core part
   (`ctx.cores.part("rink", "hud")`) in place of 26 copied files per game. Recommendation: keep base copies for
   December with `tl base`, extract the fight base next week (L, one builder, the ledger as its proof), and decide
   on the core part only if `tl base status` still shows drift after two weeks. Nothing this week waits on it.
7. **The 600-line rule.** 11 files sit at exactly 600 lines and code is packed to fit (F10). Recommendation: leave
   the rule alone this week; if the owner wants relief, count code lines only in the arch ratchet (comments and
   blank lines free), not in the pack lint, which is contract text. Nothing waits on it.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing was run.** No Godot, no selftest, no gate tier. Case counts, timings and reds come from the main
  checkout's gate history and from shift verdicts. I did not read the gate histories of the worktrees under
  `.claude/worktrees/` (other sessions' work), so "no full run after 21 Nov" is true of the main checkout only;
  the shift reports say the same of the integration trees.
- **Durations are house estimates** wherever marked. The per-case figure moved from 2.8 s (quiet) to 23.4 s (load
  15.78) in the same week; a shard cap can still trip under heavy load.
- **Hidden dependencies between blocks** are unknown until the shards run (WP-06-01, step 10). My list of
  windowed blocks is a floor found by reading text.
- **Whether every manifest bot hashes the same in two processes** is unknown: only the first bot of each pack is
  replayed today. WP-06-07 may open a list of unstable hashes; each is a determinism defect in a game or in the
  kernel, and its repair belongs to the game's lane.
- **The unseeded-generator claim** rests on the Godot 4 class reference (the default seed is pseudo-random), not on
  a run of 4.7.2. WP-06-08's rule is right either way; only the severity of F7 depends on it.
- **The count of 24 blocks that ignore script errors** is a text heuristic; two were read. The count of unused API
  members (376 and 267) is a name match and is generous. The share of test code in the kernel is by file name.
- **The cause of the `ui.sh selftest` hang** in a worktree is unknown (WP-06-14).
- **Not read**: the internals of `engine/kernel/world/build` (122 files), `engine/kernel/proc`,
  `engine/kernel/share/item.gd` beyond its imports, the C++ under `engine/cores/rink/native` (I read `PATCHES.md`
  and the head of `engine/tools/rink.sh` only), the Foreman's tests, the game logic of the ten packs beyond the
  files compared for copies, `engine/ui` beyond its selftest's inputs. Findings about those areas would be guesses
  and are not in this plan.
- **A physics query that can be order-dependent**: `engine/kernel/api/tl_biped.gd:307` asks for at most 8
  overlaps and looks for a ball among them; with more than 8 colliders at a skater's feet the answer could depend
  on the engine's order. Low odds, not verified, no package: named so that it is not rediscovered as a mystery.
- **Rollback of the whole plan** is cheap by design: every package before the cut line adds a file or changes a
  tool; none changes what a game does. The only packages that touch game or kernel behavior are WP-06-08 (two
  fallbacks, lint rows) and WP-06-10 (words), and both are proven by an unchanged ledger.
