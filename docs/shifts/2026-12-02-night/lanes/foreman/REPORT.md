Lane foreman, night of 2 Dec: final round 8 (WP-09-11) and HAND-OFF for the verdict
Tree: n1202-foreman on main 699615f6. Landed tonight before this round, in order:
- 304002db: WP-09-01 + 06
- 797590ae: WP-09-03 + 05
- 76f7694c: WP-09-09 + 04
- 440e3238: WP-09-02 half 1
- 3ec943ff: WP-09-02 half 2
- a6bf1c54: WP-09-07 + 08
- fd76bb77: WP-09-10

ROUND 8: WP-09-11 the critic's gate is data, and it can be calibrated: MET in the ruled form
- New foreman/data/critic-gate.json (tl.foreman.critic-gate/1): threshold 0.6, notes_only []. This default changes
  nothing. designer.ts:
  - readCriticGate checks the file (unknown keys and a threshold outside 0..1 are errors);
  - critic() takes its threshold from the file (an explicit opts.threshold still wins);
  - allPass is computed over the items not listed in notes_only. A listed item is still scored and reported, and a
    note says "<item> <score> is under <t>: notes only (data/critic-gate.json), it does not decide the look".
- Red first: main's critic() (dist at 699615f6) ignores any gate. With slop 0 and everything else 0.8 the look is
  NOT ok, and it cannot be told otherwise (.tl/red11.mjs).
- Now: critic_gate.test.js 3 pass, designer.test.js pass, 0 fail.
  - Gate 1, the plan's red test: notes_only [slop] makes the look ok, and the notes still name the slop finding;
    with the default file it is NOT ok.
  - Gate 2: the file checks.
  - Gate 3: critique-set.
- `foreman critique-set --reports <entry,...> --groups <json|file> --out DIR [--gate FILE]`, in new cli_calibrate.ts
  plus one case in cli.ts.
  - It scores EXISTING looks only, per the Director's ruling: no look is filmed and no model is called. An entry is a
    dry critique's DIR or critique.json, a job's reports/critic-*.json, or a job dir (its newest look with scores).
  - It writes calibration.md and calibration.json:
    - a row per look: each item's score, ok as recorded, and ok under the gate file (items not in that look's rubric
      are not judged);
    - per item, each group's min / median / max (n) and whether the groups' ranges overlap;
    - the caveat that a small set proves nothing by itself.
  - --packs (filming new looks through packjob.ts) is NOT built. It refuses with a usage error naming why: it needs
    Godot and a model call per pack (decision 1). packjob.ts does not exist.
  - Demo on 4 real jobs of the main checkout's site/ (read only): .tl/calib-demo/calibration.md in my tree. The
    groups there are arbitrary (only to show the command), not a finding.

GATES (round 8)
- npm test (slot.sh k=1): 597 tests, 591 pass, 0 fail, 6 skipped (WP-09-10 was 594; +3 critic_gate). tl check --tier fast: PASS, 6 steps, exit 0.

CHANGED FILES (round 8)
foreman/src/designer.ts (critic and readCriticGate), foreman/src/cli.ts (one case, one import, one help line),
foreman/data/critic-gate.json (new), foreman/src/cli_calibrate.ts (new), foreman/src/test/critic_gate.test.ts (new).

===== HAND-OFF NOTES FOR THE VERDICT =====
What the night changed in the Foreman, in one line each:
- WP-09-01 tl ledger reports running time, landed versions, first-land cost, waste/revise/thrown shares, machine
  faults, end stage and models, plus --critic and --wide. Its main-site figures match the plan (22.47M in 95 runs,
  17/31/3 %, 67 looks with 7 ok).
- WP-09-06 every build is stamped (dist/BUILD.json). A stale or unstamped build refuses the eleven commands that
  spend or run the engine (exit 2); TL_FOREMAN_STALE_OK=1 lets a developer through.
