Lane polish, night of 2 Dec 2026: REPORT (round 3, 04:15-04:31). Rounds 1-2 landed (ac2aed0f, f34d4a3f).

== WP-10-06: Create's waits say what is happening. LANDABLE
Red first (main): FAIL create.wait.design (Thinking says "The designer is thinking" six times, no LeaveLine),
.build (no ProgressLine, EtaLine or LeaveLine), .pause (no PauseLine; the log's "3000000" was on screen); .launch and
.door stopped with a script error (no _play_pid on main).
Acceptance
- bash engine/tools/selftest.sh create.wait: 5 PASS (design, build, pause, launch, door). met
- bash engine/tools/selftest.sh create.: 37 passed, 0 failed (main 32 + the 5 new). met. The new budgets are in
  create.page's words line (designing 40, building 75; c5 now shows 75 words, designing 39).
- bash engine/tools/selftest.sh ui.census: 5 PASS, every count at its baseline (texts 283 -> 287). met
- block 892 --write-manifest: selftest.manifest PASS (5 cases).
Gates: node devx/bin/tl.mjs check --tier fast exits 0 (arch 13/13, devx.test 332/0/1, lineage 4/4).
Looked at in a window (stage.tscn --mode=stills, 1280x720): wp1006-designing.jpg, wp1006-building.jpg, and
wp1006-pitch.jpg are in the lane folder.
Changed files: new engine/ui/create/create_wait.gd (+.uid), create_wait_case.gd (+.uid), engine/tools/selftest.d/892-create-wait.sh;
engine/ui/job_v2.gd (design_roles), create_kit.gd (3 vars), create_design.gd (door line, designing, pitch estimate),
create_build.gd (building lines, pause words, the tile's "try n", launch keeps the pid, Play / Try it wait),
create.gd (_poll frees Play, the EtaLine clock), create_checks.gd (budgets), create_estimate_case.gd (the pitch's
expected text), engine/ui/JOURNAL.md, selftest.manifest.tsv / weights.tsv (892 rows).
Behaviour changes, and tests that moved
- The pitch's estimate leaves out tokens: "About 1 hour to build (5 parts)" (decision 8). Because of that,
  create.estimate.pitch's expected text moved from "About 1 hour and 1.8 M tokens to build (5 parts)".
  Model.estimate_words is unchanged.
- The create.page budgets moved as decision 9 says.
- A retried part reads "Building, try 2" instead of "Building again".
- A pause that is not a phase, a question or a quality hold now speaks a person's words, not the log's reason.
Where the code wins over the plan
- With the plan's words, EtaLine and the build LeaveLine put c5 at 81 words, over the budget of 75. They became
  "Designer's guess: 1 hour. 8:57 so far." and "You can leave; find it in My games."
- The history line says "under a minute" or "about 1 minute" when that is what the jobs took. Fake-adapter jobs
  design in seconds, and "about 1 minutes" was what the first still showed.
- .launch uses a dry door with a stand-in pid (this process's own, then a pid nobody holds). A real launch would
  start a second game process.
Not done
- engine/tools/ui.sh selftest (the ui context's rule) reports "could not run" in a worktree.
- No still shows DoorLine: the stills use a dry door. The case covers it headless only.
== Next three
WP-10-07 (the first phase pause is a playtest; depends on 10-02 and 10-06, both done), WP-10-08 (Create by keyboard),
and lowering the census focus count with it.
