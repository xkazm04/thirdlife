Lane foreman, night of 2 Dec, round 3: WP-09-09 + WP-09-04, on main 797590ae
Rounds 1 (WP-09-01 + WP-09-06, merge 304002db) and 2 (WP-09-03 + WP-09-05, merge 797590ae) are landed.
The two packages of this round touch disjoint files (listed below), so either one can land alone.

WP-09-09 a dead Foreman's lock is recognized: MET
- Red first, run against main's joblog.ts and requests.ts:
  - the lock held by a live `node -e setTimeout(...)` gave
    "LogError: another Foreman (pid 32260) holds ...foreman.lock" (1 fail);
  - green now: lock_identity 3 pass, robust 7 pass, 0 fail.
- New src/lockid.ts:
  - holder(pid) returns {alive, foreman: true|false|unknown}. On Windows it makes one Get-CimInstance call (the form
    orphans.ts uses). Not node.exe is false; a readable command line naming neither cli.js nor foreman is false;
    anything unreadable is unknown; on other platforms it is always unknown.
  - readLock: a lock is stale only when the pid is not alive or foreman is false.
  - acquireLock: creates the lock with the wx flag; on EEXIST it asks the holder, removes a stale lock and tries once
    more.
- joblog.ts: 600 -> 586 lines (pidAlive and the lock lines moved out). The lock file still holds a pid.
- requests.ts lockHolder uses readLock, so a stale lock reads as not alive and change/answer write the log
  themselves.
- Behaviour change that moved two test fixtures. Both used a live process that is not a Foreman as "the other
  Foreman", which the new identity check now correctly calls stale:
  - joblog.test.ts "a second Foreman ... is refused" used the test runner's parent (process.ppid);
  - editor_flags.test.ts "records valid ones ... through the inbox" used the test process itself
    (node dist/test/..., with no cli.js or foreman on its command line).
  - Both now hold the lock with a spawned stand-in whose command line names foreman/dist/cli.js. What they assert is
    unchanged.
  - Finding: a Foreman run in-process from a host whose command line names neither cli.js nor foreman would be
    called stale. Only tests do that today; the exe and Create always run `node .../foreman/dist/cli.js`.
- Not done: engine/ui/foreman_door.gd:362-379 has the same blind spot (it checks the pid alone with tasklist). That
  file is area 10's, as the plan notes.

WP-09-04 prompt sources are checked, verdicts are data, the reference follows the engine: MET (step 3 in place, see below)
- Red first, run against main's dist:
  - (a) qualityText(["2","6"], a handbook without section 6) returned "## 2. Feel\nx": section 6 was dropped
    without a word;
  - (b) the duel house excerpt contains "called it slop" whatever the owner said;
  - (c) prepareReference returned early when ref/ existed, so ref/API.md stayed as cut (read in the code).
- Now: prompt_sources.test 4 pass, 0 fail.
  - Case (d) runs the table against the live documents: all 55 sections are found, so there is no finding.
- `node dist/cli.js prompts <copy of fixtures/job-phases> --sources` exits 0 with "55 section(s), every one found".
- Step 1, new src/promptsrc.ts:
  - PROMPT_SECTIONS holds the lists moved out of designer.ts (5 lists), room.ts (4) and roomtext.ts (4); which
    sections each prompt pastes is unchanged;
  - promptSources() also covers each template's design and builder headings and its house README headings;
  - printSources() prints the table.
- Step 2: missingSections in roomtext.ts. qualityText (and so methodText) and researchSections now write
  "(section <n> of <file> was not found)" where they used to skip a section.
- Step 3: `prompts --sources` is in cli.ts at net 0 lines (cli.ts held at 851).
  - It needed "sources" added to BOOLEAN_FLAGS in cli_args.ts, a one-word change outside the claim.
  - When WP-09-02 lands it moves with the prompts case to cli_prompts.ts.
- Step 4: new data/houses.json (tl.foreman.houses/1; unknown keys are errors, checked by readHouses).
  - Rows: duel and hockey rejected 2026-11-22, hokej accepted 2026-11-24, and the six games unplayed 2026-11-30.
  - The words are verbatim from STATE.md. For the duel that is "Keep duel as is, we will return there later", in
    place of the plan's paraphrase.
- Step 5: houseStanding and houseStandingOf in house.ts.
  - Used in templates.ts houseExcerpt (it now says "Where it stands: ...") and in barLines, which now says "each a
    reason the owner rejected it" only when the house game is rejected.
  - Used in quality.ts at both critic sites, and through {{houseStanding}} in prompts/planner.md.
  - No existing prompt test needed to change.
- Step 6: reference.ts refreshReference. When ref/ exists, prepareReference compares API.md, REFERENCE_DOCS and the
  core route documents (only for a core the copy holds) with the engine's, copies the ones that differ, returns their
  names and appends one line to ref/REFRESHED.txt. Cards, packs, seeds and the base are left as cut; no log event.
- Plan vs code:
  - Test (b) as written ("must not contain slop") cannot hold for the design part. The duel README body names a
    slop-list id ("slop id `recoloured_rivals`"), which is not a verdict. The test checks /slop(?! id)/ for the design
    part and no "slop" at all for the builder part.
  - prepareReference now returns string[] instead of void; no caller changed.

GATES
- npm test (foreman, slot.sh k=1):
  - with WP-09-09 alone: 578 tests, 572 pass, 0 fail, 6 skipped;
  - with WP-09-04 added: 582 tests, 576 pass, 0 fail, 6 skipped (round 2 was 575).
- tl check --tier fast: PASS arch [12/12], assets, cards, devx.test [299/299] 298 pass 0 fail 1 skip, foreman.typecheck clean, lineage; exit 0.

CHANGED FILES
- WP-09-09: foreman/src/lockid.ts (new), joblog.ts, requests.ts, test/lock_identity.test.ts (new), test/joblog.test.ts,
  test/editor_flags.test.ts.
- WP-09-04: foreman/src/promptsrc.ts (new), roomtext.ts, templates.ts, quality.ts, house.ts, reference.ts,
  designer.ts, room.ts, cli.ts (net 0 lines), cli_args.ts (one word), prompts/planner.md, data/houses.json (new),
  test/prompt_sources.test.ts (new).
- STANDUP.md, REPORT.txt.

QUESTIONS
- houses.json standings are the plan's reading of STATE.md. The Director or the owner may word them differently: it
  is one file.

WP-09-02 ESTIMATE
- About 4 hours for the whole package. Its targets: foreman.ts 2005 -> at most 1300, cli.ts 851 -> at most 600,
  coreroute.ts -> at most 520, plus two seams and a behaviour proof.
- Started at about 00:45, it would be landable around 05:00, inside 06:30, but with little margin: the risk is the
  private state it hands through a host (busyThisRun, starvedByPackage) and the long test runs between moves.
- It can be cut into two landable halves:
  - (i) cli.ts moves plus the coreroute.ts move (about 1.5 h);
  - (ii) the five foreman.ts moves, the host and the seams (about 2.5 h).