- WP-09-03 hand tests, PLAYER CHECK bots and a base's tests are measures the builder cannot change after their merge
  (a base's tests from the start).
- WP-09-05 fixtures/engine-live holds the live runner's verbs.json; a test turns red when the engine's verbs move.
- WP-09-09 a lock held by a live process that is not a Foreman is stale; the identity comes from one Get-CimInstance
  call.
- WP-09-04 prompt sections come from one table and are checked (`prompts --sources`: 55 found). The house games'
  standings are data (houses.json). The reference copy refreshes API.md and docs.
- WP-09-02 foreman.ts 2005 -> 1272, cli.ts 851 -> 403, coreroute.ts 600 -> 487, moves only (same event logs), plus
  two empty seams.
- WP-09-07 a Foreman error pauses the job with its reason and a stack file; a killed builder run counts its tokens.
- WP-09-08 a runner the Foreman killed or could not start is tried once on a quiet machine, then is inconclusive
  (busy) or a real hang (quiet, reference passed); never a builder round for the machine.
- WP-09-10 a spend cap between a person's decisions (--spend-cap, --spend-factor, --change-cap). It is OFF unless a
  flag sets it.
- WP-09-11 the critic's gate is a data file (default unchanged); critique-set compares existing looks by group.

For the owner (decisions still open):
- Decision 3, the critic gate: one line in foreman/data/critic-gate.json, for example "notes_only": ["slop"].
  - Before deciding, run `foreman critique-set` on the looks of games he rejected and accepted, and read
    calibration.md.
  - The ledger (`tl ledger --critic`) already shows slop under 0.6 in 25 of 28 looks.
- Decision 5, the spend cap numbers: nothing sets them. The plan recommends a fixed cap (6 M before a first version).
  A person passes the flag; Create (engine/ui/flags/real.json, area 10) does not yet.
- houses.json standings (duel and hockey rejected 22 Nov, hokej accepted 24 Nov, six unplayed 30 Nov) are the plan's
  reading of STATE.md. The owner may reword them; it is one file.
- contracts/JOB.md (the Director's): dist/BUILD.json and the stale-build exit 2; "foreman error:" and "spend:" as pause
  reasons; the machine-fault notes.

Findings worth a look:
- WP-09-09: a Foreman run in-process from a host whose command line names neither cli.js nor foreman would read as
  stale. Only tests do that (two fixtures were moved). engine/ui/foreman_door.gd (area 10) still checks the pid alone.
- WP-09-08: a runner that does not exist (ENOENT) is reported at once as a setup fault, not waited on as the machine.
  The suite caught this: under tonight's CPU load the quiet-machine wait outran cli.test.
- The default --parallel 2 interleaves two packages' events differently from run to run (timing), so a byte
  comparison of two fake runs needs --parallel 1. Not a fault; a note for whoever builds the next log proof.

What was not evaluated:
- No real job, no paid model call, no Godot run tonight; everything ran on the fake adapter and fake runner.
- The plan's paid proof jobs (day 6) and the paid calibration (12 looks) are not run.

Next three for this area:
1. WP-09-12: a job starts from a house game on the rink core.
2. WP-09-13: the screen read at every promotion, through the promohooks seam.
3. WP-09-14: the builder's whole acceptance in one command.
Then the day-6 proof jobs with the approved budget.

===== ROUND 9: WP-09-13 the screen is read at every promotion (on main e9592083) =====
- Red first: on main no screen note exists (screen_facts test 2 finds none). Now screen_facts.test.js: 3 pass, 0 fail.
  quality, fake_parity and explain pass too.
- New src/screenfacts.ts:
  - keyTokens is one tokenizer for the design and the screen: W A S D / WASD, arrows, LMB RMB MMB, Space, Shift,
    Ctrl, Tab, Enter, single letters.
  - screenFindings lists each design verb whose key no still names, the controls' keys that no verb holds and the
    screen does not name, and "how to move" when movement_named is false.
  - readScreen is called through the promohooks seam, with the critic on:
    - up to 3 HUD-on stills of the first test (frame 60 and the job's capture frames; on the data-only path the one
      promotion picture), each a verify event;
    - one generate call, role screen_reader, with new prompts/screen-facts.md (facts only: keys_named,
      movement_named, win_condition_named, texts, clipped_text);
    - a report reports/screen-promotion<n>-s<seq>.json (tl.foreman.screen/1);
    - ONE note on the package re-opened last (the root on a first promotion), "[foreman] screen: the screen does not
      name move (W A S D), how to move (read from 2 HUD-on still(s) by a model, which can misread; <report>)".
  - Nothing is refused, no round is sent, and there is no gate.
  - An engine without capture --hud: the note "screen: screen not read: this engine films without the HUD".
  - A reader with no usable answer: the note says so. The critic off (--no-critic): nothing at all.
- foreman.ts: the seam call passes the context (first test, capture frames, runner verbs, data-only, owner); one
  line. generate.ts: role screen_reader. promohooks.ts: calls readScreen.
- Behaviour change that moved a test expectation: explain.test STATUS_DONE events 57 -> 58. A CLI run has the critic
  on, and the fixture engine films without the HUD, so the promotion now writes the one "screen not read" note. Named
  in the test's comment.
- Real jobs: one more small model call and up to 3 captures per promotion. The plan accepts this ("a note for a
  person"). Rollback is to empty the hook.
- Not proven tonight: what a real model reads from real stills. The proof is the scripted reader on the fake runner
  only (no Godot, no paid call).
CHANGED FILES (round 9): foreman/src/screenfacts.ts (new), foreman/prompts/screen-facts.md (new),
foreman/src/promohooks.ts, foreman/src/generate.ts (role name), foreman/src/foreman.ts (seam call, one line),
foreman/src/test/screen_facts.test.ts (new), foreman/src/test/explain.test.ts (events 58, with comment).
GATES (round 9): npm test (slot.sh k=1) 600 tests, 594 pass, 0 fail, 6 skipped (WP-09-11 was 597; +3 screen_facts). tl check --tier fast: PASS, 6 steps, exit 0.
