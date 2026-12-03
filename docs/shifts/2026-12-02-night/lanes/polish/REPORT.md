Lane polish, night of 2 Dec 2026: REPORT (round 1, 03:00-03:50)

Packages: WP-04-08, WP-10-02, WP-10-01 all LANDABLE, as three separate file sets.
Note: I built all three before ending the turn, instead of stopping after the first. The file sets do not overlap, except
that engine/tools/selftest.manifest.tsv and selftest.weights.tsv carry rows for both 867 (WP-04-08) and 890 (WP-10-01).

== WP-04-08: rink skins say what the caption says
Acceptance
- Red first: FAIL rink.voice_reworded (SCRIPT ERROR: begin expected 1 argument; the case's begin(cart, {"skate": false}) has no
  match on main, so the run stopped before its reworded rows were read).
- bash engine/tools/selftest.sh rink.voice: PASS rink.voice_none, PASS rink.voice_none_window, PASS rink.voice_reworded
  (rows voice / voice_none / voice; carves on a hard turn: skate on 2, skate off 0). met
- core.rink.: 18 passed, 0 failed (booth.match said=30 of lines=30, so hokej's sound did not change). met
- base.lines: before the fixture moved, FAIL lines_undeclared and lines_own_6001, because the base grew by 4 lines
  (captions +2, hud +2). I moved the pins in 853 (6193->6197, 5693->5697): 6/6 PASS. Behaviour change, named.
- rink.template 2/2 PASS. tl pack check: robot_soccer 14/14, hokej 17/17, arsenal_hockey 20/20, all exit 0.
- Not run: tl check --tier full --only packs (the gate lane holds the full tier tonight). I ran the per-pack checks in its place.
Files: engine/cores/rink/audio/rink_audio.gd (begin opts.skate; booth: "line_reworded" -> text only),
  engine/cores/rink/audio/review/voice_none_case.gd, engine/tools/selftest.d/867-rink-voice-none.sh,
  engine/tools/selftest.d/853-base-lines.sh, scripts/hud/captions.gd + scripts/hud/hud.gd + scripts/main.gd (begin call)
  in templates/rink_game, packs/hokej, arsenal_hockey, robot_soccer (identical lines),
  packs/robot_soccer/data/view.json ("skate_sound": false), engine/packs/lineage.json (4 fork pins re-pinned: the source
  moved only by the identical lines), selftest.manifest.tsv / weights.tsv (867 rows).
- I also edited the template's main.gd, which the plan does not name for that line. Without it each pack would gain one
  own line and the copies would drift.
Behaviour: robot soccer no longer speaks a line whose words its skin changed, and it has no skate loops or carve.
Hokej and arsenal are unchanged. Nobody has listened to it yet: the owner's ear is still owed.

== WP-10-02: room under the size budget in Create
- create_build.gd 599 -> 516 lines (budget 520). met
- selftest.sh create. on main and on the branch: the same 32 PASS lines (diff empty). met
Files: engine/ui/create/create_build.gd, engine/ui/create/create_games.gd (+.uid), engine/ui/JOURNAL.md (first entry).

== WP-10-01: ui.census
- Red first: --baseline=none at both sizes gives FAIL ui.census.focus 131 of 140 (create.idea Go among them) and
  FAIL ui.census.default_focus 16 of 19 (every Create screen). Also small 6, overlap 9, outside 0. These are in the journal.
- selftest.sh ui.census: 5 PASS, and 5 PASS again on a second run with the same counts. met
- The code differs from the plan: a headless window is 64x64 whatever --resolution says, so the case takes --view=WxH
  and sets root.size.
- Overlap is a box rule. 8 of its 9 hits are texts under create.sheet's open sheet, and 1 is My games' full-width page
  line against Older. They are not texts you can see overlapping.
Files: engine/ui/census/{census,screens,census_case}.gd (+.uid), baseline.json, engine/tools/selftest.d/890-ui-census.sh,
  manifest/weights (890 rows), engine/ui/JOURNAL.md (second entry).

== Gates
node devx/bin/tl.mjs check --tier fast: exit 0. arch 13/13, assets 4/4, cards 3/3, devx.test 332 pass 0 fail 1 skipped,
foreman.typecheck clean, lineage 4/4. The first run FAILED lineage: those were the 4 fork pins, now re-pinned.
Full tier not needed: no kernel, kit, rig, style or seed file was changed.

== Questions
1. lineage.json is shared. The robot lane may also re-pin robot_soccer's forks tonight, so whichever lane lands second
   recomputes the pins.
2. I made no claim in .claude/sessions.json, because it lives in the main checkout.
3. engine/tools/ui.sh selftest (the ui context's rule) was not run: it reports "could not run" in a worktree (plan F14).
== Next three
WP-10-03 (the hockey family's cards), the census learning covers and text extents (overlap), then WP-10-06 (Create's waits).
