Lane foreman, night of 2 Dec, round 6: WP-09-07 + WP-09-08, on main 3ec943ff
Landed before this round: WP-09-01, -06, -03, -05, -09, -04, -02 (both halves; last merge 3ec943ff).

WP-09-07 a Foreman error is in the log, and a killed run is counted: MET
- Red first, run against main's foreman.ts and claude-cli.ts:
  - crash (a): the last job_state was 'running';
  - crash (b): tokensIn was undefined;
  - 2 fail.
- Now: crash_log 3 pass, builder pass, robust 7 pass (kill at every event, resume), 0 fail.
- Foreman.run() catches what runOpen throws, but only once this run has written its job_state running.
  - It writes reports/foreman-error-s<n>.txt (the stack), then appends job_state paused with the reason
    "foreman error: <message, 300 chars>; see reports/foreman-error-s<n>.txt; continue with: foreman resume <job>",
    then rethrows (exit 2 stays).
  - A refusal before running (no plan) writes nothing: test crash (a') checks this.
  - A writer the test seam killed writes nothing more. For that, JobLog got one getter, isDead; joblog.ts is now 588
    lines.
  - Behaviour change: a ForemanError thrown after running was written (such as a resume refused because pack/ lost
    merged files) now also leaves "foreman error: ..." as the pause reason. No test asserted otherwise.
- maxRetries 5 / retryDelay 100 on the three recursive removes: workspace.ts ensureWs, and the two candidate removes
  in foreman.ts.
- claude-cli.ts normalize: a stream with no result event takes the last message.usage of each distinct message.id
  of the assistant events (tokensIn = input + cache creation + cache read; tokensOut is a lower bound).
  capabilities.json tokens.onTimeout says so.
- New envelope fixtures/envelopes/claude-cli-2.1.330-edit-killed.ndjson:
  - cut from a real 2.1.330 builder stream: the init event and 12 assistant events of 5 messages, cut before the
    result;
  - no identity fields; message ids renamed msg_cut_1..5; content reduced to its block types;
  - expected 289,642 in, 210,744 cache read, 81 out.

WP-09-08 a machine fault is never a builder's failure: MET
- Red first, on main: machine_fault.test cannot import machineFault (it does not exist). By the code, a
  runner_timeout or spawn_error had a non-empty flag list, so it was not a clock failure and went straight to the
  builder as an ordinary failure.
- Now: machine_fault 6 pass, plus n3b, hands and cli pass, 0 fail.
- machine.ts machineFault(vr): "timeout" for runner_timeout, "spawn" for spawn_error.
  - Deviation, named: a spawn error with ENOENT (the runner file does not exist) is a setup fault, not the machine,
    and is reported at once.
  - The full suite caught this. cli.test's nonexistent runner went into the quiet-machine wait, and the real CPU
    load (other lanes) made that wait run past the test's 60 s timeout.
- verifyloop.ts afterMachineFault, called in verifyLogged before the clock branch:
  - writes the note "[foreman] inconclusive: machine busy. <verb> on <where> was stopped by the Foreman's own time
    limit after <ms> ms (or: could not be started: <error>) [report]; the engine's watchdog did not stop it, so this
    is no verdict about the pack";
  - waits with waitForQuiet, then runs once more with twice the time limit (verifyOnce takes timeoutMs). No more
    retries than that.
  - A real report decides, and is judged as any run (clock branch included).
  - Faulted again, the machine is measured:
    - busy: inconclusive, so the package is blocked machine_busy and the job pauses;
    - quiet with the reference pack passing: a real hang. A NOT_LOAD note gives the builder's next prompt "did not
      finish within <ms> ms, then <2ms> ms: twice, on a quiet machine (reference pack passed: <report>; both runs:
      <r1>, <r2>)";
    - no reference pack: reported as measured, as the clock path already does (deviation, named).
- Reference reports are named with the package: reference-smoke-for-<verb>-<package or "pack">.
  - Behaviour change that moved two n3b.test regexes; nothing else in them changed.
- handcheck.ts runHandChecks: any inconclusive seed is replaced by the next one (at most 3, as never_started was).
  A seed still without a verdict makes the whole check return {inconclusive}, and finish() then pauses the job
  ("machine busy: the hand check was inconclusive; ...") instead of failing it.
- Fake runner: FAKE_RUNNER_HANGS=<n> makes the first n runs hang, counted in .fake-hangs beside the reports. It is
  one line; fake-runner-core.ts is at 600.
- Plan vs test: case (5), a hand seed that hangs once, is tested on runHandChecks with a stub verifyLogged. A whole
  job cannot aim FAKE_RUNNER_HANGS at one hand seed, because the counter counts every run.

GATES
- npm test (slot.sh k=1):
  - with WP-09-07 alone: 585 tests, 579 pass, 0 fail, 6 skipped;
  - with both: 591 tests, 585 pass, 0 fail, 6 skipped (half 2 was 582).
- tl check --tier fast: PASS (6 steps; devx.test 321/321 320 pass 0 fail 1 skip; foreman.typecheck clean); exit 0.

CHANGED FILES
- WP-09-07: foreman/src/foreman.ts (run(), ranThisRun, two removes), joblog.ts (isDead getter), workspace.ts (one
  remove), builder/claude-cli.ts, data/capabilities.json, fixtures/envelopes/claude-cli-2.1.330-edit-killed.ndjson
  (new), test/crash_log.test.ts (new).
- WP-09-08: foreman/src/machine.ts, verifyloop.ts, handcheck.ts, foreman.ts (finish, one line),
  testing/fake-runner-core.ts, test/machine_fault.test.ts (new), test/n3b.test.ts (two regexes).

NEXT
WP-09-10, the spend cap through spendStop, off by default. Its code and tests are drafted in my tree's .tl/ and not
applied. About 45 minutes to landable.
