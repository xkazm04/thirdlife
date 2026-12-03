Lane ladder, round 8: WP-05-06, the kart half (the bot sheet's names and a data check). Tree at 69049a34 plus the edits below.

Change:
- scripts/main.gd:
  - New BOT_KEYS: the 21 keys scripts/bot/brain.gd reads from a level (found by grep of p["..."] and p.get("...")).
  - New _check_bot_keys(), called right after reading data/bots.json. It push_errors on a level key the brain does not
    read. `mates` is skipped.
- data/bots.json: deleted `shadow` and `aerial` from the three levels. Nothing read them.
- tests/bot_bots.gd: per level, `idle_max_f` (the longest stretch one rival stands under 1 m/s while live) and
  `verbs_min_per_min` (the rarest given verb a live minute, three rivals together; demolition counts only where
  demo_chance > 0). The result gains `metrics` with the worst level of each. Reported, not judged: ok is unchanged.
- README: two lines.
- kart version unchanged (0.2.1): no play changed.

Red first: with the check in place and the keys not yet deleted, `tl.sh smoke --pack=engine/packs/bumper_kart_football
--frames=60` gives smoke.no_script_errors false, "6 errors in 60 frames". They are "data/bots.json: level '<rookie|pro|
allstar>' has the key 'shadow'" and the same for 'aerial'. Then I deleted the keys.

Proofs:
- One-pack gate in place: `tl pack check bumper_kart_football` gives found 11, completed 11, all PASS. Every hash equals
  round 7's run at the same main: bot_smoke_match 6d5f26f068ffee8d@19621, bot_bots 86158993c6c9b6bc@23223, smoke and
  invariants 8014bc8bf99c3228, and the other seven. So the removed keys were never read, and the test only reads.
- Block 910 (kart.gym, kart.contact, manifest): PASS.
- Fast tier (slot k=1): exit 0. arch 13/13, devx.test 333/333 (332 pass, 1 skipped by the environment), lineage 4/4,
  assets, cards, foreman.typecheck.

Figures (bot_bots, one deterministic run, p1 idle, 2 live minutes a level; reported, not judged):
| level | idle_max_f | verbs_min_per_min (rarest given verb) | still_share |
|---|---|---|---|
| rookie | 79 | 1.5 (flip, 0.5 a bot a minute) | 0.075 |
| pro | 46 | 0.5 (demolition) | 0.019 |
| allstar | 33 | 0.5 (demolition) | 0.018 |

Against the plan's T4 (no rival still more than 120 frames; every given verb at least twice a live minute):
- Stillness is inside the bound at every level.
- The rookie flip (1.5) and the pro and allstar demolitions (0.5) are under 2 a minute. These are findings for WP-05-10,
  not bounds. A bound now would be a red gate with no package to fix it.

Changed: engine/packs/bumper_kart_football/{scripts/main.gd, data/bots.json, tests/bot_bots.gd, README.md}.
Behaviour change: an unknown key in data/bots.json is now a script error at setup. No hash moved.
Next: the half_court half of WP-05-06 (tests/support/sheet.gd and three bot_sheet_<level>.gd, in the manifest). I am
starting it now. If it cannot be landable by 06:30, I stop at a clean point and say so.
