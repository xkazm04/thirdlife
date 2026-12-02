Lane home, night of 2 Dec 2026. Round 2: WP-08-08 (tree at main c815eb49). LANDABLE.
(Round 1, WP-08-01 + WP-08-02, landed as 167f7862 / merge e50a5c88.)

WP-08-08 The roadmap and the docs tell the truth
- Acceptance: node devx/bin/tl.mjs check --tier fast exit 0: arch 12/12, assets 4/4, cards 3/3, devx.test 299/299
  (298 pass, 0 fail, 1 skipped), foreman.typecheck clean, lineage 4/4. Met.
- docs/TWO-WORLDS.md
  - Status lines (3-5): no longer "Nothing in 'The Home' is built yet". They say M1 to M6 are built and the chunked
    terrain, residents and portals are still design. The [owner]/[proposal] legend is kept word for word.
  - Saving bullet (old :93, "the exe never saves"): since M1 the exe saves build.json and edits.jsonl to user://home,
    beside settings.json and trophies.json; the village plots are still rebuilt from village.json at every start.
  - Milestone table: M5 "built 27 Nov" (5bf91b05 to 81468247, both dated 27 Nov by git); a new M6 row (rules and runs,
    starters, share codes, assemblies, day and night; contracts/BUILD.md "Milestone 6"); a line for the body fix of
    30 Nov (merge 8fd076fc).
- CLAUDE.md:64 "roadmap M1-M6".
- engine/kernel/world/build/BUILD.md: the header names this week's new files (home_settings.gd, settings_case.gd,
  trophies_case.gd; blocks 769, 777). WP-08-04's files get added there when it lands.

Not touched: any [owner] or [proposal] line, contracts/*, docs/generated/**.
Changed files: docs/TWO-WORLDS.md, CLAUDE.md, engine/kernel/world/build/BUILD.md.
Behaviour changes: none (docs only).
Question: none. Next: WP-08-04 (arrive where you left, block 772), then the Director's pick.
