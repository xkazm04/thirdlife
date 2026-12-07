LANDABLE: WP-01-10 (lane easy; built night of 5 Dec, held at a0bbe724, finished night of 6 Dec). No API change.

Acceptance (plan 01, WP-01-10)
- tests/bot_first_level.gd seed 1: "bot.ok" true, "first match: all 6 checks hold" (no key = ROOKIE and the line names
  1 2 3; level_2 in the first 10 s starts PRO; level_3 at 0:0 past 10 s changes nothing; staged win -> ENTER: NEXT LEVEL,
  next plays it; 1 2 3 after the end; R tapped nothing, R held 45 frames one new match).
  Red first on main's half_court: ok false, first check "a fresh start is level 1, not ROOKIE (0)".
  Plan deviation: "level_2 at frame 700" is checked at the new match's clock 650 (the frame-300 pick restarts the clock).
- tl pack check half_court: 13 of 13 PASS, hashes 13/13 as recorded after accept.
- Ladder vs docs/ladders/half_court.json (20 seeds, par 2): rookie_newcomer 16 of 20 (80 %, 58..92; baseline 30 of 40,
  60..86): band at least 10 holds; rookie_idle 0 of 20 (baseline 0 of 40): band at most 5 holds.
- look.audit.half_court PASS (5 Dec); fast tier 6 of 6 PASS. Block 894 not re-run tonight (the full tier holds 3 of 4 slots); the pack check smoke loads the new pause-card rows with 0 script errors.

Half-court files changed: data/tuning.json (level 0, drill_level 1), scripts/sim.gd (levels_open, own sudden flag,
drill pins drill_level), scripts/main.gd (next on Enter, key-less t_win, hold-R restart, _new_match, pause-card rows),
scripts/view.gd (level line, end legend, NEXT BASKET WINS banner), tests/bot_first_level.gd (new), pack.json (0.2.2,
test added), README.md. Also devx/hashes/half_court.json.

Hashes moved (all accepted with this reason): two new actions (next, t_win) enter every run's input hash.
- Rows kept, only the hash moved: bot_gym_moves 9d7bdb99->2ca3424f, bot_ball_scenes 4184ed32->5c6448e6,
  bot_contact_timelines 2be785f4->9c47a47a (drills pin PRO), invariants.bot 9d7bdb99->2ca3424f.
- Play changed because frame 0 now runs at ROOKIE before the bots' frame-1 level tap: bot_match_auto e68500af->2323ccba,
  bot_match_rules 59b0ec19->2b04a610 (same verdict text), bot_playtest_newcomer b6a35330->e07a17c7, bot_sheet_rookie
  fe07bc33->0b61a147, bot_sheet_pro a333912a->f790f0cb, bot_sheet_allstar d669b705->23c6f383, smoke and invariants
  41504057->95be8196. Proof: a copy with level 1 gives main's bot_match_auto row exactly.
- New: bot_first_level 9097056d.

Still: wp01-10-start-half-court.jpg (ROOKIE  FIRST TO 11 / 1 2 3: LEVEL on its own line beside the score).
Not exercised by a test: the NEXT BASKET WINS banner (needs a 4:00 tie).
