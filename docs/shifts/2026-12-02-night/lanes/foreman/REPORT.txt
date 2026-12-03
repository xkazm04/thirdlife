Lane foreman, night of 2 Dec, round 5: WP-09-02 half 2 (foreman.ts), on main 440e3238
Landed before this round: WP-09-01, -06, -03, -05, -09, -04 and WP-09-02 half 1 (last merge 440e3238).

WP-09-02 half 2: MET
- wc -l foreman.ts: 2005 -> 1272 (target at most 1300). Half 1 already took cli.ts to 403 and coreroute.ts to 487.
- tl arch: every step PASS.
  - size-ratchet: "11 file(s) over 600 held at their baseline size".
  - As asked, the unused cli.ts row (851) is dropped from devx/arch.baseline.json. foreman.ts keeps its 2005 row:
    a held file may shrink, and the plan forbids --update-baseline.
- git diff -- foreman/src/test: empty. No test changed, not even an import.
- Kill-at-every-event resume test (robust.test.js): 7 pass, 0 fail. This includes "parallel build, kill at every
  event, resume: same pack, nothing promoted is rebuilt".
- Behaviour proof: init-fixture, then `run --adapter fake --quiet --parallel 1`, with main's dist (440e3238) and with
  the branch's.
  - Paddle fixture: 57 = 57 events, equal once ts and durationMs are removed.
  - Phases fixture (init-fixture --phases; both runs end paused on "phase", exit 3): 36 = 36 events, equal the same
    way.
  - durationMs is wall clock; it also differs between two runs of main itself (round 4).
  - Logs: .tl/proof02b/ and .tl/proof02c/ in my tree.
- npm test (slot.sh k=1): 582 tests, 576 pass, 0 fail, 6 skipped (the same as before). tl check --tier fast: PASS (see the final message for the step lines).

HOW THE MOVES WERE MADE (by script, .tl/split-foreman.mjs in my tree)
- Each method was cut from its doc comment to its closing brace and became `export function name(h: ForemanHost,
  ...)` in its module.
- Inside the moved text, `this.` became `h.`, and calls of other moved methods became `name(h, ...)`. In foreman.ts,
  `this.name(` became `name(this.host, `. Nothing else in the text changed.
- src/host.ts: ForemanHost names exactly the 40 members the moved functions use, each typed as Foreman["member"].
  - The Foreman hands itself through `private get host()`, a typed view of itself.
  - So the private state (busyThisRun, starvedByPackage, the log, the chains) stays in the Foreman instance, as the
    plan's risk note asks.
  - This is the plan's "widen a host" done as a typed view rather than a delegating object. A delegating object
    would add about 40 lines to foreman.ts; the view adds 2.
- The modules:
  - verifyloop.ts: verifyLogged, starvedVerdict, loadNow, referencePack, measureMachine, verifyOnce, verifyTwice,
    countStarved, starvedDetail. The starvedByPackage map stays in the Foreman.
  - workspace.ts: wsMembers, writeMembers, ensureWs, refreshWs, dropOutOfScope, mergeSet, removedSet.
  - kitgate.ts: packFigures, kitBefore, kitRegression.
    - foreman.ts imports kitBefore as kitFiguresBefore, because a local variable in runPackage is named kitBefore.
  - changeroute.ts: applyChangeRequests, moved verbatim. The plan's "rewritten one statement a line" was not done:
    a moves-only package should not reformat.
  - buildercall.ts: feedback, buildPrompt, presentValues, callBuilder, and the Foreman's startFromBase method, renamed
    baseRound because coreroute.ts owns that name (baseRound calls coreroute's startFromBase as before).
- Not moved: the carried-manifest helpers (wsCarried, carried, carriedBase, wsManifestText). foreman.ts was under 1300
  without them. They can follow workspace.ts later.
- Seams, with no behaviour:
  - promohooks.ts afterPromotionPictures(h, nth, shots), awaited in finish() right after promotionErrors.
  - budget.ts spendStop(state, events, o), always undefined. It is called in schedule() before a package task starts
    (a defined answer starts nothing new) and in runOpen() after schedule() returned and the inbox was taken (a defined
    answer appends job_state paused with it as the reason).
- foreman.ts dropped its now unused coreroute import (CARTRIDGE_INVALID, startFromBase).
- No logic change. Nothing seen that needs a fix.

CHANGED FILES
foreman/src/foreman.ts, foreman/src/budget.ts (spendStop and two type imports), devx/arch.baseline.json (cli.ts row
removed). New: foreman/src/host.ts, verifyloop.ts, workspace.ts, kitgate.ts, changeroute.ts, buildercall.ts,
promohooks.ts. STANDUP.md, REPORT.txt.

NEXT THREE (from plan 09, all unblocked now that foreman.ts has room)
1. WP-09-07: a Foreman error is in the log, and a killed run is counted (Foreman.run, claude-cli.ts).
2. WP-09-08: a machine fault is never a builder's failure.
3. WP-09-10: a job that outruns its estimate pauses for the person, through the new spendStop seam.
