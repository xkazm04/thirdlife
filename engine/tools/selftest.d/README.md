# Kernel selftest blocks

Run `bash engine/tools/selftest.sh [--block=NNN[,NNN]] [--failed] [name-filter]` from the repo root. For example, `bash engine/tools/selftest.sh verbs.` runs the cases whose names contain the literal substring `verbs.`. An empty filter runs the suite. A filter that selects no case exits 2 (could not run), never 0. A filter never starts with `--`.

The run prints `[plan] N blocks` first, `[block] <file>` before each block and `[block] <file> done: P passed, F failed (S s, ...)` after it. The seconds are for a person reading where the time goes; nothing judges them. When the gate's `kernel.selftest` step stops or fails, its verdict names the block and the command that re-runs it.

- `--block=130` (or `--block=130-p11.sh`, `--block=130,615`) sources only the named blocks, plus every block their `# needs:` lines name, in the usual order. A number that matches no block exits 2.
- `--failed` sources the blocks that failed in the last run. A top-level run that runs any case updates a plain-text record (`.tl/selftest-last.txt`, or `TL_SELFTEST_LAST`): a whole run rewrites it, and a filtered or `--block` run updates only the blocks that ran a case. A run that was stopped before its trailer leaves the record as it was. Nested runs (blocks that call selftest.sh) never write it. With no failed block on record, `--failed` exits 2.
- `TL_SELFTEST_BLOCKS` points the runner at another block directory; `devx/test/selftest-runner.test.mjs` uses it with fixture blocks.
- `--shard=i/n` sources only shard i of n. `engine/tools/selftest.plan.mjs` makes the plan: a block and every block its `# needs:` lines join it to form one unit; all blocks tagged `# window: yes` (a line of their own) form one unit in shard 1; units go, heaviest first, to the lightest shard. Same files, same plan. `--list` prints the plan (with `--shard`: one `shard i/n:` line per shard) and starts nothing. `--blocks=a.sh,b.sh` is `--block` by file name.

## The case list

`engine/tools/selftest.manifest.tsv` lists every case, one `block<TAB>case` row each. A run without a name filter checks the cases of the blocks it ran against it and prints one more verdict: `PASS selftest.manifest  (N cases of B blocks as listed)`, or `FAIL selftest.manifest.missing` (a listed case did not run, or its block is gone), `.unlisted` (a case ran that is not listed), `.duplicate` (a case name ran twice), `.empty` (a block ran no case). A name filter skips it and says "manifest not checked (name filter)".

**Adding a block or a case:** run only your blocks once and let that run write their rows: `bash engine/tools/selftest.sh --blocks=772-your-block.sh --write-manifest` (comma-separate several blocks). It rewrites the rows of the blocks that ran (and their row in `selftest.weights.tsv`), keeps every other row, drops the rows of blocks that no longer exist, and refuses a name filter. The `unlisted` and `missing` failures print this command with the block names filled in. Commit the two `.tsv` files with the block. The weights are machine seconds used only to balance the shards; no verdict reads them. A block that opens a window carries `# window: yes`; `TL_WINDOW_LOG=<file>` makes every window lock append the running block's name, which is how the tags were found.

No case reads the wall clock. Measure simulation time in physics frames (60 Hz).

Add a file named `NNN-<lane-or-topic>.sh` in this directory. Pick an unused three-digit number. The C locale's filename sort order determines execution order, so a number between two existing blocks inserts your cases between them. The runner skips names starting with `_` and files with other extensions. Never edit selftest.sh to add tests.

Start with two to four comment lines describing the cases. The runner checks each block with `bash -n` before sourcing it. A syntax error produces a failing verdict and the run continues with the next file. Close every conditional, loop and function in the same file. Blocks share one shell and the same verdict counters. Keep block-specific helpers with their cases. If you use a variable, function or report from an earlier block, add a `# needs: ... from NNN-topic.sh` comment at the top. The runner reads it: `--block` and `--failed` source every `NNN-topic.sh` a needs line names (and what those need) before your block, so a missing needs line breaks a one-block run.

| Helper | Use |
| --- | --- |
| `check NAME EXIT VERB ARGS... [-- ERE...]` | Run the verb, check its exit code and JSON report, and match each optional regular expression against the report. |
| `verdict NAME REASON [NOTE]` | An empty reason prints PASS with the optional note. A nonempty reason prints FAIL with the reason. |
| `report_of NAME` | Print the path of the case's JSON report. |
| `field NAME KEY` / `number NAME KEY` | Read the first matching string or numeric field from that report. |

`$HERE` is the tools directory, `$TL` is the runner wrapper, and `$EX` holds the kernel examples. Use `$OUT` for reports and scratch files. Set `TL_SELFTEST_DIR` to choose that directory.

`check` and `verdict` filter their own case names. Guard work outside `check` with the same `$FILTER` test, including setup, command substitutions and cleanup. For example, a block can check the verb manifest without starting Godot.

```bash
# Check that the verb manifest declares the expected schema.
# This reads the same file the runner ships.
if [ -z "$FILTER" ] || [[ "example.verbs_schema" == *"$FILTER"* ]]; then
  why=""
  grep -q '"schema": "tl.verbs/1"' "$HERE/../kernel/runner/verbs.json" || why="missing tl.verbs/1 schema"
  verdict example.verbs_schema "$why"
fi
```
