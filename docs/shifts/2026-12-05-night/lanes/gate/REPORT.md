Lane gate, night of 5 Dec: WP-06-07 a committed hash ledger (every bot's hash is compared)

WHAT IT DOES
- devx/hashes/<pack>.json (10 files, tl.hashes/1, one per game so lanes never collide): 261 rows
  "<16 hex>@<frames>" for smoke, every manifest bot, invariants, invariants.bot. Recorded from two
  separate `tl pack check` runs of each pack (main 039df917): every one of the 261 rows was equal in
  both runs, 0 unstable (221 of the 231 manifest bots are not replayed by invariants, so this was their
  first run-to-run check). A third run of parkour
  and the full step below agree again.
- Every packs run (gate step, tl pack check) writes .tl/gate-packs/hashes.observed.json and compares:
  moved = FAIL; new / gone / no ledger = notes; a ledger of another machine is not compared.
- tl hashes diff [--pack a,b] | accept --pack a,b --why "<reason>" [--new-machine] | show.
  accept refuses a partial (--test/--verbs) or failed run, needs a reason of 8+ characters, and
  writes it into the ledger's "why".

WHAT A LANE RUNS WHEN ITS LANDING MOVES A HASH
  node devx/bin/tl.mjs pack check <name>            (whole and green)
  node devx/bin/tl.mjs hashes diff --pack <name>    (read every moved row)
  node devx/bin/tl.mjs hashes accept --pack <name> --why "<why it moved>"
  then commit devx/hashes/<name>.json with the same reason. Kernel changes: --pack a,b,c.
  The Director: after landing a lane that changed a game, `tl pack check <name>` on main and
  `tl hashes diff --pack <name>` must be PASS [n/n].

ACCEPTANCE
- node --test devx/test/hashes.test.mjs: tests 9, pass 9, fail 0 (with packs + pack-cmd: 29/29).
- Red first: "a unit whose hash differs from the ledger fails the step" run against HEAD's step
  (git archive copy): FAIL, actual res.ok true.
- tl pack check parkour: 21 PASS + "PASS hashes:parkour [21/21] as recorded", exit 0;
  tl hashes diff --pack parkour: "PASS hashes:parkour [21/21] as recorded", exit 0.
- packs step on a root holding a copy of parkour (TL_GATE_PACKS_DIR), bot:bot_wall seeded 0000..:
  "FAIL packs [21/21] hashes moved: parkour bot:bot_wall 00000000..@1147 -> 3ab3707d..@1147; if intended:
  node devx/bin/tl.mjs hashes accept --pack parkour ...", exit 1. True ledger: "PASS packs [21/21] ...
  hashes: 21 of 21 rows as recorded (1 ledgers)", exit 0.
- tl check --tier full --only packs on the unchanged tree (2089 s): "NOT RUN packs [260/261] could not run:
  hockey invariants: invariants.many_budget 1.073 ms ... machine is busy (use 71 %) ...; hashes: 261 of 261
  rows as recorded (10 ledgers)", exit 2. No move; the one unjudged unit is hockey's clock check.
- found = completed in every run above except the full one (260 of 261: hockey invariants not judged, clock).

GATES
- tl check --tier fast: 6/6 PASS, exit 0 (devx.test 347/347: 346 pass, 1 skipped = the colosseum
  job test, pre-existing).

CHANGED FILES
new: devx/lib/gate/hashes.mjs, devx/lib/commands/hashes.mjs, devx/test/hashes.test.mjs,
devx/hashes/*.json (10); changed: devx/lib/gate/steps/packs.mjs, devx/lib/commands/pack.mjs,
devx/test/protocol.test.mjs (row for tl hashes), docs/GATE-HONESTY.md ("Hash moves", packs row),
CLAUDE.md (command line, one sentence in the determinism law), lane STANDUP/REPORT.

BEHAVIOUR CHANGES
- packs PASS detail no longer lists every bot hash; it says "hashes: N of N rows as recorded".
- tl pack check prints one more line, hashes:<pack>, and exits 1 on a moved row.
- No engine file changed; no state hash moved.

FINDINGS / QUESTIONS
- hockey invariants is clock-only twice in every run tonight (many_budget 1.137 to 1.451 ms, busy
  machine): NOT RUN, its hash still recorded (the hash does not read the clock).
- The machine sat at 75-100 % CPU much of the hour (other lanes plus gtai); runs waited for slots.
- Question: declare tl.hashes/1 in a contract page (plan 06 question 4)? Director's call.

NEXT: WP-06-14 (note: item.sh also reads the job's last pack-lint and bot reports, not in the
plan's fixture list), WP-06-02, WP-06-13.
