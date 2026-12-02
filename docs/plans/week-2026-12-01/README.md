# Week plans, 2026-12-01: index

Ten plans, one per area, written on 1 Dec 2026 by ten read-only planners (Claude Fable 5.2, max effort) for
Opus builders to execute during the week. Each plan stands alone: verdict, findings with `path:line` anchors,
measurable targets, work packages with runnable acceptance checks, a Day 1 to Day 7 schedule with a cut line after
Day 3, cross-area collisions, owner decisions, and what was not evaluated.

**What the plans rest on.** No planner launched Godot, ran the full gate, started a Foreman job or heard a sound.
Every finding is from reading code, data, journals and committed stills, or from figures already recorded in the
repo. Each plan's section 8 says what that leaves unverified. Treat a "red on main" in a plan as "red by reading"
until a builder reproduces it.

This index is a synthesis by the dispatching session. Where it and a plan disagree, the plan is right.

## The plans

| # | Plan | Lines | Packages | The week buys |
|---|---|---|---|---|
| 01 | [Game design](01-game-design.md) | 768 | 13 | Hokej and robot soccer with a designed reason to replay; half-court and kart start at rookie |
| 02 | [Graphics](02-graphics.md) | 905 | 16 | Every outdoor house game takes sky, light, colors and venue from the style and kit |
| 03 | [Animation and rigs](03-animation-rigs.md) | 924 | 13 | Opt-in `motion: 2` for the biped, adopted by shield wall and half-court |
| 04 | [Feel and audio](04-feel-audio.md) | 748 | 13 | A real sound bank behind every `TLAudio` call; three games answer every core verb within 2 frames |
| 05 | [Bot AI](05-bot-ai.md) | 1003 | 16 | A ladder that runs on every pack with committed baselines; fair, readable half-court and kart rivals |
| 06 | [Code quality](06-code-quality.md) | 990 | 15 | `tl check --tier full` reaches a mechanical verdict again |
| 07 | [Performance](07-performance.md) | 888 | 18 | A gate-judged baseline for drawn frame, load, memory and size; a build over 30 MB smaller |
| 08 | [World sandbox](08-world-sandbox.md) | 760 | 11 | A Home a person can leave and come back to |
| 09 | [Foreman pipeline](09-foreman-pipeline.md) | 1114 | 16 | Trustworthy numbers and verdicts; a job can start from a rink-core house game |
| 10 | [Designer UX](10-designer-ux.md) | 1067 | 16 | One Esc card in every game (keys, level, Restart); Create explains its waits |

147 work packages in all. Nobody should expect all of them in one week: every plan marks what ships if only three
days happen, and that cut line is the realistic scope.

## Findings more than one plan reached independently

Several planners found the same fault from different sides. These are the best-supported findings of the set.

- **A person cannot start most games at an easy level.** Four games open a newcomer at PRO and bumper-kart football
  has no level selector (01, 10; 05 owns the bands behind the levels).
- **A win is never recorded in five menu games.** They have no `TLRules`, so the Home's results card says "won 0"
  (01 decision 6, 08 decision 2: both propose a results hook and must agree on one).
- **The gate cannot give a verdict.** The kernel selftest outruns its cap (06), the perf ledger compares nothing
  (07), the packs step prints hashes it does not compare (06), and Foreman's critics read the builder's own claims
  (09, 04).
- **Hockey's `many_budget` is red on main** at about 1.059 ms against 1.0 (06, 07; 01, 04 and 09 route around it).
- **`tl ladder` cannot see most ladders:** 37 of 183 cells, six games not runnable (06, 01, 05).
- **Two looks, two sound systems, two motion qualities.** The rink games carry thirdjam's hall look and real audio;
  the other games carry cel, test tones and frame-map clips (02, 04, 03).

## Collisions to settle before builders start

**Suggested landing order.** 06's Day 1 to 3 (case list, shards, hash ledger, `tl ladder` on all ten games) and
09's ledger and verdict fixes go first, because every other plan's acceptance checks run through that gate. 07
takes its quiet baselines before and after the game lanes land. The game lanes (01, 02, 03, 04, 05, 10) then run
in worktrees.

**Shared resources every lane consumes.**

| Resource | Who needs it | Rule |
|---|---|---|
| `KERNEL_API` minor version | 02 (two bumps), 03, 04 | One step per landing, in landing order; the second lander rebases |
| Selftest block numbers | 02 takes 880 to 889; 04 takes 721 to 723 and a case in 714; 08 takes 769, 771, 772, 777, 778, 779, 783 | From 06's Day 1, a new block needs its rows in the committed case list |
| Godot slots (five for the machine) | 05 asks about 4,500 runs, roughly 50 hours of single Godot time; 07 asks two quiet 20-minute windows a day; 06 asks to run 3 shards at once | One schedule for the machine, owned by the director of the week |
| Files at the 600-line rule | `engine/kernel/world/visitor.gd` (599; 03 needs one line, 08 may need more), `engine/boot/boot.gd` (597; 08 and 10), the Create build screen (600; 10) | Whoever needs lines frees them first |

**Packs more than one plan edits.**

