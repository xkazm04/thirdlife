Lane polish, night of 2 Dec 2026: REPORT (round 2, 03:54-04:13). Round 1 (WP-04-08, WP-10-02, WP-10-01) landed in ac2aed0f.

== WP-10-03: the hockey family's cards say only true things. LANDABLE
Red first (main): FAIL rink.card_words.<copy> in all four copies, 18 findings each: 6 pad-label lines
(ENTER / A, ESC / B, ESC / START, R / VIEW, OR A, OR A CLICK), the CHANGE A RULE and CONTROLS rows disabled, the "kept for
the next time" line, "HOME: click -> ''", and screen.gd not opening a person's HOME at rookie.
Acceptance
- selftest.sh rink.card_words: PASS for template, hokej, arsenal_hockey and robot_soccer (76 strings painted each). met
- rink.template: PASS (42 files equal hokej's), plus rink.template_bots. met
- base.lines: 6/6 PASS, same as main. Every edit replaced a line in place and the template's line count did not change. met
- hokej.: hud_rules, hud_layer, pause_own, pause_frame and level_record all PASS. met
- tl.sh lint --pack=engine/packs/robot_soccer: exit 0. met
- Not in the plan but run: rink.voice 3/3, core.rink.booth 4/4; tl pack check robot_soccer 14/14, hokej 17/17,
  arsenal_hockey 20/20 (all exit 0).
Gates: node devx/bin/tl.mjs check --tier fast exits 0 (arch 13/13, assets, cards, devx.test 332/0/1, typecheck, lineage 4/4).
Changed: scripts/hud/{front,pausecard,flow,screen}.gd in templates/rink_game, packs/hokej, arsenal_hockey, robot_soccer
(the same lines in every copy; robot_soccer's own sport words are untouched), engine/templates/rink_game/README.md
(the card descriptions follow the code), engine/packs/lineage.json (robot_soccer's front, pausecard and flow forks
re-pinned: the template moved only by the lines that are identical in every copy), new
engine/tools/selftest.d/891-rink-card-words.sh, and 891's rows in selftest.manifest.tsv and selftest.weights.tsv.
Behaviour changes
- On HOME a click starts the match at the lit level. A click on a level chip also starts at the lit level, because
  the frame passes a click without its place. This is the risk the plan named.
- In the exe, a person's HOME opens with ROOKIE lit, unless a level record put a level in place (hokej_level meta).
  Headless runs never build the card, so no hash, bot or golden moved.
- The pause card has three rows: RESUME, RESTART, QUIT TO MENU (keys: 0 resume, 1 restart, 2 leave).
- Footers name only keys the frame passes a paused pack. The end card says R REMATCH and ESC PAUSE, QUIT.
Deviations from the plan
- The plan's banned word "START" is narrowed to "/ START". The title's own footer says START as the action of Enter
  and a click.
- The case reads the copy's screen.gd text for the rookie default, as the plan allows. I have not looked at HOME in a
  window or in the exported game: no tool I found drives the exe's dungeon to HOME with a still. The owner should look
  through the exe's Dungeons, opening hokej.
- I wrote no journal entry: templates have no journal of their own.
== Questions
1. WP-06-10 (the sport's words into skin.json, tl base sync) has not landed. When it does, it rebases on these lines.
== Next three
WP-10-05 (seven dungeons declare their controls and levels), lowering the census overlap count once it learns covers,
WP-10-06 (Create's waits).
