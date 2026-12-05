LANDABLE: WP-02-01 + WP-02-02 (lane look, night of 5 Dec 2026)

WP-02-01 the look audit
- bash engine/tools/selftest.sh --blocks=880-look-audit.sh --write-manifest: 13 passed, 0 failed (look.audit.fixture
  "sky_walls 1, flat_colors.far 2", look.audit.blind, eleven packs); PASS selftest.manifest (13 cases).
- lookaudit.sh audit --targets: exit 1, FAIL lines: biplane far 8; kart sky_walls 15, far 15, pack_meshes 688 over 528;
  duel and shield_wall crowd 0; half_court far 6; robot_soccer kit_parts 0, crowd 0. PASS: arsenal, hockey, hokej,
  parkour, seed_paddle.
- selftest bad.: 30 passed, 0 failed (30 listed). ex.: 18 passed, 0 failed (18 listed).
- Red first: the fixture's first smoke printed no audit line (it failed on a missing _pack_start, then passed); not a
  clean "no [look] audit line" red.
- The worker's line carries a "[worker 1] " prefix; the tools read it unanchored. Kart's real figure is 15 sky walls, not
  4 plus a sun: the side bands and the far pier silhouettes count too.

WP-02-02 the house look sheet
- looksheet.sh sheet: 20 PASS shot, PASS sheet; bands: PASS robot_soccer 0.93/1.04, kart 0.89/1.00, shield 1.10/1.02,
  parkour 0.94/1.04; FAIL half_court 0.60/0.75 (red first holds HUD off), biplane 0.95/0.77, hockey 1.38/0.47,
  seed_paddle 1.22/0.92; hokej, arsenal hall (no band). Exit 1.
- stats board 2: yavg 146.7 satavg 56.0 (the plan's figure).
- Still to look at: docs/shifts/2026-12-05-night/lanes/look/stills/house-before-sheet.jpg (tiles in
  engine/look/house/2026-12-05-before/sheet.txt). Eye notes per game: engine/look/JOURNAL.md.

Gates: tl check --tier fast PASS, 6/6 steps, 363/363 units.

Changed: engine/kernel/runner/worker.gd (+3, prints only with TL_LOOK_AUDIT), engine/style/tl_style.gd (+7, a private
colour counter), new look_audit.gd (+uid), examples/bad_sky, tools/lookaudit.sh, looksheet.sh, tools/look/{house.json,
audit_baseline.json}, selftest.d/880, manifest + weights, API.md section 16 paragraph, engine/JOURNAL.md,
engine/look/JOURNAL.md, engine/look/house/2026-12-05-before/.
No state hash moves (nothing in a run changes; no kernel API addition).

Code against plan: d01-challenge's strict style keys are on main (block 615 exists); tl.sh capture takes no window
lock, so looksheet.sh takes the driver's lock itself.

Questions: hockey (old 3v3) and seed_paddle fail the luma band because ice fills the frame; give them a row band with
a reason, or leave them as findings? (Left failing: the plan forbids tuning a band without a decision.)
