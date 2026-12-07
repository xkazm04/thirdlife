# The fake runner (foreman/src/testing/fake-runner-core.ts)

Moved here from the head of fake-runner-core.ts (lane rules R4, 7 Dec 2026) to keep that file under the 600-line rule.

```text
A stand-in for TL_GODOT that obeys contracts/RUNNER.md: verbs, exit codes, last-line JSON, report file.
Brought into line with the real runner (site/_engine_snapshot, observed 2026-11-10) by WP3b: see the list at the
end of this comment. It judges a pack by simple, deterministic rules, and can be told to hang, print garbage or
contradict itself:
  - by a marker string anywhere in the pack's files (so a scripted builder can cause it), or
  - by the environment variable FAKE_RUNNER_MODE = hang | garbage | disagree | noreport.
Markers: FAKE_BYPASS (one lint bypass per line that holds it), FAKE_BOT_NEEDS(x)/FAKE_HAS(x) (the bot fails until some
file holds FAKE_HAS(x)), FAKE_SCRIPT_ERROR (smoke fails), FAKE_WATCHDOG (exit 3), FAKE_NONDETERMINISTIC (invariants fail),
FAKE_BOT_FAIL (bot reports ok=false), FAKE_WON(<n>) (the bot result says won on seeds 1..n; FAKE_HAND(<bot stem>,<n>) in a file outside tests/ wins over it), FAKE_METRICS(<json>) (the bot result's metrics), FAKE_BOT_NEVER_DONE (the bot does not finish), FAKE_CAPTURE_FAIL (no image),
FAKE_RUNNER_HANG, FAKE_RUNNER_GARBAGE, FAKE_RUNNER_DISAGREE, FAKE_RUNNER_NOREPORT.
FAKE_RUNNER_BOT_TIMEOUT=watchdog makes an unfinished bot end as the snapshot engine does (exit 3, outcome
watchdog) instead of as the amended contract says (exit 1, outcome failed).
FAKE_RUNNER_CAPTURE_FAILS=<n> makes the first n capture calls (counted in a file beside the report) fail.
FAKE_RUNNER_LOAD_TRIPS=<n> makes the first n runs of pack code end as a false watchdog stop (tick_timeout), as
the real runner was seen to do under CPU load.
P10 (the engine's verdicts since P1, RUNNER.md "Limits count processor time"):
FAKE_RUNNER_STARVED=<n> makes the first n runs of pack code end as the real runner ends a run the machine starved:
exit 2, outcome not_run, one error of kind engine whose message begins "starved:". The marker FAKE_STARVED in a
pack file does the same in every run. FAKE_RUNNER_STARVED_STALLS=<k> (or the marker FAKE_STARVED_STALLS(<k>))
puts metrics.starved_stalls = k and starved_ms into the report of a run that finishes.

What the real runner does and this fake now does too:
  - an invalid manifest: `lint` exit 1 with `schema` errors carrying file (and line); every other verb exit 2,
    outcome not_run, errors kind schema + load, no checks;
  - an unknown option: exit 2, "unknown option --x for '<verb>' (allowed: ...)";
  - smoke, invariants, bot and capture all carry the smoke.* checks, including smoke.no_engine_errors, and metrics
    (64-hex state_hash, tick_ms_max);
  - `bot --test` must be one of the manifest's tests (exit 1, smoke.loads false); without --test the first is run;
  - `capture` needs an absolute --out (exit 2 without) and a --cam the pack declares (exit 1, smoke.loads false),
    takes --test, --frame, --res, and reports width and height;
  - layout and fence errors carry `file`; the fence list has the extra doors (randf_range( and friends).
```

## lint.game (R4)

As the real lint (engine/kernel/runner/lint.gd, contracts/PACK.md amendment of 2026-12-07): a pack whose id starts
`game.` must call `TLHud.set_controls(rows)` (one argument, or a second that is a dictionary: a TLVehicle's
`set_controls(steer, throttle)` does not count) and `.offer_levels(` in a script outside tests/. The marker
`FAKE_SAYS` in such a script stands for both calls. A missing call is an error of kind `layout` and fails the check
`lint.game`; an id on the real lint's grandfather list (read from engine/kernel/runner/lint_tables.gd, the same
list, never a copy) is reported in the detail and passes. Code: fake-lint-game.ts.
