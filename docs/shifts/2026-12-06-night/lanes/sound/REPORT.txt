Lane sound, night of 6 Dec, round 4: WP-04-09 shake in screen terms (kernel API 1.40, API.md section 38)

Acceptance (plan 04, WP-04-09)
- red first: block 723 before the method: FAIL shake.share / shake.subject / shake.old ("Nonexistent function
  'shake_share' in base 'Node (TLCameras)'") (red-723.txt).
- bash engine/tools/selftest.sh --block=723, alone and as the gate runs it (TL_QUIET=1): PASS shake.share (near 0.0933 m
  = 0.02 * 2 * 5 * tan 25; far 0.2798 m; ratio 3.000), PASS shake.subject (at the view's subject 20 m away 0.3730 m;
  no point and no subject: 10 m, 0.1865 m), PASS shake.old (shake keeps metres; a weaker shake or share inside a
  stronger running one is kept out), PASS selftest.manifest.
- node devx/bin/tl.mjs arch: PASS api-v1 (kernel API 1.40, 54 classes), api-index-fresh.
- kernel blocks that read cameras / shake / the ledger, TL_QUIET: 712, 714, 721, 722: 20/20 PASS.
- node devx/bin/tl.mjs pack check shield_wall (its shakes are shares now): lint, smoke, 49 bots (bot_feel ok), invariants
  PASS; hashes:shield_wall 52/52 as recorded.
- node devx/bin/tl.mjs check --tier fast: 6/6 PASS.

What a person sees: shield_wall-shake-share-20s.mp4 (bot_feel's drills: a light hit, a heavy, a block, a parry, a clash, a
wall splat, an evade, a KO; 720p, picture and sound) and its still. Godot crashed at exit after writing the 1200 frames;
the clip is whole (20.0 s).
- half-court's bot_feel line of the plan: not run (WP-04-06 waits for lanes rivals and easy).

Changed files
- engine/kernel/api/tl_cameras.gd: shake_share(share, frames, at = null) -> float, const SHARE_DEFAULT_DEPTH 10.0; shake()
  writes its ledger row and calls _shake (the old body, unchanged)
- new engine/kernel/feel/shake_share_case.gd, engine/tools/selftest.d/723-shake-share.sh; selftest.manifest.tsv (+3),
  selftest.weights.tsv (+1)
- engine/kernel/runner/manifest.gd 1.40; engine/kernel/API.md (header, section 12 row, section 32 ledger line, new
  section 38); engine/JOURNAL.md; docs/GAME-QUALITY.md line 71 (the house numbers as shares: 0.005 a tap, 0.025 a
  solid hit, 0.045 a crash); docs/generated/API-INDEX.md, API-V1.json, REPORTS.md
- engine/packs/shield_wall: data/feel.json "shake" (per moment: hit_big 0.021, parry 0.015, clash 0.018, guardbreak
  0.015, splat 0.038, phase2 0.026, ko_fall 0.018: the old metres at the play camera's usual 7.3 m), scripts/sound.gd
  shake(), scripts/show.gd's seven shake calls through it (measured at the blow)

Behaviour: shield wall's shakes are the same at the usual camera distance and now scale with it (a wider gap, a farther
camera: the same share of the screen). shake() is unchanged for every other game. No state hash moved (drawing only).
Code vs plan: the plan grew ex_feel_ledger by a scene; a headless case script (as 716 / 722) measures the offsets
directly, and the ledger example's pinned 14 rows stay as they were. Biplane, half-court and karts keep metres for now.
Questions: none.
