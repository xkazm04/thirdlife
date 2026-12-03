Lane foreman, night of 2 Dec, round 7: WP-09-10, on main a6bf1c54
Landed before this round: WP-09-01, -06, -03, -05, -09, -04, -02, -07, -08 (last merge a6bf1c54).

WP-09-10 a job that outruns its estimate pauses for the person: MET, cap OFF by default
- Red first, with the CLI on the fixture job (`init-fixture`, then `run --adapter fake --quiet --parallel 1
  --spend-cap 1000`):
  - main's dist (a6bf1c54) ignores the flag and runs to done (exit 0);
  - the branch pauses with exit 3 and the reason "spend: 6100 weighted tokens since the brief was approved
    (event 3), cap 1000; the estimate was 150000. Continue with: foreman resume paddle-court-20261110-1".
- node --test dist/test/spend.test.js: 3 pass, 0 fail.
  - The job pauses after the run that crossed the cap, with exactly 1 builder_run.
  - A resume with the same cap opens a fresh window: 1 more builder run, then a pause "since the resume of event N
    after a spend pause".
  - A resume without the flag ends done.
  - The pure window, cap and factor rules are tested, including that a resume after a quality hold is not a spend
    decision.
  - The flags parse and refuse 0.
- budget.ts: spendStop (the WP-09-02 seam) is real, with spendWindow, spentSince, spendCap and spendFigures.
  - Window starts: brief_approved, the last promoted, the last change_requested, or a job_state running that follows
    a pause whose reason starts "spend:".
  - Spent: the weighted tokens of every builder_run after the window start (joblog.ts weightedTokens).
  - Cap: --spend-cap before the first promotion, else --spend-factor times state.estimate.tokens; --change-cap after
    a promotion. No flag, no cap.
- options.ts has spendCap, spendFactor and changeCap. cli_run.ts spendFlags(a) parses --spend-cap, --spend-factor
  and --change-cap (each must be above 0).
- explain.ts: with a cap the head line adds "spend <spent> of cap <cap> since <decision>". The cap is the one the
  explain command line names, since no event stores it.
  - Example: `foreman explain <job> --spend-cap 1000` prints "cost weighted 6100 by why: first 6100 spend 6100 of
    cap 1000 since the brief was approved (event 3)".
- cli.ts: the explain case passes the caps; the run help line names the three flags.
- Not done, as the plan says: no budget kind, no new event or key, no numbers in engine/ui/flags/real.json, no
  running builder stopped. Decision 5 (the numbers) stays the owner's.

GATES
- npm test (slot.sh k=1): 594 tests, 588 pass, 0 fail, 6 skipped (round 6 was 591; +3 spend). tl check --tier fast: PASS, 6 steps, exit 0.

CHANGED FILES
foreman/src/budget.ts, options.ts, cli_run.ts, explain.ts, cli.ts; foreman/src/test/spend.test.ts (new).

NEXT
WP-09-11 (the critic's gate as data, and critique-set), about 1.5 hours.
