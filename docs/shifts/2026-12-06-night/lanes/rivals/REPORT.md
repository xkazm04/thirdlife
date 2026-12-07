LANDABLE: WP-05-08 (half_court: harder rivals help each other; the pass answers it). Tree ada49141 (= main with
WP-05-07) + edits. Ledger: docs/ladders/half_court.ledger.md, section WP-05-08.

What changed
- S: brain split, a move: the defence and the state go to scripts/brain_def.gd (192 lines); brain.gd (418) extends it.
  Hashes equal before and after the move (pack check 3 and 4).
- E4 help: level key help 0 / 0.5 / 0.9, brain.help_d 7. On a drive past his own guard the nearest free defender (not
  the carrier's guard) steps 1.6 m in front of the carrier for 2 x think_f, once an episode.
- E5 open man: the man whose guard left to help goes to the nearest spot inside the arc on his side.

Where the code beat the plan (in the ledger)
- "Beaten" = his own guard is no longer between him and the rim. The plan's _beaten() (nobody within 2.6 m nearer the
  rim) almost never held at PRO/ALL-STAR (off-ball guards sag into the paint) and flickered for 1-2 frames.
- An episode counts once it lasts the defenders' react_f, and help answers on that frame. Answering at the plan tick
  got help on 4 of 8 drives at ALL-STAR (the tick came after the drive ended).
- A match has 0-3 beaten drives a side, so the sheet only judges help from 8 in one match. The read is 10 seeds.

Acceptance
- Help per beaten drive (sheets seeds 1-10, rivals): ROOKIE 0/13 (bound <= 0.1), PRO 18/26 (0.69), ALL-STAR 12/12
  (bound >= 0.7). Red first: 0 help code before (the counters read 0).
- Sheets PASS (seed 1 and seeds 1-10; tells 22-76 f).
- Band cells, tl ladder --compare docs/ladders/half_court.json, 20 seeds: pro regular 9/20 (26..66), allstar sharp
  3/20 (5..36), rookie idle 0/20, all in band. Rookie newcomer read 11/20 on seeds 1-20 and 19/20 on 21-40: 30 of 40
  together, the same as the baseline. Rookies never help, so the drop on 1-20 is the reshuffled RNG stream. No interval
  apart.
- Measurement gap: E5 has no ablation (no pronopass cell on disk), and E6 (offensive rebounds) was not run. A staged
  "drive past your guard" test was tried and dropped: a scripted drive beat a PRO/ALL-STAR guard 0-2 times in 5-20.
- Evidence for a person to judge: lanes/rivals/pro-help-8s.mp4 (0.7 MB) and pro-help-sheet.jpg (PRO, seed 7, frame
  2727: pip helps). The stills show a crowd at the rim, not a clear help; watch the clip.

Gates: tl pack check half_court 14/14 units PASS (lint fixed: the seeded rng and setup moved together); hashes accepted,
diff PASS 14/14; fast tier 6/6 PASS.

Hashes moved (WP-05-07 ledger -> now), why: help and the open man change the matches. smoke/invariants 8b14b403 ->
5c7f694b; match_auto 31b45e79 -> caa530e0; match_rules 19fb4a32 -> 23621422; playtest_newcomer 63d7aaa3 -> 9300ef5b;
sheet_rookie e5d88611 -> 11a42fdc; sheet_pro d5ad8cb9 -> 6d5f3e87; sheet_allstar 1c2b8197 -> 45cdc026; bot_bite
2458486f -> 108b0de0 (bites still in bounds: 19/20, 9/27, 4/25). Unchanged: gym, ball_scenes, contact_timelines,
first_level, invariants.bot.

Changed (half_court): scripts/brain.gd, scripts/brain_def.gd (new), tests/support/sheet.gd, data/tuning.json, pack.json
0.2.4, README.md; devx/hashes/half_court.json; the ledger. No kernel API.
