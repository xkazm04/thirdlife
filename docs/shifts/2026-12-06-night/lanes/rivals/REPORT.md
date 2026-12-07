LANDABLE: WP-05-07 (half_court: a reach you can see coming, rookies who bite). Tree 2f548e4d + edits (main and easy's
WP-01-10 merged). Ledger with every experiment: docs/ladders/half_court.ledger.md.

Acceptance
- Sheets PASS with the new bound (every rival reach/shove 20 f or more after coming into reach). Red first on main's
  brain: "a reach 3 f after coming into reach" (ALL-STAR), "4 f" (PRO). Now seed 1: tells 61 / 25 / 37 f (R/P/A);
  seeds 1-3 on 5 Dec: 24-57 f.
- Bites (E2): a match seldom has a bot fake into a hand (0-2 a sheet), so new tests/bot_bite.gd reads it: you walk at
  your guard and fake. Red first (main's brain): 0 bites, 59 fakes pressed. Now seed 1: ROOKIE 10/10, PRO 7/22,
  ALL-STAR 0/23 bitten (bounds: >= 0.5 ROOKIE, <= 0.25 ALL-STAR); seeds 2-3: 15/19 15/18, 7/24 7/24, 3/17 1/19.
- E0 (plan: new spot every 90 f) rejected: idle 412/368/385. E0b (90 f + a cut: never the spot he stands on) kept:
  idle 63-98 f on seeds 1-3, residual 302-318 f at PRO = a guard on a cornered carrier (gap 1.4 > reach 1.25). No idle
  bound. P1 and E3 not run (fake window 3 f and ALL-STAR aim 1.05: owner decision 2 open).
- F1 (found): bot_match_auto failed on a hand pop after the merge: a bot's queued post-fake shot fired as a jump
  out of hc_fake after its ball was stolen. Fix: a taken ball drops the bot's queued presses. Moved only match_auto
  and sheet_pro.
- Band cells vs docs/ladders/half_court.json (20 seeds, tl ladder --compare): rookie newcomer 75 % -> 17/20 (64..95);
  pro regular 50 % -> 11/20 (34..74); allstar sharp 5 % -> 5/20 (11..47, now inside 3-7); rookie idle 0/20. No interval
  apart. Perfect cells not read tonight; every half_court hash moved (rules changed).
- Clip (1.4 MB, 20 s) and sheet: lanes/rivals/rookie-bite-20s.mp4, rookie-bite-sheet.jpg (ROOKIE guard jumps at your
  fake). The 12.6 MB clip of 5 Dec is moved to .tl/ (deleted from the tracked folder).

Gates: tl pack check half_court 14/14 units PASS (hash step FAIL before accept); hashes accepted, `tl hashes diff`
PASS 14/14; fast tier 6/6 PASS (devx.test 355 pass).

Hashes moved (old -> new), why: rival rules (tell, bite, cut, F1) move every match-playing unit: smoke/invariants
95be8196 -> 8b14b403; match_auto 2323ccba -> 31b45e79; match_rules 2b04a610 -> 19fb4a32; playtest_newcomer e07a17c7 ->
63d7aaa3; sheet_rookie 0b61a147 -> e5d88611; sheet_pro f790f0cb -> d5ad8cb9; sheet_allstar 23c6f383 -> 1c2b8197;
first_level 9097056d -> 67336abc. pack_state "mind" gained mate_* counters, moving drill units at equal frames:
gym_moves/invariants.bot 2ca3424f -> 11415a0e, ball_scenes 5c6448e6 -> 3e2a137c, contact_timelines 9c47a47a ->
8219b371. New: bot_bite 2458486f.

Changed: half_court scripts/brain.gd, tests/support/sheet.gd, tests/bot_bite.gd (new), data/tuning.json (brain, bite),
pack.json, README.md; devx/hashes/half_court.json; docs/ladders/half_court.ledger.md (new). No kernel API.

Questions: view.gd blends hc_fake -> hc_block in one frame (area 03). WP-05-08 next: drafted (help, open man, brain
split); its blocker is reading "beaten drives".
