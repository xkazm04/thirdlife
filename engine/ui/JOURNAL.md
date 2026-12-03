# N6 journal (designer panel)

Resume point. Newest entry last. Times are CEST from `date`.

- 01:25 start. Read the brief, JOB.md, N3 report, the marble job, STYLE, host.gd's windowed worker, the fake adapter.
- 01:31 ui/job_model.gd (reads job.jsonl itself, tolerant of a torn tail), ui/foreman_door.gd + ui/foreman_run.mjs
  (the door: one detached node process runs the Foreman steps in a chain and logs to <jobs root>/_ui_logs/).
- 01:35 ui/panel.gd (list + sheet, built in code, colours from style/style.json), ui/host.gd + host.tscn, tools/ui.sh.
- 01:37 first capture on the real site/ root (read only): the panel drew on the first run. Looked at it: list of 5 real
  jobs, marble Build with 3 packages, question + answer, 6 thumbnails. The first marble job shows as `stalled`
  (a real dead Foreman).
- 01:39 ui/selftest.gd: 61 checks; 4 failed on my own wrong expectations (core_run is 309.2 s not 313.6; 2 of 3 at
  event 60; 11 dirs; ints come back as floats). Fixed the expectations after recomputing each by hand.
- 01:40 ui/fixtures/make_fixtures.mjs (seven display states cut from the real marble log into site/_work/n6/fx) and
  make_fake.mjs (fake-adapter script: pack_min in two packages, with `params`; flags file). Pre-check of the chain
  approve -> plan -> run -> change through ui/foreman_run.mjs on the real runner (snapshot4): exit 0, 73 events,
  two promotions (site/_work/n6/precheck, deleted later).
- 01:42 captures of the empty list and the real marble job (site/ root, --readonly): looked at each.
- 01:43 ui/drive.gd: the live session through input events only. First run passed end to end in 160 s: describe,
  approve, mid-build, done, change request, second promotion, slider drag writes balls 9 -> 3 (valid JSON).
  Proof: site/_work/n6/live_shots/live_proof.txt.
- 01:46 looked at the fixture captures. Found and fixed: a stalled job kept counting time (now it stops at its last
  event); the tune label column was too narrow; "Foreman not found" was printed twice in the list; the enlarged
  picture never showed (its box had size 0: now sized by hand in _fit).
- 01:48 ui/PATCHES.md (kernel input polls the keyboard: three exact patches, none applied, none run).
- 01:49 second live session (live2): a builder's question answered in the panel, the session's own Foreman killed
  mid-run -> the row turns `stalled` in 3.6 s -> Resume -> done; a second game discarded. Passed in 80 s.
- 01:52 selftest now also checks the command lines each button starts (69 checks). 720p captures looked at.
- 01:53 the REAL hockey job (read only) taught two things: a builder's question can be open while the job is still
  `running` (other packages go on), and `foreman answer` refuses while a Foreman holds the lock. The list chip now
  says `question` whenever one is open, and the answer field is disabled with the reason until the job pauses.
- 01:55 drive: also clicks a picture (enlarge, close), the notes fold, and the "let it change core" choice.
- 01:56 mistake: a sed that should have added --quit-after to tools/ui.sh failed, so `ui.sh open` opened two windows
  that waited for Esc. Closed them by pid (48088/110804 and 106456/42964, all mine, found by their command lines).
  ui.sh fixed with an edit; `TL_UI_QUIT_AFTER=150 ui.sh open` now exits 0 by itself.
- 01:57 live2 passed again (134 s), now with the "let it change core" choice clicked in the list: the answer became a
  change request for core, outcome made.
- 01:58 final run of live (session 1) passed in 88 s, with the picture and notes clicks. Then this session stood
  still until 09:06 (no tool call ran in between; nothing of mine was running: checked by command line at 09:07).
- 09:06 Director's message read. All static captures retaken with the final code (20 pictures, 44 s, one window at
  a time). selftest: 69 passed, 0 failed.
- 09:07 the real hockey job is done: captures 16 (Build) and 17 (Change) on site/ read only, no code change. Its
  first change request shows `failed` and the second `made 0.1.1`; checked against job.jsonl (job_state failed at
  event 279, promoted 0.1.1 at event 330): the panel is right.
