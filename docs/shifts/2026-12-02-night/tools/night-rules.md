
# Tonight's additions (night of 2 Dec)

- **Your plan is the spec.** Read `docs/plans/week-2026-12-01/README.md` (index, collisions, the owner's rulings of
  1 Dec) and your area's plan in full before you build. Each package's approach, "what not to do", red-first proof and
  acceptance lines are decided: follow them. Where the plan and the code disagree (main moved since the plan was
  written at `e58344b0`: 52 commits, including the scan-sweep challenge of 1 Dec), the code wins; say so in STANDUP.
- **Machine.** The owner's rule: CPU and RAM under 75 %. Every Godot run (selftest blocks, bots, ladders, the gate's
  Godot steps, imports) goes through the governor:
  `bash C:/Users/kazda/kiro/third-life/docs/shifts/2026-12-02-night/tools/slot.sh <k> <lane> -- <command...>`
  (k = Godots it starts at once, 1-3). Heavy Node test runs (`npm test` in `foreman/`, `node --test` over many files)
  also go through it with k=1. Never more than 3 slots at once for your lane.
- **Paths.** Absolute paths only. Never `cd` in a backgrounded line. Scripts, logs and helpers live under your tree's
  `.tl/`, never in a shared scratchpad. Never block a tool call on a monitor, a `tail -f` or a long job: run detached
  and poll with short commands.
- **Git.** Read-only git only. Do not commit, stash, branch, rebase or push. The Director lands.
- **Rounds.** Work package by package. When a package (or a coherent pair) passes its acceptance lines and the fast
  tier, append a `done` STANDUP line naming it, write `REPORT.txt`, and END YOUR TURN with a final message that starts
  `LANDABLE: <packages>` followed by the report (under 400 words: acceptance lines with their PASS output, gates,
  changed files, behaviour changes, questions). After a landable message make no more edits until the Director answers;
  the Director will message you with the next package (your tree will be re-cut or fast-forwarded to `main`).
- **Blocked** on something only the Director or owner can answer: end your turn with `BLOCKED: <question>`.
- **Contracts and other areas' files** are out of scope. If a package needs them, say so in the report.
- **Time box.** The night ends at 09:00; the Director's verdict list starts at 07:15. Do not start a package after
  06:30 that cannot be landable by 07:15; say what you would do next instead.