| Pack | Plans | Note |
|---|---|---|
| `robot_soccer` | 01 (rules, data, `main.gd`), 02 (venue), 09 (copies it for the Day 6 proof job) | 09 copies the pack as it stands that day; 01 should be landed or frozen first |
| `shield_wall` | 03 (clips, `feel.gd`, `fighter.gd`), 04 (sounds, `show.gd`), 05 (pilot, ladder), 06 (melee core de-duplication with duel) | 06's refactor after 03's and 04's edits, or it carries their hunks |
| `half_court` | 01 (start level, tuning), 02 (arena light), 03 (clips, `view.gd`), 04 (event sounds, `arena.gd`), 05 (level stats, three sheet tests), 10 (`view.gd` `legend()`) | `scripts/view.gd` is the hot file: serial |
| `bumper_kart_football` | 01 and 10 (level selector), 02 (team paint, pads, sky), 04 (bump feedback), 05 (mates' rule) | The level selector is built once: 10 builds the card, 01 sets the default |
| `hockey` (the old 3v3) | 07 (budget), 01 (asks to take it out of the Dungeons menu) | If 01's decision 7 is yes, 07's hockey package shrinks |

**Contract changes proposed (Director only; no builder edits these).**

| Contract | Proposed by | About |
|---|---|---|
| `contracts/PACK.md:205` | 05, 06 | The ladder-cell sentence no longer matches six packs |
| `contracts/KIT-RIG-STYLE.md` | 02, 03 | Name `TLStyleMood`, `TLKitVenue`; the `motion`, `clip_info`, `play_move` seam |
| `contracts/ASSETS.md` | 04, 07 | Audio under `engine/` has no manifest; about 21 MB ship outside the contract |
| `contracts/JOB.md` | 09, 10 | Catch up with what the code writes; a stop-a-build inbox kind |
| `contracts/BUILD.md` | 08 | The Home's side files |
| `contracts/CARDS.md` | 09 | Cards for the house games |
| `contracts/RUNNER.md:124` | 07 | `host.gd:191` takes extra runs only for the stage p99 |

**Handoffs between plans.** 04 offers a `bot_feel` metrics block to replace the builder's own `JUICE:` line; 09
takes it. 10's stop-a-build needs 09 to honor a stop request. 03's `motion: 2` adds per-tick pose work that 07
reads on Day 7 (a rise over 15 % is a finding for 03). 04's footsteps need the gait's foot-plant frame from 03.
08's door to the house games needs a still checked by 02.

## Owner decisions

About 75 across the ten plans; each plan's section 7 lists its own with a recommendation and what proceeds without
an answer. Almost none blocks the first three days. The ones that do, or that frame a whole plan:

| Plan | Decision | Why it cannot wait |
|---|---|---|
| 09, decision 0 | Rebuild the Foreman in the main checkout now? | `foreman/dist` dates from 25 Nov, so the exe's Create runs without the picks of 30 Nov |
| 09, decision 1 | Approve paid proof jobs (about 7 M weighted tokens)? | Without them landing rate and cost per version stay unmeasured |
| 02, decision 1 | Is the hall a second house look, or is one look every game's target? | It frames the whole graphics plan |
| 05, decision 7 and 07, decision 8 | Machine time: about 50 hours of Godot for bots, two quiet windows a day for perf | They compete for the same five slots |
| 06, decision 1 | May the gate run up to 3 shards in parallel? | The ruling of 11 Nov said "not tonight"; the full gate cannot finish serially |
| 01, decision 1 | Are hokej and robot soccer the two games of the week? | It sets where 02, 03, 04 and 05 spend their effort |
| 01, decision 2 and 10, D1 | First play starts at the easiest level? | Two plans build toward the same default |
| 01, decision 6 and 08, decision 2 | How does a game without `TLRules` report a win? | Two proposals; one must be picked |

### Owner rulings of 1 Dec 2026

These answer the table above. Builders follow them over a plan's own default.

1. **Foreman rebuild (09, decision 0): yes, now.** `npm ci` and `npm run build` in `foreman/` of the main checkout.
   Done 1 Dec 23:33: all 183 files of `foreman/dist` rebuilt, `juicepass.js`, `botsdefault.js`, `landcheck.js` and
   `halfmade.js` now present, `probe --adapter fake` runs, `npm test` 543 pass, 0 fail, 5 skipped. The build is not
   stamped, so it goes stale again silently until WP-09-06 lands.
2. **Paid proof jobs (09, decision 1): approved** as the plan asks them (two builds on day 6 under a 4 M weighted
   token cap each, twelve critic looks, one CLI preflight; house estimate about 7 M, bounded at about 9 M).
3. **The hall is a second house look (02, decision 1).** It is not every game's target; cel stays the look of the
   other games. 02's packages that would move a hall game to cel are out.
4. **Bot ladder machine time (05, decision 7): approved, gated.** No ladder run starts until it has been coordinated
   with the owner, who confirms the machine is quiet first. The same applies to 07's quiet-window baselines.
5. **Parallel gate shards (06, decision 1): allowed for this week's plan.**
6. **Robot soccer is the one main game of the week (01, decision 1, changed).** Hokej is not a focus: it already had
   large work, including during the thirdjam hackathon. 01's hokej packages drop below the cut line; robot soccer
   takes the effort of 01, 02, 03, 04 and 05 where they offer it.

**Machine rule for the week.** Before any builder or Godot run is dispatched, check the machine: CPU and RAM must
both stay under 75 %. Other sessions load this machine; never kill a process you did not start. Wait, do not queue
past the limit.

Only a person can accept three of the outcomes: the owner's ear on 04's sound board (20 minutes), the owner's hand
on 01's two games, and the owner's eye on 02's contact sheet. No bot figure stands in for them.

## Status

The plans are untracked files on `main` as of this writing. Nothing was committed and no code was changed.
