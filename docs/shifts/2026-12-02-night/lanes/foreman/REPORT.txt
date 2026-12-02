Lane foreman, night of 2 Dec, round 4: WP-09-02 half 1 (cli.ts and coreroute.ts), on main 76f7694c
Landed before this round: rounds 1 to 3 (WP-09-01, -06, -03, -05, -09, -04; last merge 76f7694c).

WP-09-02 half 1: MET for the cli.ts and coreroute.ts parts of the acceptance
- wc -l: cli.ts 851 -> 403 (target at most 600); coreroute.ts 600 -> 487 (at most 520).
  foreman.ts is still 2005; that is half 2.
- node devx/bin/tl.mjs arch: every step PASS. size-ratchet reports "11 file(s) over 600 held at their baseline size",
  one fewer than before, since cli.ts is now under 600.
  - The baseline file is not edited: the plan says do not run --update-baseline, and a held file may shrink. Its
    cli.ts row (851) is now unused; the Director may remove it.
- npm test: 582 tests, 576 pass, 0 fail, 6 skipped. These are the same counts as before the move.
- git diff --stat -- foreman/src/test: empty. No test file changed, not even an import: every name a test imports
  from cli.js or coreroute.js is still exported there.
- Behaviour proof: init-fixture, then `run --adapter fake --quiet --parallel 1`, with main's dist (main checkout,
  build be0b9c2f3687) and with the branch's dist.
  - The two job.jsonl files have 57 events each and are equal once ts and durationMs are removed.
  - durationMs also differs between two runs of main itself.
  - At the default --parallel 2, the interleaving of two packages already differs between runs (timing), so the
    proof uses --parallel 1. Logs and the compare script are in .tl/proof02/ in my tree.
- Moves. The text was moved unchanged by script, cut at markers; each new file's imports were computed from the names
  it uses:
  - cli_common.ts (new, not named in the plan): the shared helpers siteDir, jobDirOf, makeBuilder, asUsage,
    makeVerifier, verbsOf, engineDirFor, plannerContext, designerEngineDir, writeGenerateCalls, ensureBilling and
    parseBudget. They have to live somewhere the moved commands can import without a cycle through cli.ts.
  - jobconfig.ts: JobConfig, JOB_CONFIG_FILE, readJobConfig, and copyFixture (which uses JOB_CONFIG_FILE).
  - cli_run.ts: runJob. follow.ts: followLog.
  - cli_plan.ts, cli_prompts.ts, cli_verify.ts: the three cases as planCommand, promptsCommand and verifyCommand.
    main() now has `case "plan": return planCommand(a, out);` and the same for the other two.
  - rinkcheck.ts: CoreCheckRun, rinkCheckLine, figuresOf, rinkCheckRun, runRinkCheck and fakeRinkCheck, re-exported
    from coreroute.ts. coreroute.ts dropped its now unused execFile, crypto and rinkjudge imports.
  - cli.ts re-exports lockHolder, statusTable, UsageError, parseArgs, followLog, JOB_CONFIG_FILE, copyFixture,
    readJobConfig and the JobConfig type.
- No logic changed. Nothing seen that needs a fix.

GATES
- npm test (slot.sh, k=1): 582 tests, 576 pass, 0 fail, 6 skipped.
- tl arch: PASS on every step.
- tl check --tier fast: PASS arch [13/13], assets, cards, devx.test [310/310] 309 pass 0 fail 1 skip (main moved: +1 rule, +11 tests), foreman.typecheck clean, lineage; exit 0.

CHANGED FILES
foreman/src/cli.ts, foreman/src/coreroute.ts; new: foreman/src/cli_common.ts, jobconfig.ts, cli_run.ts, follow.ts,
cli_plan.ts, cli_prompts.ts, cli_verify.ts, rinkcheck.ts. STANDUP.md, REPORT.txt.

HALF 2 PLAN (foreman.ts 2005 -> at most 1300; about 2.5 h, so landable about 04:00 if started 01:15)
Line numbers are as of 76f7694c.
1. src/host.ts: a ForemanHost interface that widens GateHost (p10gate.ts). It gives o, s, events, dir, rel, pkg,
   append and reopen, plus ws(id), refDir(), the busyThisRun set, the starvedByPackage map and the clock. The Foreman
   builds one host object in its constructor (the gateHost it builds today, widened) and keeps the private state;
   moved functions reach the state only through the host.
2. src/verifyloop.ts: verifyLogged (:928), starvedVerdict (:997), loadNow (:1021), referencePack (:1023),
   measureMachine (:1031), verifyOnce (:1054), verifyTwice (:1071) and the starved counters (:1206). The Foreman
   keeps one-line delegating methods where tests or GateHost call it by name.
3. src/workspace.ts: wsMembers to removedSet (:627-810) and the carried manifest fields.
4. src/kitgate.ts: packFigures, kitBefore, kitRegression (:1380-1440).
5. src/changeroute.ts: the body of applyChangeRequests (:1281), one statement a line, the same events in the same
   order.
6. src/buildercall.ts: feedback, buildPrompt, presentValues, startFromBase, callBuilder (:1593-1845).
7. The two seams:
   - promohooks.ts afterPromotionPictures, awaited after promotionErrors in finish();
   - budget.ts spendStop, called in schedule() before a package task starts and in runOpen() after schedule() and the
     inbox (a defined answer appends job_state paused).
8. After each move: tsc, then the moved area's test files; at the end, npm test (582/576/0/6 expected), tl arch, and
   the --parallel 1 log proof against main.
Risk: a move that changes the order of awaits changes the event order. The --parallel 1 proof and the
kill-at-every-event resume test (robust.test.ts) are the instruments.
