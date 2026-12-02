Lane foreman, night of 2 Dec, round 1: WP-09-01 + WP-09-06

OUTCOME
WP-09-01 the ledger tells the truth: MET
- node --test devx/test/ledger.test.mjs: 15 pass, 0 fail with TL_SITE_DIR=<main>/site. Without it, 14 pass and 1 skipped:
  the worktree's own site/ holds only the two marble jobs, so the colosseum case skips and says why.
  New cases: runningMs red-first (47 min, while runMs is over 9 h), open span ends at the last event that is not a
  comment or an answer, landed/firstLand/change medians/waste/revise/thrown, no cache figure gives null, end stages and
  machine faults (cause + verdict flags), readCritic, a run with no token figure, real colosseum-1122-1.
- tl ledger: last line {"schema":"tl.devx/1","cmd":"ledger","ok":true,"exit":0}. tl ledger --critic: same last line.
- Main-site figures compared with the plan:
  colosseum-20261122-1 runs 46m41s (plan: 46 to 47). Total running time 693m33s over 15 logs (14 real jobs + the 2 s
  fixture; plan: 690). Builder spend 22.47M weighted in 95 package runs; job level 5.58M; never merged 3.82M (17 %);
  revise 6.90M (31 %); thrown away 0.71M (3 %). Plan: 22.5/95/5.6/3.8 (17)/6.9 (31)/0.7 (3). Critic: 7 ok of 67 looks;
  slop 25 of 28 under 0.6; house_game 16 of 17. Every figure is within 5 % of the plan.
- Plan vs code: 4 builder runs carry no token figure (3 refused at 0 ms, 1 planner killed on timeout). They are left
  out of the sums and counted as unmeasuredRuns, and the summary line says the sums are floors. They are not treated as
  zero, and they do not null the whole job. That is what makes the plan's figures reproduce.
- firstLandMs is read as job running time up to the first promotion, not the sum of builder durations (parallel runs
  would count twice).

WP-09-06 a stale Foreman build cannot start a job: MET
- npm run build && node dist/cli.js probe --adapter fake: "build       ad4c4cbef94e 2026-12-02T22:21:37.444Z (fresh)", exit 0.
- node --test dist/test/buildstamp.test.js: 4 pass, 0 fail. This includes a copied dist next to a changed src,
  started as a process: `run` exits 2 with the line, and `probe` warns and shows (STALE).
- By hand: a blank line added to src/paths.ts, then `node dist/cli.js run fixtures/job-paddle --adapter fake` printed
  foreman: this build is older than its source (built 2026-12-02T22:21:37.444Z, 1 source file(s) changed since): run "npm run build" in foreman/
  and exited 2. The edit was undone. fixtures/job-paddle does not exist in the tree; the refusal comes before the job
  is read.
- Reading of the plan: the hash covers src/**/*.ts without src/test/**. prompts/ and data/ are excluded, read like
  "do not hash node_modules or dist": they are read live and never built.

GATES
- npm test (foreman, slot.sh k=1): 568 tests, 562 pass, 0 fail, 6 skipped. Baseline before edits: 564/558/0/6.
- tl check --tier fast: PASS arch [12/12], assets, cards, devx.test [284/284] 283 pass 0 fail 1 skipped,
  foreman.typecheck tsc --noEmit clean, lineage. ok:true, exit 0.

CHANGED FILES
devx/lib/commands/ledger.mjs, devx/test/ledger.test.mjs, foreman/package.json (build and pretest now stamp),
foreman/src/cli.ts (861 -> 851 lines: printProbe moved out; one gate call; one runJob line),
foreman/src/buildstamp.ts (new), foreman/scripts/write-build-stamp.mjs (new), foreman/src/test/buildstamp.test.ts (new).
STANDUP.md, REPORT.txt.

BEHAVIOUR CHANGES
- tl ledger's default table now has these columns: job, outcome, end, run (running time), landed, 1st land, waste%,
  revise%, weighted, model. The old columns moved to --wide, which also adds turns and the CLI version. --critic is
  new. All old JSON keys are kept; new keys are only added; the schema stays tl.ledger/1. The --home output is unchanged.
- Foreman: new, redesign, plan, run, resume, change, phase, rebase, place, world-edit and critique exit 2 on a stale or
  unstamped build (TL_FOREMAN_STALE_OK=1 lets them through). Other commands warn on stderr. `run` prints
  "foreman  build <12> <builtAt> (fresh)" first when not --quiet.
- Area 08: the Home's command bar shows the stale line instead of running old code.
- The main checkout's dist (unstamped, built 1 Dec) must be rebuilt with `npm run build` after landing. Until then the
  old dist has no check at all.

QUESTIONS
- contracts/JOB.md does not name dist/BUILD.json or the exit-2 refusal. Should the Director add them?
- arch.baseline lists cli.ts at 861; it may be lowered to 851.

NEXT
WP-09-03 (measures kept), WP-09-05 (fake engine parity), then WP-09-07/09 after checking their WP-09-02 dependency.
