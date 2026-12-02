Lane foreman, night of 2 Dec
Round 1 (WP-09-01 + WP-09-06) LANDED on main 304002db. The round-1 report is in the merge.
This file is round 2: WP-09-03 + WP-09-05, on main c815eb49.

Director's answers to round 1:
- (1) contracts/JOB.md: the Director words it for the owner. Noted; not done here.
- (2) cli.ts arch baseline: lowered from 861 to 851 in devx/arch.baseline.json (one line, by hand).
  `tl arch` passes: size-ratchet "12 file(s) over 600 held at their baseline size".

WP-09-03 every measure the Foreman judges by is the Foreman's: MET
- Red first: measures.test.ts run against main's handcheck.ts gave 0 pass, 3 fail. Case (a) is a whole job; (b) and
  (c, d) are unit tests.
- Now: node --test dist/test/measures.test.js dist/test/hands.test.js (plus tofu.test.js): 21 pass, 0 fail.
- What measureTests(h) covers now:
  - the tofu bot, the card's hand tests (tests/bot_hand_<hand>.gd), and every PLAYER CHECK bot;
  - on a plan with a package of kind base, every file under ref/base/<base>/tests/;
  - every test script any of these loads.
- keepMeasures:
  - puts a base test back from the base's bytes, from the start;
  - leaves every other measure to the builder until its first merge into pack/, then keeps pack/'s version;
  - keeps the "[foreman] measure kept" opening of the note.
- Hand-check send-back text: "do not make the test lie about won" is now "the hand tests are kept as merged: change
  the game, not the test".
- Fake runner: new marker FAKE_HAND(<bot stem>,<n>). It is read from any pack file outside tests/ and wins over the
  bot's FAKE_WON. fake-runner-core.ts is 599 lines (the cap is 600).
- hands.test.ts cases 4 and 6: court's round 2 now fixes scripts/court.gd through FAKE_HAND. Case 4 now asserts that
  the promoted hand test is the round-1 file (FAKE_WON(1)) and that the game carries FAKE_HAND(...,4).
- prompts/builder.md "The measure is the Foreman's" now names the hand tests, PLAYER CHECK bots and a base's tests.
- Test expectation moved, and why: tofu.test.ts N27 5. measureTests now also lists the card's two hand tests (the
  team_possession card has hands), so the list went from 2 to 4 files. The not-merged hand test still stands
  unchanged, and its assertion is kept, with new wording.
- Code vs plan: the base route comes from coreRouteOf(brief.concept.template), as foreman.ts does for startFromBase.
  .uid and .import files under the base's tests/ are not measures.

WP-09-05 the fake engine is held to the live runner's verbs: MET
- Red first: parity 1 run with the old fixture's verbs.json in engine-live fails on exactly
  invariants --home, bot --record, capture --hud, capture --strip and verb replay. This is also kept as a standing
  test, "parity 1 is a real check".
- Now: node --test dist/test/fake_parity.test.js gives 4 pass, 0 fail.
  1. The copy equals the live verbs.json. It skips with a reason when there is no engine/.
  2. The paddle job runs to done with --path fixtures/engine-live. Apart from the extra strip captures, its verifies
     and verdicts are the same as under the default fixture, and every strip passes.
  3. A look under engine-live films motion strips, and every capture's argv has --hud=on.
- What the fake cannot serve (by name):
  - `replay` is accepted but not modelled (no record is read);
  - bot --record writes no record file;
  - invariants --home is accepted and ignored (no per-home frame budget).
- The default fixture is unchanged.

GATES
- npm test (foreman, slot.sh k=1): 575 tests, 569 pass, 0 fail, 6 skipped. Round 1 was 568; +3 measures, +4 parity.
- tl check --tier fast: PASS arch [12/12], assets, cards, devx.test [299/299] 298 pass 0 fail 1 skipped,
  foreman.typecheck clean, lineage. Exit 0.

CHANGED FILES
devx/arch.baseline.json, foreman/src/handcheck.ts, foreman/src/testing/fake-runner-core.ts, foreman/prompts/builder.md,
foreman/src/test/hands.test.ts, foreman/src/test/tofu.test.ts (expectation, above), foreman/src/test/measures.test.ts
(new), foreman/src/test/fake_parity.test.ts (new), foreman/fixtures/engine-live/kernel/runner/verbs.json (new).
tofu.test.ts is outside WP-09-03's claim; it is the test that pinned the old behaviour.

BEHAVIOUR CHANGES
- A builder's edit is now undone with a "measure kept" note in these cases:
  - a merged hand test, PLAYER CHECK bot, or a script one of them loads;
  - any base test on a core route.
- A real job whose person asks for a rule a kept test encodes ends "Not applied" (the plan's stated risk, decision 8).
- Builder prompt text changed (one paragraph).

QUESTIONS
- None blocking.

NEXT (WP-09-07 / WP-09-09)
- WP-09-07 claims foreman.ts (the run method) and depends on WP-09-02 ("foreman.ts after WP-09-02"). foreman.ts is
  held at 2005 lines and may not grow, so it needs WP-09-02's room. I will not start WP-09-02 tonight.
- WP-09-09 (dead Foreman's lock) depends on nothing. Its claim is joblog.ts, requests.ts and a new lockid.ts.
  joblog.ts is also a no-grow file, so the identity logic would go in lockid.ts. It is the one I can take next, if
  the Director wants it.
