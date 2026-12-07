LANDABLE: R1 (lane rules, night of 6 Dec): every engine sound file registered (ASSETS.md amendment of 2026-12-07)

Acceptance
- tl assets check --static: PASS manifest "825 assets (785 audio), schema ok"; files "787 foreign files present, hashes match";
  budgets PASS; hygiene "787 registered, 2 files in owner dirs, 785 sound files in engine audio dirs, no executable content".
- Red first (r1-red-proof.txt): stray engine/kernel/audio/x.ogg -> FAIL hygiene "engine/kernel/audio/x.ogg: sound file is not
  registered in the manifest" (exit 1); one byte flipped in goal_v0_s100_t0.ogg -> FAIL files "engine.audio.goal_v0_s100_t0: hash
  mismatch" (exit 1); both removed/restored -> PASS. No sound file moved or changed (git status: no .ogg).
- devx.test 356/356 (1 skipped) across 28 files; new devx/test/assets-audio.test.mjs: 9 tests (path rule, checkOrigin, folder
  walk, red/green, changed byte, flac/MZ/link, budget reported once, all-or-nothing bulk add, committed manifest == disk).
- Gate step assets PASS 4/4. Fast tier PASS: arch 15/15, assets 4/4, cards 3/3, devx.test 356/356, foreman.typecheck, lineage 4/4.

What was built
- hygiene.mjs: isEngineAudioPath, findEngineAudioDirs (dot folders, node_modules, links not entered), checkSoundTree,
  checkOrigin (engine-owned audio may lie under engine/**/audio/; anything else there is refused).
- check.mjs: hygiene walks every engine audio folder; an unlisted sound file fails; registered files reported once.
- add.mjs: buildEntry + addAssets (bulk: one write, one check, all or nothing); addAsset is the one-item form, same wording.
- Registration: .tl/rules/register_audio.mjs (calls addAssets). Counted 785 = 49 bank + 316 sfx + 415 vo + 1 music + 1 crowd + 3 skate.
  All 49 bank files are byte copies of rink files (verified by sha256): tool "copy of engine/cores/rink/audio/<path> (sound bank,
  WP-04-04)", author thirdjam. Rink sfx/music/crowd/skate loops: tool engine/tools/arena/audio_bake.py, author thirdjam; vo:
  engine/tools/arena/vo_bake.py, author thirdjam; skate/noise_pink_bp2450.ogg was synthesised offline by audio_bake.py: author engine.
  All source imported, license owner. Ids engine.audio.<stem>, engine.rink.<folder>.<stem> (lower case; no collisions).
- budgets.json: audio maxBytes engine 1 MiB (largest 660,883 x1.25, rounded up), pack 1 MiB, player_pack 512 KiB; derivation line added;
  engine owner total unchanged (512 MiB covers 13,170,482 bytes).
- gate step assets paths += engine/**/audio/**, devx/lib/assets/**.

Changed files: assets/manifest.json, assets/budgets.json, devx/lib/assets/{hygiene,check,add}.mjs, devx/lib/gate/steps/assets.mjs,
devx/test/assets-audio.test.mjs (new), lane STANDUP.md, r1-red-proof.txt, REPORT.txt. No behaviour change in any game; no hash moved.

Notes and questions
- Reading: only sound-extension files in engine audio folders are assets; rink_audio.gd, audio.json, review/*.gd beside them and
  .import sidecars are left alone (the .gd ban of assets/<owner>/ cannot apply there as written).
- contracts/assets.schema.json origin description still says "inside assets/<owner>/" (Director's file).
- One honesty note: my first unit run of assets.test.mjs ran its Godot scan test outside slot.sh (2 short headless kit scans).
