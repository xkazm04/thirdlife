Lane sound, round 1: WP-04-01 the feedback ledger (TLFeel), kernel API 1.33

Acceptance (plan 04, WP-04-01)
- red first: block 721 before tl_feel.gd: FAIL feel.ledger_lint / _bot / _invariants (the pack asks API 1.33, the kernel
  had 1.32; docs/shifts/2026-12-05-night/lanes/sound/red-721.txt). The plan's "TLFeel not declared" red is the same
  absence seen one step earlier (the manifest check refuses before the script loads).
- bash engine/tools/selftest.sh --block=721: PASS feel.ledger_lint, PASS feel.ledger_bot (row_count 14, failed []),
  PASS feel.ledger_invariants, PASS selftest.manifest.
- bash engine/tools/selftest.sh --block=712: the 4 PASS lines; "case_count":12, "contact_count":13 unchanged.
- node devx/bin/tl.mjs arch: PASS api-v1 (kernel API 1.33: 52 classes, 805 members), PASS api-index-fresh (after
  tl arch --index; and uid-orphans after the import made tl_feel.gd.uid).
- node devx/bin/tl.mjs check --tier fast: 6/6 PASS (arch 15/15, assets, cards, devx.test 337/337, foreman.typecheck,
  lineage), units 363 found / 363 completed.
- neighbour blocks 711, 713, 714, 716, 717, 841, 842, 867: 30 PASS, 1 FAIL (feel.pushbox_invariants many_budget p50
  1.194 ms against 1.0, machine at 85-100 % CPU): see the budget line below.
- hash proof: 24 of 24 state_hash@frames equal, base (git archive 039df917, imported) against the branch: seed_wall
  smoke + 3 bots; hokej smoke + bot_match_hand, bot_rule_signals, bot_first_match; half_court smoke + bot_ball_scenes,
  bot_contact_timelines, bot_playtest_newcomer; shield_wall smoke + 11 bots (gym, the contact drills light hit, heavy
  hit, light block, light parried, clash, bash wall, KO, shield parry, first30, verbs). List: hashes-wp0401.txt.

Budget (plan risk: the row append in the hot path): ex_pushbox_lab invariants interleaved base / branch / base / branch
  under the night's load: p50 0.871 / 0.916 / 1.181 / 1.145 ms. No measurable cost; both sides miss the 1.0 ms
  many_budget when the machine is at 80-100 % (a game outside the lanes holds the CPU). Not conditional on TL_FEEL.

Changed files
- new engine/kernel/api/tl_feel.gd (+ .uid), engine/kernel/examples/ex_feel_ledger/ (pack.json, scripts/main.gd,
  tests/bot_ledger.gd), engine/tools/selftest.d/721-feel-ledger.sh
- engine/kernel/api/tl_context.gd (var feel_rows), tl_audio.gd, tl_audio_sound.gd, tl_cameras.gd, tl_vfx.gd, tl_hit.gd
  (one _row call each), engine/kernel/runner/manifest.gd (KERNEL_API 1.33), engine/kernel/API.md (header, section 31),
  engine/JOURNAL.md, docs/generated/API-INDEX.md, API-V1.json, REPORTS.md (tl arch --index),
  engine/tools/selftest.manifest.tsv (+3 rows), selftest.weights.tsv (+1)

Behaviour: none a player sees or hears. Every feedback call now appends one array to ctx.feel_rows (max 20000 per pack).
TLAudio.events, its keys and window are unchanged. No state hash moved (proof above).

Code vs plan: KERNEL_API was already 1.32 on this tree (WP-05-03 took it on 2 Dec), so the ledger is 1.33 and its
API.md section is 31 (30 is taken). TLVfx.attach also writes a burst row (it goes through _make, as the plan names).

Questions: none blocking. Next: WP-04-03 + 04 (staged in the lane's .tl/hold: sound_bank.gd, sounds.json with 54 cues,
49 thirdjam files 1.09 MB, the sound board, block 722), then WP-04-02, WP-04-05, WP-04-06.