- 09:08 ui/captures/sheet.png built (39 captures) and looked at. Known and not fixed: on a stalled job the Change
  field is enabled and the section head still says "1 in flight" while the row's chip says "no foreman" (capture 14).
- 09:09 final process check, report. RESUME POINT: nothing is running; the work is complete as reported.

# E1/E2 journal (the workbench and the game sheet, night of 19 Nov, lane editor)

- 00:05 brief read; today's panel captured on the seven fixtures (lane stills/today). Registry: wizard-flows,
  templates-scaffolding, review-before-commit, conversation-orchestration. DESIGN.md in the lane folder.
- ui/editor/editor_model.gd: the one model (sentence, recipe, answers with who gave them, footprint, lot, checks,
  request, draft). ui/interview/*.json (tl.ui-interview/1): one per recipe card plus none.json; every proposal is
  one of its options and has a reason (selftest).
- ui/editor/workbench.gd (+ look.gd, village_map.gd, scale_strip.gd, workbench_row.gd): idea, recipe chip with the
  words that matched, questions with proposals, village map from boot/village.json (drag, wheel / Q / E to turn,
  Close up), named checks, walker scale strip, request bar, Build it through foreman_door.new_game.
- panel.gd is size-ratcheted at 1325 lines: the workbench row is made by editor/workbench_row.gd and tells the host
  through `action_started("workbench", "")`; panel.gd changed by one line.
- ui/editor/game_sheet.gd (E2): a workbench game opens in it when selected (draft found by the job's sentence).
- ui/fixtures/make_fake.mjs: its plan had no PLAYER CHECK line, which the Planner refuses since P10; the fake live
  path could not plan. One contract line added; `ui.sh live` passes again (87 s).
- `ui.sh editor` (drive.gd `_editor`, `--slow` for a clip, `--no-build` to stop at the brief): ok in 61 s.
- (round 2, 01:31-) E3: change a decision from the game sheet (Decided lines -> option chips -> the lot refits, the
  current ring dashed -> Send the change through door.change; the draft keeps `changes`; a made change becomes
  decided). Drive: big ice -> standard, change made, 92 s. Drive now reads back each chip answer.
- E4 look pass by Astra (Codex, session 01a1f140-8552-7913-9cc6-7026c7570d86, 231,058 tokens): look.gd, Archivo
  font (OFL, fonts/OFL.txt), presswork.gd, workshop_art.gd, map_landscape.gd, drawing in village_map / scale_strip,
  styling lines in workbench / game_sheet. village_map.gd went to 659 lines: its state and helpers moved to
  map_base.gd (village_map extends it); ten screens re-captured after the split and checked by eye.
- Archivo loads imported when the editor has imported it, else from the .ttf directly; the two render with slightly
  different letter spacing (Astra's own captures are the direct path: stills/look-pass/after-astra-raw/).
- (round 3, 02:14-) The lost chip click: reproduced with `ui.sh chips` (retype the idea, click a chip; 7 lost of 1740
  clicks). Logged in the lost cases: one mouse motion between the drive's press and release at global (160, 90) =
  the real OS cursor (160, 1530) minus the window position (0, 1440); it clears BaseButton's pressing-inside, so the
  release emits button_up but not pressed. Drive-only: a real mouse is where its press is. drive.gd click_at now
  waits until the press is processed, then re-asserts its position right before the release: 0 lost of 900 clicks
  (15 x 60, under load from parallel drives). The chip rows' rebuild per keystroke was not the cause (rects stable).
- E5 the village board (editor/village_board.gd; map board mode in village_map.gd / map_base.gd; host --home;
  ui.sh open starts on it, --panel for the panel; ui.sh home drive; ui.sh chips).
- (round 4, 04:05-) E6 the lot into the world: kernel/world/site.gd `draft_lot` reads the workbench's draft for the
  job a site lot shows (<jobs root>/_editor/*.json by the job's sentence) and moves the walk's lot there with the
  player's ring (the landscape then draws pad, fence and path there; the walk's pad height stays). Report keys
  `lot_from`, `at`. Selftests: ui.selftest (draft_lot) and selftest.d/480-editor-lot.sh (site.editor_lot).
- The first village tour put the workbench's lot on the river: the workbench never knew the river. editor_model now
  reads landscape.river (check "stands in the river", drawn on the map), bounds come from landscape.margin_m, and
  first_free looks further back. With the river checked no free place by the road holds the proposed 45 m hockey
  arena any more: the workbench says so, the home drive then picks a small bare rink (ring 32 m).

## Day of 19 Nov 2026 (lane editor: E2 in code, E1 placement with care)
- E2: the interviews live in the cards (`engine/cards/<card>.json` keys `interview`, `footprint`; `ui/interview/none.json`
  stays). `tl cards check` validates them (CARDS.md 2026-11-19, plus `variants`, option `stands` and `size.add`, named
  "awaiting CARDS.md" in devx/lib/cards/check.mjs). The workbench passes `--answers`/`--lot` to `foreman new` and the
  game sheet `--decision` to `foreman change`, as `json64:<base64>` arguments that ui/foreman_run.mjs decodes (a JSON
  double quote does not survive OS.create_process on Windows). kernel/world/site.gd `job_lot` reads `job_created.lot`
  first, then the draft (`draft_lot`). job_model.gd keeps answers, lot and each change's decision.
- E1: "Find a place" (editor/place_panel.gd) writes `tl.place-ask/1` under `<jobs>/_editor/place/`, runs
  `foreman place` (role `placer`, foreman/prompts/placer.md) through the door, and ranks the answer with
  editor/lot_scorer.gd: hard checks (fences, road, river, bounds, the gate-to-road spur crossing a fence or the river),
  soft points (walk, ground under the pad, spacing). The ask carries ten measured candidates with facts; the Designer
  chooses among them or proposes its own place; the scorer stays the judge. Fallback: the best measured place.
- Fit is by fences: every plot's and site's fence stands at r + 3.6 m (kernel landscape.gd, site/draw.gd); the editor
  wants 2 m between fences, 1 m off the road edge, 2 m off the riverbank (it had wanted 2 m between rings and fences
  crossed in the 3D village). The map draws fences where the world builds them.
- When nothing by the road fits, the automatic placement takes the best measured place anywhere and says so.
- Tools: `ui.sh place [--build] [--any-places] [--no-build] [--slow]` (drive), `ui.sh rank --ask= --answer=`.
- Round 2 (day of 19 Nov, after blend landed): the map draws games on footprint pads with spurs and entrance rails
  (no fenced circles; words say "between lots", "its edge"). "Find a place" asks the Designer only when the idea names
  a place (place_panel.gd PLACE_WORDS); otherwise the scorer's top three, worded from their facts, no model call.
  Every model call's figures go to `foreman new --place-calls` (job-level builder_run; tl ledger counts it). Drive
  flags: `ui.sh place --measured` (no place words, no call). The site has entrance rails instead of a round fence and a
  moved lot's pad takes the land's height at its new centre (kernel/world/site.gd `_base_terrain`, block 501).
- 2026-12-01 (challenge-2026-12-01 ui-A): a change ends by the Foreman's own boundary (foreman/src/changeend.ts, the
  Director's ruling of 27 Nov). ui/job_changes.gd folds the rows: the first promotion after a change makes it; a job
  ending without one ends it (done = not made, failed, cancelled), with the job's reason as `why`; a package's "NOT
  made" detail is a note, never the ending; a later change never closes an earlier one. It replaces job_model.gd's own
  loop (whose lowercase "not made" match never saw the Foreman's "NOT made", and which left a change ended done without
  a promotion "in flight": Create stayed on Changing, the panel said waiting, the game sheet "sent: in flight").
  create_model.change_note reads the outcome and `why` instead of sniffing job_reason. ui/fixtures/changes/endings.json
  is one corpus of endings that both create_ending_checks.gd (case corpus) and foreman change_endings.test.ts
  (changeOutcomes) read: a Foreman ending that changes breaks the Foreman test until the corpus and the UI follow.
- 2026-12-01 (challenge-2026-12-01 ui-B): Versions in Create. A done game of two versions or more has a Versions button
  (top bar); ui/create/create_versions.gd reads each promotion's window of the log (after the promotion before it, up to
  its own): what the person asked (their changes made in it), the Foreman's "what changed in v<n>" words, its balance and
  not-made lines once each, and who wins the hand check whose seq falls there (JobModel.HAND_WORDS). A change that ended
  unmade is a slim row in order. Each version on disk has Play (its own promoted folder) and Keep in menu: the person's
  dungeon row on that folder plus a pin in create.pins.json beside the list (tl.create.pins/1, {schema, pins: [{job,
  version}]}, unknown keys refused). create_build.gd `_follow_menu_row` now calls Versions.follow_menu: the row moves to
  the newest promotion unless a pin holds it (the row still on that version, its folder still there); Follow newest
  drops the pin. Read-only on jobs. Checks: create_versions_checks.gd (8, two guards), run by create_checks.gd.
- 2026-12-02 (night lane polish, WP-10-02): room under the size budget in Create. My games moved out of
  create_build.gd (599 -> 516 lines) into ui/create/create_games.gd, a RefCounted of static functions drawing on the page
  as create_juice.gd does; the page keeps one-line forwarders for open_games, _games, games_turn, move_to_base,
  open_game (and GAMES_PAGE). Node names, words and what the buttons do are unchanged: `selftest.sh create.` gives the
  same 32 PASS lines before and after.
- 2026-12-02 (night lane polish, WP-10-01): the screen census, ui/census/ (census.gd pure: scan + judge; screens.gd: 19
  screens a player of the exe reaches, Create from the fixture logs with a dry door; census_case.gd; baseline.json,
  schema thirdlife.ui-census/1), selftest block 890 (ui.census.small, .focus, .outside, .overlap, .default_focus, each
  at 1280x720 and 1920x1080). A headless window is 64 x 64 whatever --resolution says, so the case sets the root to
  `--view` (the plan said --resolution; the code wins). Day-1 counts, identical at both sizes, from `--baseline=none`:
    FAIL ui.census.small: 6 of 283 texts (menu key line 14.7 px and build tag 10.7 px at 720p; the results card's
         "new in the Home's build tools" and key line 13.3 px)
    FAIL ui.census.focus: 131 of 140 buttons (baseline 0; 1280x720): create.idea Stage/Body/Back; create.idea
         Stage/Body/MyGames; create.idea Stage/Body/Go; ... (every Create button: create_kit.gd _button sets FOCUS_NONE)
    PASS ui.census.outside: 0
    FAIL ui.census.overlap: 9 (8 on create.sheet: the open sheet lies over the pitch's cards, which the census does not
         know is a cover; 1 on create.games: the full-width page line's box meets Older's). Both are box geometry,
         not text seen overlapping; a later census may learn covers and text extents and lower the number.
    FAIL ui.census.default_focus: 16 of 19 screens (baseline 0; 1280x720): create.idea; create.drawer; ... (every
         Create screen: the page holds the focus itself, nothing on it to press or type)
  baseline.json holds these counts; a package that fixes screens lowers them in the same commit.
- 2026-12-02 (night lane polish, WP-10-06): Create's waits say what is happening. ui/create/create_wait.gd (words pure,
  drawing through the page like create_juice.gd). job_v2.gd adds design_roles (the roles of the job-level builder runs
  since the last brief, from the transcript name). Designing: Thinking says the room's step ("Finding the idea" ...
  "Finishing the pitch"), three step dots, LeaveLine, and History ("Your last designs took about N minutes", the median
  over the 8 most recently changed jobs, only from three that reached a brief, read once a job). Building: a bar and
  ProgressLine "1 of 5 parts built", EtaLine "Designer's guess: 1 hour. 8:57 so far." (kept fresh with the clock),
  LeaveLine "You can leave; find it in My games." (the plan's longer words put c5 at 81 words over the new budget of
  75); a retried part says "Building, try 2". A pause in a person's words (budget, busy, spend:, foreman error:; else
  "Paused." with the log's reason under it at 16 px). Play / Try it wait while the game they started runs ("Playing in
  the other window"; _poll gives it back). The idea screen with no Foreman: DoorLine, GO disabled. The pitch's estimate
  is time and parts, no tokens ("About 1 hour to build (5 parts)"): create.estimate.pitch moved with it. Budgets:
  designing 40, building 75. Case create_wait_case.gd, block 892 (create.wait.design .build .pause .launch .door).
