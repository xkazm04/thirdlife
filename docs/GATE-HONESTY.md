# Gate honesty: a gate that cannot pass by stopping

The jam's last day (HOKEJ, 15 Nov 2026) had two tool faults, both the Director's:

1. A landing was reported green on **214 of 373 tests**: a watcher stopped the test run when the disk fell under a floor, and the
   script counted what had passed.
2. A cleanup of 28 worktrees followed **directory junctions** inside them into the main checkout and emptied a 130 MB licensed
   plugin folder there.

This page is the audit of `tl check` against the first fault, and the rule for removing a worktree against the second.

## The law

- A step that has a count reports **found** (units its run found: tests, cases, rules, checks) and **completed** (units carried
  to a verdict). The engine (`devx/lib/gate/engine.mjs`) **fails** the step on `found == 0` or `completed != found`, whatever
  `ok` the step claims.
- A run **cut short** (our timeout, anyone's kill, a script without its own trailer line, a test run without its summary) is
  never a PASS. Our own timeout is a FAIL that says "timed out"; a kill from outside is **could not run**.
- **Could not run** (`notRun: true`: no Godot, no `foreman/node_modules`, no input, the machine too busy to judge, killed from
  outside) is never a pass. The gate exits **2** when nothing failed and something could not run; exit 1 when anything failed.
- **Clock-only** means only the clock failed (`devx/lib/gate/flaky.mjs`, `clockOnlyReport`): the case's report parses as
  JSON and either its outcome is `failed`, every failed check is one of the four frame-time checks (`invariants.frame_budget`,
  `invariants.many_budget`, `invariants.solo_budget`, `invariants.solo_frame_budget`) and every error is of kind `budget`; or
  it is `not_run` with a `starved:` error; or its watchdog is a `tick_timeout` without `cpu_ms`. A clock check beside any
  other failure is real and never retried; a `tick_timeout` that carries `cpu_ms` is the pack's runaway (RUNNER.md); a report
  that is missing or does not parse is real. A clock-only failure is retried once, never more.
- Zero steps selected is a FAIL ("found 0 steps"), except under `--changed` when nothing changed that any step claims: then there
  is nothing to check and the note line says so.
- A counted step that **found fewer** units than its last green run of the same tier is a **FAIL** ("found 165, last green run
  found 169 (-4)"), whatever `ok` it claims, unless the run declares it: `tl check --expect-drop <step>[,..]` (a step not
  selected is a usage error, exit 2). The baseline is the latest row of `.tl/gate-history.jsonl` of that tier in which the step
  passed with a count; a failed or not-run row never sets it, a row without the step (`--only`, `--changed`) is skipped, a step
  that could not run is never compared. The row of a declared run carries `expected_drop`, so its count is the next baseline.
  Every passing counted step shows its delta (`(+0 vs last green)`, `(-4 vs last green, expected)`, `(no earlier count)`).
- The disk floor **says, never stops**: `tl doctor` and the first line of `tl check` print free space on the repo's drive and
  `WARN` under the floor (20 GB, `TL_DISK_FLOOR_GB` overrides). Nothing is killed or skipped for it.

The JSON line of `tl check` carries, besides `steps`: `steps_found`, `steps_completed`, `units_found`, `units_completed`,
`not_run` (the ids; omitted when none), `count_drops` (`[{id, was, now}]`; omitted when none), `expected_drop` (the declared
ids; omitted when none), `disk_free_gb`, `disk_floor_gb`, `disk_low` (only when low). Each step in `steps` carries
`found` and `completed` when it counts, `not_run: true` when it could not run. The PASS/FAIL line shows `[completed/found]`.

## The step contract

```
run(ctx) -> { ok: boolean, detail?: string, clockOnly?: boolean, found?: int, completed?: int, notRun?: boolean }
```
A step that runs units MUST return `found` and `completed`. A step that cannot run here returns `{ ok: false, notRun: true,
detail: "<what is missing>" }`. A step never returns `ok: true` for something it did not judge.

## The audit: every step

| step | tier | how it counts (after the cure) | the false-pass path found (before) | the cure | test (devx/test/gate-honesty.test.mjs) |
|---|---|---|---|---|---|
| (the gate itself) | both | steps selected vs steps that returned | zero steps selected passed (exit 0); a step's `ok:true` stood whatever it ran | zero selected = FAIL (except `--changed` with nothing to check); engine judges found/completed | "a step that says ok but completed fewer...", "found zero units", "zero steps selected", "JSON line carries found and completed" |
| (count drops) | both | each counted step's found against its last green run of the tier (`devx/lib/gate/drops.mjs`) | a run that FOUND fewer (a test file the walk misses, a suite that stops registering) passed: counts were recorded and never read back | an undeclared drop = FAIL; `--expect-drop` declares it and is recorded; `--trend` shows `last found` / `green found` and `DROP` | `devx/test/count-drop.test.mjs` |
| `arch` | both | rules evaluated (in process) | none: in-process, cannot stop part-way and still return | reports found/completed | (engine tests) |
| `assets` | both | checks evaluated (in process) | none | reports found/completed | (engine tests) |
| `cards` | both | checks evaluated (in process) | none (an empty check list read `steps[0].detail` and threw: a FAIL, not a pass) | reports found/completed; empty list says "no checks" and fails on found 0 | (engine tests) |
| `devx.test` | both | node --test summary: `tests` found, pass+fail+skipped+todo completed (cancelled is not completed) | **zero test files passed** ("no devx tests yet"); exit 0 without a summary passed; the timeout said only `NaN pass, NaN fail` | zero files = FAIL; no summary = cut short = FAIL; our timeout = FAIL "timed out"; an outside kill = could not run; whole output kept in `.tl/last/devx.test.log` on a failure | "devx.test: zero test files", "a run stopped before its summary", "our timeout ... a kill from outside" |
| `foreman.typecheck` | both | none (tsc has no units) | missing `foreman/node_modules` was a FAIL as if the code were wrong | missing deps = could not run (exit 2); timeout = FAIL; outside kill = could not run | "foreman steps without foreman/node_modules could not run" |
| `foreman.test` | full | node --test summary, as devx.test | exit 0 counted as pass with `? pass`; the one failure in six under load **named no test** (the old pattern took every ✖ line, parents and the "failing tests:" header included, and dropped the place) | counts as devx.test; names each failing test **with its file and line** from the spec reporter's "failing tests:" block; the **whole output is kept on every run** in `.tl/last/foreman.test.log`; a timeout says so | "foreman.test: a failure names the failing test with its file and line, and the whole output is kept" |
| `kernel.selftest` | full | the suite in `TL_SELFTEST_SHARDS` shards (default 4; `TL_SELFTEST_PAR` at once, at most 3): the sum of each shard's own trailer `selftest: N passed, M failed (shard i/n;` = found; PASS/FAIL case lines seen = completed; each shard also checks its cases against `engine/tools/selftest.manifest.tsv` (`selftest.manifest`) | the whole suite outran its one 1,800 s cap (every full run from 20 Nov to 2 Dec) and exit 0 passed **without the trailer** | a shard without its trailer or past its cap (the larger of 30 minutes and 8 times its recorded seconds) = FAIL naming the shard; a shard killed from outside = could not run; when every failed case is clock-only, each is rerun alone (`--block=<its block> <case>`): green = `flaky-retry-passed`, clock-only again on a busy machine = could not run, on a quiet one = FAIL; any other failure = FAIL, no rerun; the step never asks the engine for a whole-suite retry; output in `.tl/gate-kernel/shard-<i>.log` | `devx/test/kernel-shards.test.mjs` (11 tests), "shell selftest: exit 0 with PASS lines but no trailer" |
| `seeds` | full | `seeds.sh` trailer `seeds: N passed, M failed` (24 today) | as kernel.selftest | as kernel.selftest; proven on the real script: `PASS seeds [24/24]` | same two tests |
| `kit.selftest` | full | `selftest.gd` trailer `[selftest] N passed, M failed: RESULT ...` | it counted `\bPASS\b` anywhere, so **"RESULT PASS" on a run of zero cases passed** | counts `^PASS ` case lines against the trailer; found 0 = FAIL | "kit.selftest: 'RESULT PASS' on a run of zero cases is not a PASS" |
| `item.selftest` | full | `item.sh` trailer `item selftest: N passed, M failed` | **passed as "SKIPPED, not judged"** without the marble job (every worktree) | no input = could not run (exit 2); counts against the trailer | "item.selftest without its input ... could not run" |
| `ui.selftest` | full | `ui/selftest.gd` trailer `[selftest] N passed, M failed` | as item.selftest | as item.selftest | (same path as item.selftest) |
| `perf` | full | scenarios judged against a quiet baseline | **passed** with no quiet baseline and **passed** on a busy machine, judging nothing | both = could not run (exit 2); judged scenarios are found/completed | "perf with no quiet baseline judged nothing: could not run" |
| `packs` | full | found = verb runs (lint, smoke, each manifest bot, invariants of every `engine/packs/*` game: 257 or more), completed = runs that printed `ok:true` and exited 0; the detail keeps the game count | it counted games (10), so a bot dropped from a manifest was invisible to the count-drop law; a clock check had no handling | a unit whose verify line is clock-only (`clockOnlyReport`) runs once more (both outputs kept, `.retry.log`): green = done, `flaky-retry-passed`; clock-only again on a busy machine = that unit is not judged and the step could not run; on a quiet one = FAIL; any other failure is FAIL with no rerun. `tl pack check <name>` runs the same units for one game (no history row) ; every run's hash rows are compared with the committed ledger `devx/hashes/<pack>.json` (WP-06-07): a moved row = FAIL (see "Hash moves") | `devx/test/packs.test.mjs`, `devx/test/pack-cmd.test.mjs`, `devx/test/hashes.test.mjs` |
| `lineage` (packs-A, new) | both | found = pack entries of `engine/packs/lineage.json`, completed = those compared (pack and source dirs read) | (new step) | no ledger, a malformed one or 0 families = found 0 = FAIL; a missing pack or source dir is not completed | `devx/test/lineage.test.mjs` |
| `world` (K7, new) | full | found = the games of `engine/boot/games.json`, completed = games whose row of `world.sh alone` says "same" | (new step) | fewer rows than games, no trailer line, a row that differs, our timeout: FAIL; a kill from outside: could not run | `devx/test/world.test.mjs` |

Common to every step that spawns: `ctx.run` now names our own timeout (`timedOut: true`) and the signal (`signal`) on its result,
so a step can tell "timed out" from "killed" from "failed" (test: "ctx.run names our own timeout").

### What it costs

- In a worktree (no `foreman/node_modules`, no `site/`), `tl check --tier fast` exits **2**, not 1: `foreman.typecheck` could not
  run. That is the truth about such a run; read `not_run` in the JSON.
- `tl check --tier full` on a busy machine exits **2** for `perf` ("machine BUSY: not judged"). It used to pass. A merge gate
  that needs a 0 runs perf on a quiet machine or reads `not_run` and decides in words.
- The pre-push hook says "COULD NOT RUN" for exit 2 and stops the push, as it does for a FAIL.
- A deliberate removal of tests (or cases, packs, rules) needs one declared run per tier: `tl check --tier fast --expect-drop
  <step>`; the pre-push hook's FAIL message says so.

### What this does not catch

- A shell script whose own trailer is printed and whose cases were skipped inside it (a case the script never ran is not counted
  by anyone). The kernel suite has a case list (`engine/tools/selftest.manifest.tsv`, WP-06-01: a listed case that did not run
  is a FAIL); `seeds.sh`, `k.sh`, `item.sh` and `ui.sh` have none. A count drop is judged against the last green run only
  where a history exists: a fresh worktree has none (`no earlier count`), and each tier keeps its own baseline.
- A Windows timeout kills `bash` / `cmd.exe`; a grandchild (Godot, node) can outlive it. The verdict is still FAIL "timed out".
- The gate process itself killed: no JSON line is printed. A reader that finds no JSON last line must treat the run as failed.

## Hash moves (WP-06-07)

Determinism is a law, and until 5 Dec the `packs` step printed every bot's `state_hash` and compared none: "hashes equal base"
was read by hand at each landing. Now every manifest bot, the smoke run and the invariants run of every house game has a row in
a committed ledger, one file per game so lanes on different games never touch the same file:
`devx/hashes/<pack>.json` (schema `tl.hashes/1`: `machine`, `kernelApi` (information only), `why` (the reason for the current
rows), `rows` (`"<unit>": "<first 16 hex of the state hash>@<frames>"`, units `smoke`, `bot:<test>`, `invariants`,
`invariants.bot`), and `unstable` (rows two recordings saw differ, with both values: a determinism defect, never compared)).

- Every packs run (the gate's `packs` step, `tl pack check <name>`) writes what it saw to `.tl/gate-packs/hashes.observed.json`.
  A row comes from a unit that passed, or whose last run failed on clock checks only (the hash does not read the clock).
- **moved** (a row that differs, same machine) fails `packs` and `tl pack check` whatever else passed: "hashes moved: hockey
  bot:bot_match 1a2b3c4d..@600 -> 3c4d5e6f..@600 (+3 more); if intended: node devx/bin/tl.mjs hashes accept ...".
- **new** (a run with no row) and **gone** (a row no complete run gave) are notes, not failures: the count-drop law already
  fails a bot dropped from a manifest. A pack with no ledger is a note ("no ledger"), never a pass of its rows.
- **Another machine**: no comparison, the detail says "hashes not compared: the ledger is for <machine>". Hashes are compared
  only where they were recorded.

What a lane runs when its landing moves a hash on purpose (a game change, a kernel change):
```
node devx/bin/tl.mjs pack check <name>          # whole and green: a --test / --verbs run or a failed run is refused below
node devx/bin/tl.mjs hashes diff --pack <name>  # read every moved row and say why each moved
node devx/bin/tl.mjs hashes accept --pack <name> --why "<why the hash moved>"
```
and commit `devx/hashes/<name>.json` with the same reason in the message. A kernel change accepts every game it moved
(`--pack a,b,c`). Never accept a move whose cause you have not read; a row that differs between two runs of the same tree is
a determinism finding, not a move.

## Removing a worktree: `tl trees`

Measured on this machine (16 Nov, a temp repository, a junction made by `mklink /J` inside the temp folder):

| removal | target of a junction inside the tree |
|---|---|
| `git worktree remove --force <tree>` | **5 files -> 0: git follows the junction and empties its target** |
| node `fs.rmSync(tree, {recursive})` | 5 -> 5 |
| PowerShell 5.1 `Remove-Item -Recurse -Force` | 5 -> 5 |
| `cmd /c rmdir /s /q` | 5 -> 5 |
| Git Bash `rm -rf` | 5 -> 5 |

So a worktree holding a junction must never be handed to `git worktree remove` as it is. `tl trees remove <name> --apply`:

1. refuses when a process runs from the tree (its exe or command line names a path inside it), and when processes cannot be listed;
2. refuses when the tree's folder cannot be renamed aside and back (Windows: something holds it open);
3. unlinks **every** junction and symbolic link inside the tree first, each with a non-recursive call (`unlink`, else `rmdir`),
   and checks the link is gone and its target holds at least as many files as before; any miss stops everything;
4. scans again: no link may be left;
5. only then `git worktree remove --force`;
6. checks every link target and the main checkout's kept folders (`site`, `.tl`, `foreman/node_modules`, every `--keep`, every
   link target inside the main checkout) hold at least as many files as before.

Without `--apply` it is a dry run that prints the plan (the default, and it says so). `tl trees list` prints every worktree with
its size, branch, merged into main (asks git; `--no-git` leaves it out), the processes running from it, and every link inside it
with its target. Proof: `devx/test/trees.test.mjs` (temp repo, a worktree with a junction into the main checkout's gitignored
`site/plugin` and a nested one to a folder outside; after `--apply` the targets keep 6 of 6 and 1 of 1 files).
