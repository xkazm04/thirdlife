
# Tonight's additions (night of 6 Dec)

- **Your plan is the spec.** Read `docs/plans/week-2026-12-01/README.md` (index, collisions, the owner's rulings of
  1 Dec) and your area's plan in full before you build. Each package's approach, "what not to do", red-first proof and
  acceptance lines are decided: follow them. Where the plan and the code disagree (main moved since the plan was
  written at `e58344b0`: about 200 commits, including the night of 2 Dec, whose verdict is
  `docs/shifts/2026-12-02-night/VERDICT.md`), the code wins; say so in STANDUP. A package the night of 2 Dec already
  landed is not rebuilt: check `git log` for its WP number first.
- **Machine.** The owner's rule: CPU and RAM under 75 %. The machine was quiet at 00:51 (CPU 8 %, no other Godot); the owner may
  start a game or another project at any time: never kill a process you did not start. Every Godot run (selftest blocks, bots, ladders, the gate's Godot
  steps, imports, windowed captures) goes through the governor:
  `bash C:/Users/kazda/kiro/third-life/docs/shifts/2026-12-06-night/tools/slot.sh <k> <lane> -- <command...>`
  where k = the Godot or lab WORKERS the command really starts at once (1-3; a Godot verb shows as 3 processes but is
  1 worker; set `TL_SELFTEST_PAR` / `--jobs` / `--par` to k). Heavy Node test runs (`npm test` in `foreman/`,
  `node --test` over many files) and ffmpeg (`-threads 2`) also go through it with k=1. Never more than 2 slots at
  once for your lane (4 slots serve the whole machine). A claim that waits long is normal: do reading or editing
  meanwhile, never bypass the governor.
- **Paths.** Absolute paths only. Never `cd` in a backgrounded line. Scripts, logs and helpers live under your tree's
  `.tl/`, never in a shared scratchpad. Never block a tool call on a monitor, a `tail -f` or a long job: run detached
  and poll with short commands.
- **Git.** Read-only git only. Do not commit, stash, branch, rebase or push. The Director lands.
- **Rounds.** Work package by package. When a package (or a coherent pair) passes its acceptance lines and the fast
  tier, append a `done` STANDUP line naming it, write `REPORT.txt`, and END YOUR TURN with a final message that starts
  `LANDABLE: <packages>` followed by the report (under 400 words: acceptance lines with their PASS output, gates,
  changed files, behaviour changes, every state hash that moved and why, questions). After a landable message make no
  more edits until the Director answers; the Director will message you with the next package (your tree will be
  fast-forwarded to `main`).
- **Before LANDABLE.** The fast tier (`node devx/bin/tl.mjs check --tier fast`). For any pack you change:
  `node devx/bin/tl.mjs pack check <name>` in place (slot.sh k=1). If you changed `engine/style`, the draw layer, rigs
  or kits: the kernel suite's blocks that read them (`style.`, `celsurf.`, `rig.`, `kit` step) before LANDABLE. If you
  changed a devx command's output: the selftest blocks that read it (`git grep` in `engine/tools/selftest.d`). A new
  selftest block adds its rows: `bash engine/tools/selftest.sh --blocks=<file>.sh --write-manifest` (slot.sh k=1), and
  the round includes `engine/tools/selftest.manifest.tsv` and `selftest.weights.tsv`. Files near the 600-line rule: the
  fast tier catches them; free lines first.
- **Kernel API.** An addition takes the next `KERNEL_API` minor over your tree and updates `engine/kernel/API.md`; say
  the number in your LANDABLE message. Main is at 1.37; lane look holds 1.38 (TLStyleMood). Any other addition tonight asks the Director for its number first.
- **What a person sees or hears** lands with evidence a person can judge: JPG stills or a sheet in your lane folder
  (windowed captures: `--position 0,1440`, through slot.sh), a clip of 30 s or less, or the sound board. The Director
  looks at every still before landing; "PASS" is not a look.
- **Blocked** on something only the Director or owner can answer: end your turn with `BLOCKED: <question>`.
- **Contracts and other areas' files** are out of scope. If a package needs them, say so in the report.
- **Time box.** Land-by is 08:00; the Director's last landing is 05:45 and the verdict list starts at 06:00 (the full
  tier takes about 90 minutes). Do not start a package after 04:30 that cannot be landable by 05:30; say what you would
  do next instead.
- **A new selftest block** is also run the way the gate runs it before LANDABLE:
  `TL_QUIET=1 bash engine/tools/selftest.sh --block=NNN` (last night block 880 passed alone and failed 12 cases in the gate).
- **The hash ledger is live** (`devx/hashes/<pack>.json`): `tl pack check` and the packs step fail on a moved hash. When a
  package moves hashes on purpose, run `node devx/bin/tl.mjs hashes accept --pack <name> --why "<reason>"` in your tree
  and name every moved row and why in the LANDABLE message.
- **Ladder baselines exist** (`docs/ladders/half_court.json`, `bumper_kart_football.json`, `shield_wall.json`, 6 Dec at
  63c87f95): a package that changes a rival or a level quotes its band cells against them with `tl ladder --compare`.
