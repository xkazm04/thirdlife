LANDABLE: R4 (lane rules, night of 6 Dec): Foreman's fake runner knows lint.game

Acceptance
- foreman npm test: 598 pass, 0 fail, 6 skipped of 604 (594 before + 4 new tests in r4_lint_game.test.ts).
- foreman.typecheck: PASS. Fast tier: PASS (arch 15/15, devx.test 356/356, lineage 4/4).
- Block 960 (TL_QUIET=1): 9/9 PASS. No GDScript changed in R4.
- Red first: before the fixtures got the marker, the new check failed 10 tests in 5 files (cli, grow, phases x5, s1_bots_default x2, wp3b runner). These are the fake game.* packs that make neither call.

Built
- foreman/src/testing/FAKE-RUNNER.md: the fake's 31-line header, word for word, plus a lint.game section. fake-runner-core.ts goes from 600 to 574 lines (a 2-line pointer, the import, 2 lines for the call). The check comes after lint.size, as in the real lint.
- foreman/src/testing/fake-lint-game.ts (62 lines) mirrors lint.gd: same messages, kind layout, detail format, the one-argument test (TLVehicle's set_controls does not count), tests/ ignored. Marker FAKE_SAYS stands for both calls.
- Grandfather ids: read from engine/kernel/runner/lint_tables.gd (const GAME_GRANDFATHER) through REPO_ROOT, the same way the fake already reads contracts/pack.schema.json. No copy. Throws if the list is missing, so it never passes empty. No area law crossed: foreman reads engine files; kit/rigs/style are untouched.
- Fixtures given the marker: job-paddle and job-phases fake-builder.json (one comment line in the core package's main.gd); wp3b goodPack's main.gd and its fence override. The marker shares an existing line in wp3b so its 808-line size ratchet holds. My first cut added a line and arch failed.
- r4_lint_game.test.ts: the list is the real one (83 ids; held games are absent); one-argument rule and decoys; new / keys-only / both / FAKE_SAYS / grandfathered / non-game; the fake runner's lint report.

Changed files: foreman/src/testing/{fake-runner-core.ts, fake-lint-game.ts (new), FAKE-RUNNER.md (new)}, foreman/src/test/{r4_lint_game.test.ts (new), wp3b.test.ts}, foreman/fixtures/job-{paddle,phases}/fake-builder.json, lane STANDUP and REPORT. No engine file, no hash.

Note: a test on game.paddle_court passes only because that id is grandfathered. The fake job's pack id changes with the sentence (cli test: game.ball_paddle_walled_court); that is why the fixtures carry the marker rather than relying on the list.
