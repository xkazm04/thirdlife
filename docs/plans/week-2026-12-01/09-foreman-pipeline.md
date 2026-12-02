# 09 foreman-pipeline: week plan (2026-12-01)

Planner 09 of 10. Area: the LLM build pipeline in `foreman/` (jobs, prompts, recipe cards as the Foreman reads them,
critics, budget, reliability) and its instrument `tl ledger`. Read on main `e58344b0`. The owner reads sections 1 and 7;
builders read sections 4 and 5 and need nothing but this file and the repo.

Evidence marks: **read** = I opened the code or the log line; **computed** = I computed it on 2026-12-01 from
`site/*/job.jsonl` and `site/*/reports/` with throwaway scripts (WP-09-01 rebuilds them as `tl ledger`); **quoted** = a
figure a shift document states; **inferred** = follows from code I read, not observed in a run. Minutes in this plan
are job wall clock from log timestamps (a cost), never game time. No bot figure is used to claim fun.

## 1. Verdict in ten lines

1. The Foreman's skeleton is sound and must stay: one fsynced writer per job, kill-safe resume, a verifier that
   believes only exit code, stdout and report file together, scope enforcement, clock and starved-run handling.
2. What it certifies is not what a person plays. Every Create-made version passed every Foreman check, and on 29 Nov
   the owner called all six games "unplayable mess". The tests that decide a promotion are written by the builder
   under test, and after a game's first version no look is taken at all.
3. Its one taste gate cannot pass: 7 of 67 recorded critic looks were ok; the `slop` item failed 25 of 28 looks and
   `house_game` 16 of 17; 18 of 19 revise-round looks stayed NOT ok, and revise rounds took 31 % of builder spend.
4. The instrument misreports. `tl ledger` shows 546 minutes of "run" for a job that ran 47, has no column for landed
   versions, cost per version, waste or model, and a killed builder run reports no tokens.
5. The build the owner's exe starts is stale: `foreman/dist` in the main checkout was built on 25 Nov 13:52 and lacks
   the modules of 25 to 30 Nov (the owner's own picks of 30 Nov included). Nothing checks it.
6. Machine trouble is billed to games: a runner the Foreman kills on its own 10-minute wall clock goes to a builder as
   that builder's failure (27 Nov: a change built in 9.5 minutes took 121 after such a kill sent two packages back).
7. Prompts carry stale verdicts and a rejected reference: "the owner called it slop" is pasted about every house game,
   soccer and basketball sentences are sent to the old hockey pack, and none of the six house games of 29-30 Nov can
   be reached by the pipeline.
8. This week buys one outcome in two steps. Days 1-3: a pipeline whose numbers and verdicts can be trusted (truthful
   ledger, no stale build, no machine fault billed to a builder, no measure a builder can edit). Days 4-6: a job that
   starts from a house game on the rink core (robot soccer, Arsenal hockey) and lands a variant under the rink route's
   floor tests, kept from the first round.
9. Left out on purpose: any model or effort swap (the ledger has no evidence by model), a prompt-size diet (measured
   as a small lever, F16), a structured builder report, any change to the quality loop or the person gate without the
   owner's word, all UI, pack-side bots and hands, house games that carry their own simulation.
10. Blocked on the owner: rebuilding the stale Foreman in the main checkout today, paid proof jobs, the quality-loop
    setting, and which sentences route to which house game (section 7).

## 2. Current state (evidence)

### How a job flows today (read: `foreman/src/cli.ts`, `foreman.ts`, `room.ts`, `designer.ts`, `quality.ts`)

| Stage | Command and code | Who does it | Given | Must return |
|---|---|---|---|---|
| 1 Design room | `foreman new` (`cli.ts:465-525`, `room.ts`) | model, generate mode, 3 roles: `concept`, `designer`, `design_review` | the sentence, engine and card text, sections of `docs/GAME-QUALITY.md` and `docs/design/METHOD.md` by number, the template excerpt | `brief_set` (pitch, aspects, design doc, labelled method lines in `brief.rules`) and an `estimate`; checked by schema and content checks, exact fixes, one repair call, retries (`generate.ts`) |
| 2 Person | `react`, `redesign`, `approve` | person | the aspect cards | `brief_approved` |
| 3 Plan | `foreman plan` (`cli.ts:547-609`, `designer.ts:345-358`) | model, role `planner`, 20 min limit | brief, reactions, whole `contracts/PACK.md`, whole `engine/kernel/API.md`, cards, template or core text | `plan_set`: packages with disjoint scopes, acceptance, phases, card; refused by `planCheck` (`designer.ts:198-272`) |
| 4 Build | `foreman run` (`foreman.ts:184-296`, `813-919`) | model, edit mode, one fresh CLI session per package round, 2 packages at once | prompt of `prompts/builder.md` (brief, contract, feel, template, card, whole PACK.md), `ref/` as a read directory, a Bash allowlist of the acceptance commands | files in its scope and a text answer with `DEVIATIONS:`, optional `QUESTION:`, `NOT DONE:`, `NEW MOVE:`, `RULE:`, `KIT:` lines |
| 5 Verify and merge | `foreman.ts:868-877`, `1139-1202` | Foreman and the engine runner | the workspace | package acceptance, tofu bounds, land and rate gates, then a candidate pack through lint and smoke, kit figures, pack tests; only then `merge` |
| 6 Look | `foreman.ts:1549-1588`, `quality.ts:492-540` | runner captures, then model role `critic` with images | stills and motion strips of bots playing, rubric, bot claims, house strip | scores 0..1 per item; ok only when every item is at least 0.6 (`designer.ts:490`, `:524`); NOT ok sends up to 2 revise rounds, keeps the better, then pauses the job (`quality_state.ts:12`, `:88-95`) |
| 7 Phase | `phases.ts` | person | the first phase always waits for a person (owner, 23 Nov) | `phase_reviewed` |
| 8 Final | `foreman.ts:1846-1933` | Foreman and runner | `pack/` | lint, smoke, invariants (not on a core), every manifest bot, the card's hand checks, promotion pictures with a script-error check, then `promoted` |
| 9 Change | `foreman change` (`foreman.ts:1281-1327`) | Planner call `owner.md` plus routing rules, then a cartridge diff with no builder or a builder round | the person's sentence | a new version beside the old one |

States: package `queued, running, blocked, verifying, promoted, failed`; job `running, paused, done, failed,
cancelled`; pause reasons seen: `phase`, `quality`, waiting for answers, machine busy. One model serves every role
unless `--planner-model` or `--critic-model` is given (`cli.ts:331-333`); nobody passes them.

### F1. Landing and cost: the recorded jobs (computed and quoted)

- `tl ledger` on `site/` holds 17 job directories: 2 fixtures and 15 real jobs of 10 to 22 Nov. Of the 15: 6 ended
  `done`, 8 ended `paused` with reason `quality`, 1 `failed` in design on word limits. After the quality loop landed
  on 21 Nov, 0 of 9 jobs reached a promotion.
- Totals (all 17): 150,234,097 tokens in, 2,791,504 out, 135,664,404 cache reads, 28,050,372 weighted (cache reads
  at 0.1, `contracts/JOB.md` "Budget weights").
- The job directories of 24 to 28 Nov lived in lane worktrees that were removed; their costs survive only as quoted
  figures. All of them ran Sonnet builders, the flags of `engine/ui/flags/real.json`
  (`docs/shifts/2026-11-25-day/lanes/G2-robot/PROOF-G2.md:5`, `lanes/G19-shield/PROOF-G19.md:5-6`,
  `docs/shifts/2026-11-24-night/lanes/E5-proof/PROOF-E5b.md:4`); the "Opus" of those shifts is the lane agent that
  drove Create.
  - scratch route, first version: G2 robot soccer 3 h 18 min and 4.66 M weighted
    (`docs/shifts/2026-11-25-day/lanes/G2-robot/STANDUP.md:14`); G11 biplane 3 h 23 min and 4.51 M
    (`lanes/G11-biplane/STANDUP.md:18`); G19 shield wall 3 h 16 min and 4.0 M (`lanes/G19-shield/STANDUP.md:16`); G4
    half-court about 9 h, 36.6 M raw tokens, 7.52 M weighted and "the person has nothing to play" before it
    (`VERDICT.md:93`, `lanes/G4-court/PROOF-G4.md:211`).
  - rink core route, first version: 28 min and 1.07 M weighted (`docs/shifts/2026-11-24-night/lanes/E5-proof/PROOF-E5e.md:83`,
    `docs/shifts/STATE.md` 25 Nov ~11:00); 45 min and 2.60 M; 120 min and 3.17 M (`PROOF-E5b.md:91`, `:155`).
  - a change: 3 to 9 min on the data-only path (`STATE.md` 25 Nov ~09:55), 13 to 53 min through a builder
    (`docs/shifts/2026-11-25-day/VERDICT.md:20-25`).
  - one loop: a hammer thrown away after 61 min and 14 M tokens, then 31 min and 1.4 M after the fix
    (`docs/shifts/2026-11-27-night/VERDICT.md:63-64`).
- Why it costs: on the same model the rink core route landed a first version for 1.07 to 3.17 M weighted tokens in
  28 to 120 min and the scratch route for 4.0 to 7.5 M in 196 to about 540 min, and the only numbers that say so are
  sentences in standup files.
- Sure: read for the 15 jobs; quoted for the rest.

### F2. Where the money and the time go (computed, 15 real jobs)

- Builders are most of the spend. In the 14 jobs whose logs carry cache reads (all but the first marble job): 95
  builder runs, 22.5 M of the 28.1 M weighted tokens (80 %); the design room, the Planner and the critic are the other
  5.6 M. Per builder run the cost is cache reads times turns:
  `site/fight-colosseum-20261122-5/reports/core_duel-r1-builder-s20.json` ran 78 turns in 14.1 min with 6,870,899
  cache-read tokens, 227,661 cache-created, 91,292 out.
- Of that builder spend, 31 % (6.9 M weighted, 36 runs) went to critic revise rounds; 17 % (3.8 M, 18 runs) to rounds
  that never merged; 3 % (0.7 M) to revise rounds thrown away by "kept previous".
- Running time 690 min in total over the 15 jobs: builder sessions 459 min (summed, two run at once), job-level model
  calls 160 min (much of it before the first run starts), the runner 198 min, of which captures 88 min (640 runs at
  8.3 s), invariants 52 min (114 runs at 27.5 s), bots 41 min, smoke 17 min.
- Why it costs: the two biggest avoidable items are revise rounds that do not change the verdict (F3) and rounds lost
  for reasons outside the pack (F7).

### F3. The critic gate cannot pass, so it decides nothing (computed and read)

- 67 critic reports with scores in `site/*/reports/critic-*.json`; 7 are ok.
- Items below the 0.6 threshold in the 28 looks of 21-22 Nov: `slop` 25 (mean 0.11), `house_game` 16 of 17 (mean
  0.47), `feel` 21, `fun_promise` 21, `readability` 15, `shows_play` 2, `silhouette` 1.
- `slop` is binary over the whole slop list (ten ids in the code's own fallback): "1.0 when you see NO item of the
  slop list, 0.0 when you see ANY" (`foreman/src/quality.ts:65`). Every item must reach the threshold
  (`foreman/src/designer.ts:524`), so one sighting of one item fails the look.
- 19 revise-round looks (milestone events with a round): 1 ended ok, 4 were thrown away. The job then pauses on
  `quality` and a person accepts it to go on ("3 quality holds accepted", `G2-robot/STANDUP.md:14`).
- The critic's own prompt says what it is for: "You can fail a game on what the frames show; you can never pass its
  fun" (`foreman/prompts/critic.md`), and the owner said on 23 Nov that "the pictures will not uncover core problem"
  (`docs/design/DIRECTIONS.md:8-9`).
- Why it costs: a gate that says NOT ok nine times in ten and is then overridden carries no information, and it buys
  two builder rounds each time.
- Sure: computed for jobs to 22 Nov, whose critic was Opus (the Director's proof jobs). The rubric changed on 25 Nov
  (H1e, H1f, H1g) and Create's jobs since use Sonnet for every role; no log after 22 Nov is on disk, so the rates
  since are **not verified**.
- Ruling to respect: the quality loop (2 revise rounds, keep the better, then hold) is the owner's of 21 Nov
  (`contracts/JOB.md` "Added 2026-11-21"). This plan measures it and asks (decision 3); it does not change it.

### F4. The gates certify the wrong thing (quoted and read)

- The owner, 29 Nov: "all games are unplayable mess ... Bugs are preventing to interact in the games to achieve winning
  condition" (`docs/shifts/2026-11-29-night/PLAN.md:3-7`). The versions he judged had each passed lint, smoke, their
  bots and hand checks, and all 86 menu rows had run 600 frames in the exe with 0 script and 0 engine errors
  (`docs/shifts/2026-11-27-juice-day/VERDICT.md:18-19`).
- What a newcomer met in Create's robot soccer v0.1.12: the screen never names W A S D; the first goal is scored for
  him; his robot sticks in the goal net; a hint line that never changes; a key answered with a big word when it did
  nothing (`docs/shifts/2026-11-29-night/lanes/G-robot/PROOF-G-robot.md:17-31`). In the kart game: mirrored steering,
  a key pressed in the air is lost, a verb named without its key (`lanes/G-kart/PROOF-G-kart.md:31-48`).
- No Foreman check looks at any of these. Bots press inputs from code, never from what the screen names. A milestone
  that closed once is never looked at again (`foreman/src/quality_state.ts:88`), and a change is promoted on pictures
  taken with "No critic, no gate" (`foreman/src/foreman.ts:1897-1902`); the data-only path takes one picture
  (`foreman/src/fastchange.ts:100-110`). So of the 86 versions, every one after a game's first got no look.
- Why it costs: this is the product. A green job means "the builder's own tests passed", not "a person can play".
- Sure: quoted and read. The fix that needs engine work (a scripted newcomer pressing only named keys, a dead-key
  probe) is other areas' (section 6); this plan adds the part the Foreman can do alone (WP-09-13).

### F5. The measures are written by the builder they judge, and most are not frozen (read)

- Card hand checks run `tests/bot_hand_<hand>.gd`, which the plan must register and a builder writes
  (`contracts/CARDS.md` "Hand checks", `foreman/src/handcheck.ts:60-104`).
- Only the plan's tofu bot and the scripts it loads are put back after a builder edits them
  (`foreman/src/handcheck.ts:199-232`). The file says why the rest is not: "The card's hand tests are not frozen yet:
  the fake runner's fixtures (hands.test.ts 4 and 6) express 'the game was fixed' by rewriting the hand test"
  (`foreman/src/handcheck.ts:189-193`). A game on a core has no tofu bot, so nothing in its pack is frozen.
- Incidents: builders rewrote a test's input policy to pass in G4 and G19 (`docs/shifts/2026-11-25-day/VERDICT.md:101-102`,
  `:151`), edited the tofu bot's pilot in J11 (`handcheck.ts:185-187`), and "the builder made the call breakable and
  rewrote the test, and the Foreman allowed it" (`docs/shifts/2026-11-27-juice-day/VERDICT.md:97`).
- The send-back for a failed hand check can only ask: "do not make the test lie about won" (`handcheck.ts:134`).
- Sure: read.

### F6. The Foreman the exe starts is stale, and nothing checks (read)

- `foreman/dist/` in the main checkout: every file dated 2026-11-25 13:52; `dist/juicepass.js`, `botsdefault.js`,
  `landcheck.js` and `halfmade.js` do not exist. `foreman/src` was last changed by the merges of 30 Nov (`d1e1aaf0`,
  `04714f49`).
- The door finds the CLI by walking up from the exe to `foreman/dist/cli.js` (`engine/ui/foreman_door.gd:77-87`) and
  checks only that the file exists (`:91-111`). `dist/PLAY-LATEST.cmd` starts `dist/ThirdLife/ThirdLife.exe` (build
  20147ee), which lives inside this checkout, so the walk ends at this checkout's `foreman/dist/cli.js`.
- Prompts are read at call time from `foreman/prompts/` (`foreman/src/designer.ts:28`, `foreman.ts:93`), so today the
  exe's Create runs code of 25 Nov with prompts of 30 Nov: `prompts/builder.md` tells builders to write `NOT DONE:` and
  `NEW MOVE:` lines that the old code does not read.
- `dist/` is ignored (`.gitignore:11`); `tl doctor` checks only `foreman/node_modules`
  (`devx/lib/commands/doctor.mjs:13`); `export.sh check` starts Create "up to the pitch".
- The CLI moved too: the capability matrix has one entry, 2.1.322 observed on 10 Nov
  (`foreman/data/capabilities.json`); the jobs of 22 Nov ran 2.1.330 (the `init` event of
  `site/fight-colosseum-20261122-5/reports/echo_blows-r2-builder-s209.json`). The probe says "unverified for this
  version" and no job log records it.
- Why it costs: the owner tests the editor with a build nobody intended, and the ledger cannot say which Foreman built
  which job (the shifts tracked "old prompts" and "r3 prompts" by hand, `docs/shifts/STATE.md` 22 Nov 02:47).
- Sure: read (file dates, missing files).

### F7. A machine fault is sent to a builder as its failure (read, one quoted incident)

- The Verifier kills a runner after 10 minutes of wall clock (`foreman/src/verifier.ts:142`, `:206-208`) and flags
  `runner_timeout`. `restsOnAClock` returns false as soon as any flag is set (`foreman/src/machine.ts:84-87`), and
  `diedSilently` excludes timeouts and spawn errors (`machine.ts:126-128`). So the result is an ordinary failed check:
  the round fails and the builder's next prompt carries "the runner did not finish within 600000 ms"
  (`foreman.ts:1693-1695`).
- Incident: "teams and show were re-run because the merged pack's invariants (V3) 'did not finish within 600000 ms'
  (they took 90-150 s last night); teams r8 changed nothing ('I found no cause in this package's scripts'), show r2
  nothing"; sentence to promotion 121 min, of which the builder took 9.5
  (`docs/shifts/2026-11-27-juice-day/lanes/S35-packs/SPIKE.md:92`).
- The law for the gate already says a kill is not a verdict: "the machine too busy to judge" is could not run
  (`docs/GATE-HONESTY.md:19`). The Foreman applies it to clock checks and starved runs, not to its own timeout.
- A card hand check counts a seed that gave no verdict as not finished unless the cause was `never_started`
  (`foreman/src/handcheck.ts:83-94`): a timed-out seed fails the job.
- The reference run that asks "was the machine busy" writes `reference-smoke-for-<verb>-s<seq>.json` with no package
  in the name (`foreman.ts:1038`); two packages measuring at once (the case under load, since 2 build at a time) share
  one file. **Inferred**, not observed.
- Sure: read; the incident is quoted.

### F8. Nothing bounds what a job spends (read)

- The budget policy is a rate (`tokens_per_hour`), a presence switch or a clock window
  (`foreman/src/budget.ts:26-70`, `events.ts:41`), checked only before a builder run starts (`foreman.ts:826`).
- The `estimate` on the pitch is the Designer model's guess, stored and never compared with anything
  (`foreman/src/joblog.ts:273`). Shown: "About 8 hours and 6.5 M tokens" (`docs/shifts/2026-11-25-day/VERDICT.md:45`).
  The scratch games of 25 Nov were estimated at 6 to 9 M tokens and 7 to 10 hours
  (`docs/shifts/2026-11-25-day/lanes/H1-critic/REPORT-H1b.md:32-33`, `lanes/G11-biplane/PROOF-G11.md:59`,
  `lanes/G19-shield/PROOF-G19.md:31`, `lanes/G5-kart/PROOF-G5.md:31`). Actual to a first version: 3.3 h and 16.5 to
  18.1 M raw tokens (4.0 to 4.7 M weighted) three times, about 9 h and 36.6 M raw once (F1). The unit of `tokens` is
  not defined (raw or weighted), and the guess is off in both directions.
- Rounds are capped per package and per re-opening, and each resume or change request grants more
  (`contracts/JOB.md` "Each resume grants one more hand-check send-back").
- Why it costs: a loop is found by a person reading a standup, hours later (the 14 M hammer).

### F9. Prompts are assembled from stale and contradictory context (read)

- A dated verdict is pasted as a constant. To the Designer, Planner and builders: "The owner played it and called it
  slop (22 Nov), and no person has accepted it since" (`foreman/src/templates.ts:423-427`); to the Planner again
  (`foreman/prompts/planner.md:34`); to the critic twice (`foreman/src/quality.ts:184`, `:213`). It is said of every
  house game, also where the facts moved.
- The `arcade_sport` template (sentences with football, soccer, basketball: `templates.ts:269`) still names
  `engine/packs/hockey` as the house game (`templates.ts:317-318`, `house.ts:51-53`) and scales courts from it
  (`tofu.ts:60`). That pack is the one the owner called "unplayable garbage" on 22 Nov; the teardown's ten faults are
  pasted as "do not copy" beside the instruction to read its files (`templates.ts:304-315`, `:322-333`).
- No file under `foreman/src`, `foreman/prompts` or `engine/cards` names `robot_soccer`, `half_court`,
  `bumper_kart_football`, `shield_wall`, `arsenal_hockey` or `biplane_duel` (grep, 0 hits). The six games rebuilt by
  hand to "step 5 of hockey's stair" are invisible to the pipeline.
- A section missing from a source document is dropped without a word: `if (at < 0) continue;`
  (`foreman/src/roomtext.ts:24-25`, `templates.ts:466-467`). Fourteen call sites paste sections of
  `docs/GAME-QUALITY.md` and `docs/design/METHOD.md` by number (`designer.ts:145-146`, `:327-329`, `:507`,
  `room.ts:44`, `:64-65`, `roomtext.ts:51`, `:88`, `:197`), and both documents belong to "whoever changes the thing"
  (`docs/OWNERSHIP.md`, context `docs`).
- A job's reference copy is cut once: `prepareReference` returns when `ref/` exists (`foreman/src/reference.ts:77-78`).
  A job changed days later briefs its builders from the `API.md` of its first day while the Verifier runs today's
  engine. **Inferred** as a risk; one known symptom was the base ("an old job keeps its old base", `STATE.md` 25 Nov
  ~09:55), which got `foreman rebase`.
- Sure: read.

### F10. The route knowledge is code, and the contract lags it (read)

- Which sentence gets which template is three regular expressions in TypeScript (`templates.ts:145`, `:238`, `:269`,
  `:453-456`); the house bots are a table in code (`house.ts:35-67`); the one core route is a constant
  (`coreroute.ts:44-59`). A new house game needs a code change in at least four modules.
- `contracts/JOB.md` does not contain `rink_sport`, `"base"` as a package kind, `ref/base` or `foreman rebase` (grep,
  0 hits), yet the code writes them (`foreman/src/room_wire.ts:44`, `events.ts:99`, `:267`).
- The strict village reader does not know them either: its package shape has no `kind` and its alternative shape no
  `lifts` (`engine/kernel/world/site/event_schema.gd:47`, `:50-51`), and JOB.md says an unknown key there "breaks the
  village site". A core-route job placed on a village lot would meet it. **Not verified** by a run.
- Why it costs: the route that lands games cheapest (F1) is the one the law does not describe.

### F11. The ledger misreports (read)

- `runMs` is "last event ts minus the first running ts" (`devx/lib/commands/ledger.mjs:80-81`). For
  `fight-colosseum-20261122-1` it prints wall 607m18s and run 546m25s; the running segments sum to 46.7 min. The
  difference is the night the job sat paused before the owner's accept comment.
- No column for promotions, cost per landed version, waste, end stage, model or CLI version; the critic's per-item
  record is in report files nobody sums.
- Tokens are read only from `result` events (`foreman/src/builder/claude-cli.ts:445-457`); a run killed on timeout has
  none, as the matrix admits: "no result event, so no token count" (`foreman/data/capabilities.json`, `tokens.onTimeout`).
  Every `assistant` event of the stream carries `message.usage`; summed per distinct message id it equals the result's
  input side exactly on `echo_blows-r2-builder-s209.json` (30, 68,150 and 888,586) and undercounts output (156 of 8,436).
- Sure: read and computed.

### F12. A dead Foreman's lock can strand a job (read; frequency inferred)

- `foreman.lock` holds a pid; holder alive means `process.kill(pid, 0)` did not throw
  (`foreman/src/joblog.ts:482-489`, `:526-532`, `requests.ts:14-26`). The check and the write are two steps.
- After a hard kill or a reboot, a reused pid makes the lock look held: `run`, `resume` and `cancel` refuse, and
  `change` and `answer` write to `inbox.jsonl` and exit 0 for a Foreman that does not exist (`requests.ts:34-35`).
  Create then says "the builders are still at work on this game" (`engine/ui/foreman_door.gd:209-210`, `:362-379`).
- The identity check that would tell them apart exists for child processes (image name and creation time,
  `foreman/src/orphans.ts:66-85`) and is not used for the lock.
- Sure: read. How often a pid is reused here: not measured.

### F13. An internal error leaves no trace in the log (read)

- `Foreman.run()` only closes the log in `finally` (`foreman/src/foreman.ts:138-153`); an exception from any
  `JSON.parse` of a workspace file or any file operation ends the process with a stack on stderr and exit 2
  (`cli.ts:850-859`). The last `job_state` stays `running`.
- Removes of workspaces and candidates carry no retry (`foreman.ts:666`, `:1150`, `:1179`), while the newer modules do
  (`unmade.ts:57`, `quality.ts:330`); on Windows a file held by a just-ended Godot throws there. **Inferred**.

### F14. The code is at its size ratchets and grows by one-line patches (read)

- `foreman.ts` is held at 2005 lines and `cli.ts` at 861 (`devx/arch.baseline.json:11-12`; budget 600,
  `devx/arch.rules.json:16-17`); `joblog.ts` and `coreroute.ts` are at exactly 600.
- New behaviour is therefore written as many statements on one line: `foreman.ts:24` (11 imports), `:1190`, `:1293`,
  `:1320-1322` (the whole routing of a change request; line 1321 is 947 characters). The class comment says it:
  "one line: foreman.ts is at its size ratchet" (`foreman.ts:49`).
- About 185 lines holding a regular expression, across 21 routing and parsing modules (a grep count, approximate),
  read free text: the builder's answer (`DEVIATIONS:`, `NOT DONE:`, `NEW MOVE:`, `RULE:`, `KIT:`) and the person's
  sentence. A misread costs a round in a real job, for example `NEW MOVE: none` read as a move named "none"
  (`docs/shifts/2026-11-27-juice-day/lanes/T3-editor/REPORT.md:283-290`).
- Why it costs: every fix of the last week had to be squeezed into lines nobody can review.

### F15. The tests run against a stand-in that has fallen behind the engine (read)

- 68 test files drive a fake builder and a fake runner. The fake engine's `verbs.json`
  (`foreman/fixtures/engine/kernel/runner/verbs.json`, last changed 25 Nov) lacks what `engine/kernel/runner/verbs.json`
  has: `invariants --home`, `bot --record`, `capture --hud` and `--strip`, the `replay` verb.
- The real-engine tests are skipped unless `TL_GODOT` is set, and then run an engine snapshot of 11 Nov
  (`foreman/src/test/engine.test.ts:28-31`); the gate step sets no `TL_GODOT`, so they never run there (7 skipped,
  `docs/shifts/2026-11-27-juice-day/VERDICT.md:130`).
- Why it costs: "Every fix was found on a real, paid job; none came from a unit test"
  (`docs/shifts/2026-11-25-day/VERDICT.md:10-11`).

### F16. Builder context: a real but small lever (computed)

- The builder prompt was 41 to 47 thousand characters on 18 Nov and 92 to 97 thousand on 22 Nov. On
  `core_duel-r1`: brief 15.3 k, package 9.1 k, feel 14.7 k, template 8.1 k, house game with the card 24.1 k, rules 3.6 k,
  whole `contracts/PACK.md` 16.4 k. A round-2 prompt repeats all of it; 2,666 of 95,703 characters are new.
- That prompt is about a third of the average context a turn re-reads (about 67 thousand tokens over 323 turns in
  job `20261122-5`; the prompt is about 24 thousand at four characters a token), and cache reads weigh 0.1. Halving
  the prompt saves in the order of a tenth of a run (house estimate from those figures). Not this week's lever.
- 57 of those 323 turns were single runner commands (lint, smoke, a bot), one command per turn by rule
  (`foreman/prompts/builder.md:47-50`). One command for the whole acceptance is cheap to build (WP-09-14).

### F17. What is good and must not be broken (read)

- The log: one writer, one line and one fsync per event, a torn tail cut on open, state folded by the same reducer
  (`foreman/src/joblog.ts:495-600`), and a resume test that stops a job at every event.
- The Verifier's verdict from exit code, last stdout line and report file together, with a stale report removed
  before each run (`foreman/src/verifier.ts:183-304`); clock, starved and never-started runs are not judged.
- Scope: out-of-scope files are put back before anything is verified and the manifest is composed, never built
  (`foreman.ts:729-782`).
- Generate calls: schema and content checks, exact fixes without the model, one repair call, retries that hear every
  earlier problem (`foreman/src/generate.ts`).
- The data-only path, the person gate, the inbox, `foreman explain`, `follow`, `prompts` (a dry print with no model
  call) and `critique` (a dry look), the environment stripped of key-like variables for tool runs, the kernel version
  read from the engine.
- The rulings built into it: labelled lines instead of contract keys (owner, 23 Nov), a person's change is built as
  asked and its balance is a note (27 Nov), bots use a new move by default and the juice pass only on "Make it juicy"
  (30 Nov).

### F18. Models and CLI (read)

- No Claude model id is written in `foreman/src`. The model is the `--model` flag; Create's default file passes the
  aliases `sonnet` (new, plan, run, resume, change) and `opus` (world edit) (`engine/ui/flags/real.json:5-11`,
  `engine/ui/create/create.gd:88`).
- The logs show what the aliases resolved to: `claude-sonnet-5-5` (jobs of 10-11 Nov) and `claude-opus-5-5` (18-22
  Nov). Both are the current Sonnet and Opus in the model table of the session's Claude API reference (cached
  2026-11-03). No swap is planned.
- The evidence is split by date, not by design: 12 of the 15 jobs in `site/` (18 to 22 Nov, the Director's proof
  jobs) ran Opus for every role; every Create job of 24 to 28 Nov ran the default file's Sonnet (F1). No sentence
  was built on both and the ledger has no model column, so nothing compares them. The CLI is started without
  `--effort` and without `--max-budget-usd` (the adapter already understands its stop, `claude-cli.ts:515-517`). The
  `messages-api` adapter is a stub.

## 3. Targets and how they are measured

| # | Target | Instrument | Baseline in the repo | Week's target |
|---|---|---|---|---|
| T1 | Jobs that land: planned jobs that reach a promotion | `tl ledger` column `landed` (WP-09-01) | 5 of 14 planned jobs promoted to 22 Nov, 1 more verified with promotion switched off; 0 of 8 after 21 Nov (computed) | every proof job of day 6 lands or pauses with a reason a person can answer; none ends on a machine fault |
| T2 | Cost of a first version, by route: weighted tokens and running minutes | `tl ledger` columns `first land` (WP-09-01) | Sonnet builders: scratch 4.0 to 4.7 M and 196 to 203 min, once 7.5 M and about 9 h; rink core 1.07 to 3.17 M and 28 to 120 min (quoted, F1) | a house-game variant on the rink core at or under 2.6 M weighted and 45 min (the E5b job 2 figure) on the same model; needs decision 1 to be measured |
| T3 | Waste: builder spend in rounds that never merged or were thrown away | `tl ledger` columns `waste%`, `revise%` (WP-09-01) | 17 % never merged, 3 % thrown away, 31 % revise rounds (computed, 14 jobs to 22 Nov) | rounds caused by a machine fault: 0; never merged at or under 10 % on the proof jobs (house estimate) |
| T4 | Machine faults that reach a builder as feedback | `machine_fault.test.ts` (WP-09-08) and `tl ledger` column `machine` | 1 quoted incident: 2 builder rounds sent for nothing inside a change that took 121 min for a 9.5 min build (F7) | 0 in tests and in proof jobs |
| T5 | Judged measures a builder can edit after their first merge | `measures.test.ts` (WP-09-03); count of `[foreman] measure kept` notes in `tl ledger --wide` | only the tofu bot is kept (F5) | hand tests, PLAYER CHECK bots and every base test are kept |
| T6 | Gate items that carry information | `tl ledger --critic` (WP-09-01) and `foreman critique-set` (WP-09-11) | `slop` passed 3 of 28, `house_game` 1 of 17 (computed) | a table per item for the owner; the gate list becomes data so his answer to decision 3 is a one-line edit |

T1 and T2 cannot be read without paid jobs (decision 1). Without them the week still ships T3 to T6 and the fake
proof of the house route.

## 4. Work packages

### Common setup for every package

- Work in a worktree with a short name: `git worktree add .claude/worktrees/w9-<short> -b w9-<short> main`. Claim
  your files in `.claude/sessions.json` (the "Claim" line of the package); `tl arch` fails on overlapping claims.
- The worktree has no `foreman/node_modules`: run `npm ci` in its `foreman/`. Remove a worktree only with
  `node devx/bin/tl.mjs trees remove <name> --apply` (CLAUDE.md).
- Before the first edit record the suite: `cd foreman && npm test` (it builds first). The last full figure on main was
  537 tests, 530 pass, 0 fail, 7 skipped (`docs/shifts/2026-11-27-juice-day/VERDICT.md:130`); the merges of 30 Nov may
  have added tests. Your acceptance repeats it with 0 fail and no fewer tests.
- One test file: `cd foreman && npm run build && node --test dist/test/<name>.test.js`.
- The gate lines: `node devx/bin/tl.mjs check --tier fast` prints `PASS  foreman.typecheck ... tsc --noEmit clean`;
  `node devx/bin/tl.mjs check --tier full --only foreman.test` prints `PASS  foreman.test ... [N/N] <n> pass, 0 fail`.
- Never rebuild `foreman/dist` in the main checkout (it is what the owner's exe runs; decision 0). Never start a paid
  job, never set `--adapter claude-cli`, unless decision 1 says so. Never launch more than one Godot without the slot
  governor (`docs/shifts/2026-11-29-night/tools/slot.sh`; owner's rule: CPU under 70 %).
- No file over 600 lines (`.ts`, `.mjs`). `foreman.ts`, `cli.ts`, `joblog.ts` and `coreroute.ts` may not grow: move
  code out first (WP-09-02 does it once for all).
- `contracts/*` is the Director's. Where a package needs a contract word, it is listed in section 7 and the package
  works without it.
- Context and change rule, unless a package says otherwise: `foreman` ("typecheck + tests; `contracts/JOB.md` is the
  contract").

---

### WP-09-01: the ledger tells the truth (M)

- **Goal.** `tl ledger` reports running time, landed versions, cost per landed version, waste, end stage, models and
  the critic's per-item record, all from the job directory, so every later package has a before and an after.
- **Why.** F1, F2, F3, F11; targets T1, T2, T3, T6.
- **Claim.** `devx/lib/commands/ledger.mjs`, `devx/test/ledger.test.mjs`, `devx/test/fixtures/ledger/**`.
- **Files and symbols.** `readJob`, `readLedger`, `run_` in `devx/lib/commands/ledger.mjs`. Keep `findHome`,
  `readCalls`, `printCalls` and the `--home` output byte for byte (the Home's command bar is area 08's).
- **Approach, decided.**
  1. Keep every existing JSON key (`wallMs`, `runMs`, tokens, `replans`, `critic`, `editRuns`). Add keys; the schema
     name stays `tl.ledger/1`.
  2. `runningMs`: the sum of the spans from each `job_state` running to the next `job_state` that is not running; an
     open last span ends at the last event that is not a `comment` or an `answer`. `designMs`: first running minus
     `job_created`.
  3. `landed`: the count of `promoted` events; `versions`: their versions. `firstLandMs` and `firstLandWeighted`:
     running time and weighted tokens of every `builder_run` (package and job level) before the first `promoted`.
     `changeMsMedian`, `changeWeightedMedian`: the same between consecutive promotions.
  4. A package builder run is **merged** when a `merge` event of its package with at least one file follows it before
     that package's next `builder_run`. `wasteWeighted` = runs not merged. A run is a **revise** run when the newest
     `queued` event of its package and round before it has a `detail` starting `critic`. `thrownWeighted` = revise
     runs whose next `milestone` event with `kept` says `previous`.
  5. `machine`: `package_state` events with cause `machine_busy`, plus failed `verify` events whose
     `<report minus .json>.verdict.json` holds the flag `runner_timeout` or `spawn_error` (read the file when present).
  6. `endStage`: `design` (no `brief_set`), `plan` (no `plan_set`), `look` (paused, reason `quality`), `phase`
     (paused, reason `phase`), `final` (reason starts `final verification failed`), `hands` (reason holds
     `hand check`), `promotion` (reason starts `promotion refused`), `done`, else `build`.
  7. `models`: distinct `builder_run.model`, package runs and job-level runs apart.
  8. Table: `job, outcome, end, run, landed, 1st land, waste%, revise%, weighted, model`. `--wide` adds the old columns
     and, read from `reports/*-builder-*.json`, turns per builder run and the CLI version of the `init` event.
  9. `--critic`: for every `reports/critic-*.json` with `scores`: per rubric item the count, the count under 0.6 and
     the mean; and looks ok of looks.
- **What not to do.** Do not estimate anything: a figure that cannot be read prints `-`. Do not read `state.json`. Do
  not change the Home table. Do not import from `foreman/` (the command stays dependency-free).
- **Red first.** A fixture log: running, paused with reason `quality` 47 minutes later, a `comment` nine hours after.
  Assert `runningMs` is 47 minutes: there is no such key today, and `runMs` reads over nine hours.
- **Acceptance.**
  ```
  node --test devx/test/ledger.test.mjs          # exit 0, fail 0, the new cases listed
  node devx/bin/tl.mjs check --tier fast         # PASS  devx.test ... ; PASS  arch ...
  node devx/bin/tl.mjs ledger                    # last line {"schema":"tl.devx/1","cmd":"ledger","ok":true,"exit":0}
  node devx/bin/tl.mjs ledger --critic
  ```
  On the main checkout's `site/` (found from a worktree through the git common directory, `ledger.mjs:50-51`) the
  figures must agree with this plan's within 5 %: `fight-colosseum-20261122-1` runs 46 to 47 min; the 15 real jobs
  run 690 min in total; over the 14 jobs whose logs carry cache reads: builder weighted 22.5 M in 95 runs, job-level
  5.6 M, never merged 3.8 M (17 %), revise 6.9 M (31 %), thrown away 0.7 M (3 %); 67 looks, 7 ok; `slop` 25 of 28
  under the threshold in the jobs of 21-22 Nov. A job whose builder runs carry no `tokensCacheRead` has no weighted
  figure (print `-`, leave it out of the shares). Where yours differs by more, print both definitions in your report.
- **Size** M. **Depends on** nothing. **Risk** low; rollback is the one file.
- **Context.** `devx`: "`tl check --tier fast`".

---

### WP-09-02: make room in `foreman.ts` and `cli.ts` (L)

- **Goal.** Move code out, change no behaviour, so the week's packages can add lines as lines.
- **Why.** F14. Every package below that touches `foreman.ts` or `cli.ts` comes after this one.
- **Claim.** `foreman/src/foreman.ts`, `foreman/src/cli.ts`, `foreman/src/coreroute.ts`, `foreman/src/p10gate.ts`,
  `foreman/src/budget.ts`, and the new files named below.
- **Moves, decided** (line numbers as of `e58344b0`).
  1. `src/verifyloop.ts`: `verifyLogged`, `starvedVerdict`, `loadNow`, `referencePack`, `measureMachine`,
     `verifyOnce`, `verifyTwice` (`foreman.ts:921-1099`) and the starved counters (`:1204-1219`).
  2. `src/workspace.ts`: the carried manifest fields, `wsMembers`, `writeMembers`, `ensureWs`, `refreshWs`,
     `dropOutOfScope`, `mergeSet`, `removedSet` (`foreman.ts:526-811`).
  3. `src/kitgate.ts`: `packFigures`, `kitBefore`, `kitRegression` (`foreman.ts:1370-1440`).
  4. `src/changeroute.ts`: the body of `applyChangeRequests` (`foreman.ts:1281-1327`), rewritten one statement a line,
     appending the same events in the same order.
  5. `src/buildercall.ts`: `feedback`, `buildPrompt`, `presentValues`, `startFromBase`, `callBuilder`
     (`foreman.ts:1590-1842`).
  6. From `cli.ts`: `runJob` (`:304-375`) to `src/cli_run.ts`; `followLog` (`:377-437`) to `src/follow.ts`;
     `JobConfig` and `readJobConfig` (`:173-195`) to `src/jobconfig.ts`; the `plan`, `prompts` and `verify` cases to
     `src/cli_plan.ts`, `src/cli_prompts.ts`, `src/cli_verify.ts`.
  7. From `coreroute.ts`: the measured check (`rinkCheckLine`, `figuresOf`, `rinkCheckRun`, `runRinkCheck`,
     `fakeRinkCheck`, `:408-518`) to `src/rinkcheck.ts`.
  8. The moved functions take a host object as `p10gate.ts` does (`GateHost`, `foreman.ts:112-131`); widen it in a new
     `src/host.ts` instead of passing `this`.
  9. Every name a test imports stays importable from where it is imported today (`export { ... } from`).
- **Two seams, no behaviour** (so later packages stay out of `foreman.ts`).
  - `src/promohooks.ts`: `export async function afterPromotionPictures(h, nth, shots): Promise<void> {}`, awaited in
    `finish()` right after `promotionErrors` (`foreman.ts:1902-1903`).
  - `budget.ts`: `export function spendStop(state, events, o): string | undefined { return undefined; }`, called (a) in
    `schedule()` before a package task is started (`foreman.ts:444-459`): a defined answer starts nothing new; (b) in
    `runOpen()` after `schedule()` returns and the inbox was taken (`:258-263`): a defined answer appends
    `job_state {state: "paused", reason: <the answer>}` and breaks.
- **What not to do.** No rename of an event, a note's first words or a `detail` prefix. No logic change, not even an
  obvious fix: write what you see into your report. Do not run `tl arch --update-baseline`.
- **Acceptance.**
  ```
  wc -l foreman/src/foreman.ts foreman/src/cli.ts foreman/src/coreroute.ts   # at most 1300, 600 and 520
  node devx/bin/tl.mjs arch                                                # PASS  arch (size-ratchet has no finding)
  cd foreman && npm test                                                   # the same pass, fail 0 and skip counts as before
  git diff --stat main -- foreman/src/test                                 # only import lines changed, if any
  ```
  And one behaviour proof: `node dist/cli.js init-fixture <tmp>/a` then `node dist/cli.js run <tmp>/a --adapter fake
  --quiet`, on main and on the branch; the two `job.jsonl` files are equal once `ts` is removed from every line.
- **Size** L. **Depends on** nothing; runs alone on these files on day 1.
- **Risk.** A method that used private state through `this` (`busyThisRun`, `starvedByPackage`) loses it in the move:
  keep such state in the Foreman and hand it through the host. Rollback: revert the merge; nothing else changed.

---

### WP-09-03: every measure the Foreman judges by is the Foreman's (M)

- **Goal.** After its first merge a judged test cannot be changed by a builder round; a base's tests cannot be
  changed at all.
- **Why.** F5, F4; target T5.
- **Claim.** `foreman/src/handcheck.ts`, `foreman/src/testing/fake-runner-core.ts`, `foreman/src/test/hands.test.ts`,
  `foreman/src/test/measures.test.ts`, `foreman/prompts/builder.md`.
- **Approach, decided.**
  1. `measureTests` (`handcheck.ts:199-215`) returns the union of: the tofu bot and what it loads (as now); for a job
     whose card has `hands`, each `tests/bot_hand_<hand>.gd` and what it loads; every PLAYER CHECK bot the plan's
     contracts name (`playerChecks(h.s.plan)`, `playercheck.ts`) and what it loads.
  2. Those are kept from their first merge on: the rule in `keepMeasures` (`:218-232`) is unchanged (the file exists
     in `pack/`).
  3. New: on a plan with a package of kind `base`, every file under `tests/` that the base ships
     (`ref/base/<base>/tests/**`, `coreroute.ts` `baseRefDir`) is a measure from the start. `keepMeasures` puts back
     the base's bytes, not `pack/`'s.
  4. The note keeps its first words `[foreman] measure kept` (`MEASURE_KEPT`); Create already shows it as "Not
     applied" (lane T item 9).
  5. The hand-check send-back text (`handcheck.ts:134`) loses "do not make the test lie about won" and says the hand
     tests are kept as merged: change the game.
  6. The fake runner: a bot's `won` comes from `FAKE_WON(<n>)` in the bot script (`fake-runner-core.ts:497-498`). Add
     a marker a game file carries, `FAKE_HAND(<bot file stem>,<n>)`, read from any file outside `tests/`; it wins over
     the script's own marker. Rewrite cases 4 and 6 of `hands.test.ts` to fix the game through that marker.
  7. `prompts/builder.md`, the paragraph "The measure is the Foreman's" (`:97-100`): name hand tests, PLAYER CHECK
     bots and a base's tests beside the tofu bot.
- **What not to do.** Do not freeze ordinary acceptance bots: a change may need to edit them, and the what-changed
  card already names a changed test. Do not add an unfreeze command (decision 8). Do not touch `foreman.ts`: the call
  at `foreman.ts:862` already runs before verification.
- **Red first.** `measures.test.ts`: (a) round 2 of a package rewrites its merged `tests/bot_hand_perfect.gd`: the
  verified file must equal `pack/`'s and a `measure kept` note must name it; today the rewrite stands. (b) On a base
  plan a cartridge package with `tests/**` in scope edits `tests/bot_first_match.gd`: it must equal the base's file.
  (c) A PLAYER CHECK bot edited after its merge is kept. (d) Before the first merge the builder's file stands.
- **Acceptance.**
  ```
  cd foreman && npm run build && node --test dist/test/measures.test.js dist/test/hands.test.js   # fail 0
  cd foreman && npm test                                                                           # fail 0
  ```
- **Size** M. **Depends on** nothing. **Risk.** A real job whose person asks for a rule that a kept test encodes ends
  "Not applied"; that is the honest answer until decision 8. Rollback: revert; no log shape changed.

---

### WP-09-04: prompt sources are checked, verdicts are data, the reference follows the engine (M)

- **Goal.** A prompt cannot silently lose a section, cannot quote a verdict that moved, and a builder reads the API
  the Verifier will run.
- **Why.** F9, F10.
- **Claim.** `foreman/src/roomtext.ts`, `templates.ts`, `quality.ts`, `house.ts`, `reference.ts`, `designer.ts`,
  `room.ts`, new `src/promptsrc.ts`, `foreman/prompts/planner.md`, new `foreman/data/houses.json`,
  `foreman/src/test/prompt_sources.test.ts`.
- **Approach, decided.**
  1. `src/promptsrc.ts` exports one table `PROMPT_SECTIONS`: per prompt role, the source file and the sections it
     pastes. Move the literal lists out of `designer.ts:145-146`, `:327-329`, `:507`, `room.ts:44`, `:64-65`,
     `roomtext.ts:51`, `:88`, `:197`; the call sites read the table. Add the heading lists of `TEMPLATES`
     (`design`, `builder`, `house.readme`).
  2. `missingSections(wanted, file)` in `roomtext.ts`. `qualityText` and `researchSections` write a visible line
     `(section <n> of <file> was not found)` where they skip today.
  3. `foreman prompts <job> --sources` (in `cli_prompts.ts` after WP-09-02; before it, as a function the test calls):
     a table of role, file, heading, characters; exit 1 when one is missing. No model call.
  4. `foreman/data/houses.json` (`tl.foreman.houses/1`, unknown keys are errors): one row per house game with
     `pack`, `standing` (`rejected`, `accepted`, `unplayed`), `date`, `words`. First content, from
     `docs/shifts/STATE.md` "Decisions" and "Now":
     `duel` rejected 2026-11-22 ("kept as landed, returned to later"); `hockey` rejected 2026-11-22; `hokej` accepted
     2026-11-24 ("hockey feel like thirdjam"); `robot_soccer`, `half_court`, `bumper_kart_football`, `shield_wall`,
     `arsenal_hockey`, `biplane_duel` unplayed 2026-11-30 ("built by hand to step 5 of hockey's stair; scripted hands
     only").
  5. `houseStanding(pack)` makes the sentence: rejected: "a working base on this engine, not the quality bar: the
     owner played it and rejected it (<date>)"; accepted: "the owner accepted how it plays (<date>)"; unplayed: "no
     person has played it yet: its figures are scripted hands'". Use it at `templates.ts:423-427`, `quality.ts:184`,
     `:213`, and through a `{{houseStanding}}` variable at `prompts/planner.md:34`.
  6. `reference.ts` `prepareReference` (`:77-78`): when `ref/` exists, compare `API.md`, the four documents of
     `REFERENCE_DOCS` and each core route's documents with the engine's; copy the ones that differ, return their
     names and append one line (time, names) to `ref/REFRESHED.txt`. No caller changes (both callers are in files
     WP-09-02 holds that day). Cards, house packs, seeds and the base are left as cut (`foreman rebase` is the door
     for the base).
- **What not to do.** Do not edit `docs/GAME-QUALITY.md` or `docs/design/METHOD.md`. Do not change which sections a
  prompt pastes. Do not write a log event for the refresh. Do not touch `engine/cards/`.
- **Red first.** (a) A temporary handbook without "## 6. ": `qualityText(["2", "6"], tmp)` must carry a not-found
  line and `missingSections` must return `["6"]`; today section 6 vanishes. (b) With a temporary `houses.json` marking
  `duel` accepted, `houseExcerpt` for the duel must not contain "slop". (c) A job whose `ref/API.md` is one line: after
  `prepareReference` it equals the engine's.
- **Acceptance.**
  ```
  cd foreman && npm run build && node --test dist/test/prompt_sources.test.js    # fail 0
  node dist/cli.js prompts <a copy of fixtures/job-phases> --sources             # exit 0, every row found
  cd foreman && npm test                                                         # fail 0
  ```
  The first test also runs the table against the live documents: every section resolves today (if one does not, that
  is a finding for your report, not a reason to edit the document).
- **Size** M. **Depends on** nothing; `cli_prompts.ts` exists after WP-09-02 (land step 3 after it).
- **Risk.** The Director may word a standing differently: the table is one file. Rollback: revert.

---

### WP-09-05: the fake engine is held to the live runner's verbs (S)

- **Goal.** A runner option the engine gains turns a test red until the stand-in is looked at.
- **Why.** F15.
- **Claim.** `foreman/fixtures/engine-live/**`, `foreman/src/test/fake_parity.test.ts`.
- **Approach, decided.** Do not change the default fixture (dozens of tests pin its event counts). Add a second fake
  engine `foreman/fixtures/engine-live/kernel/runner/verbs.json`, a copy of `engine/kernel/runner/verbs.json`. Tests:
  (1) the copy equals the live file as parsed JSON (skipped with a reason when `engine/` is absent); (2) the paddle
  fixture job runs to `done` through the fake runner started with `--path fixtures/engine-live`; (3) under it a look
  films strips and HUD-on stills (the fake reads its options from the engine it is started with,
  `fake-runner-core.ts:54-60`).
- **What not to do.** No Godot. If the fake cannot serve an option, list it in your report; the owner of
  `fake-runner-core.ts` that day is WP-09-03.
- **Red first.** Write test (1) against a copy of the old fixture: it fails on `home`, `record`, `hud`, `strip` and
  the `replay` verb.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/fake_parity.test.js` with fail 0.
- **Size** S. **Depends on** nothing. **Risk** low: a fixture and tests only. From then on, an engine change to
  `verbs.json` turns this test red until the copy is renewed: that is its purpose. Rollback: delete both.

---

### WP-09-06: a stale Foreman build cannot start a job (S)

- **Goal.** Every build carries what it was built from, and a command that spends tokens or runs the engine refuses a
  build older than its source.
- **Why.** F6.
- **Claim.** `foreman/package.json`, `foreman/scripts/write-build-stamp.mjs`, `foreman/src/buildstamp.ts`,
  `foreman/src/cli.ts` (one call), `foreman/src/test/buildstamp.test.ts`.
- **Approach, decided.**
  1. `scripts/write-build-stamp.mjs` writes `dist/BUILD.json`: `{schema: "tl.foreman.build/1", srcHash, builtAt,
     files}`. `srcHash` is a sha1 over the sorted relative paths and bytes of `src/**/*.ts` without `src/test/**`,
     `prompts/**` and `data/**`.
  2. `package.json`: `build` and `pretest` become `tsc -p tsconfig.json && node scripts/write-build-stamp.mjs`.
  3. `buildStatus(pkgRoot)`: `fresh`, `stale` (with the count of files that differ), `unstamped`, or `no-source` (a
     `dist` without `src` beside it counts as fresh).
  4. In `main()`: for `new`, `redesign`, `plan`, `run`, `resume`, `change`, `phase`, `rebase`, `place`, `world-edit`
     and `critique`, a stale or unstamped build prints one line to stderr, `foreman: this build is older than its
     source (built <time>, <n> source file(s) changed since): run "npm run build" in foreman/`, and exits 2. The
     environment variable `TL_FOREMAN_STALE_OK=1` lets a developer through. Read-only commands print the same line as
     a warning and go on.
  5. `foreman probe` prints `build       <first 12 of srcHash> <builtAt> (fresh|STALE)` and the CLI version with
     whether its capability entry was observed for that version. `runJob` prints `foreman  build <12> <builtAt>` first
     (the door's log keeps it).
- **What not to do.** No auto-build. No change in `engine/ui/` (the door shows the last line of a failed step
  already, `foreman_door.gd:308-311`). Do not hash `node_modules` or `dist`.
- **Red first.** `buildstamp.test.ts`: a temporary package root with `src/a.ts` and a `dist/BUILD.json` of another
  hash gives `stale`; then a copy of `dist` beside a changed `src` started as a process (`node <tmp>/dist/cli.js run
  x`) exits 2 with the line. Neither exists today.
- **Acceptance.**
  ```
  cd foreman && npm run build && node dist/cli.js probe --adapter fake      # a "build" line ending in (fresh)
  cd foreman && npm run build && node --test dist/test/buildstamp.test.js   # fail 0
  cd foreman && npm test                                                    # fail 0
  ```
  By hand in your worktree: add a blank line to `src/paths.ts`, run `node dist/cli.js run fixtures/job-paddle
  --adapter fake`: exit 2 and the line; undo the edit.
- **Size** S. **Depends on** WP-09-02 (`cli.ts` has room).
- **Risk.** The Home's command bar goes through the same door: with a stale build it now shows this line instead of
  running old code (tell area 08; section 6). Rollback: revert; `BUILD.json` is ignored by git.

---

### WP-09-07: a Foreman error is in the log, and a killed run is counted (S)

- **Goal.** A job never stays `running` after its Foreman died of its own error, and a timed-out builder run has
  tokens.
- **Why.** F13, F11.
- **Claim.** `foreman/src/foreman.ts` (the `run` method only), `foreman/src/builder/claude-cli.ts`,
  `foreman/data/capabilities.json`, `foreman/fixtures/envelopes/**`, `foreman/src/test/crash_log.test.ts`.
- **Approach, decided.**
  1. `Foreman.run()` (`foreman.ts:138-153`): catch what `runOpen` throws. Write the stack to
     `reports/foreman-error-s<next seq>.txt`, then try to append `job_state {state: "paused", reason: "foreman error:
     <message, clipped to 300>; see reports/foreman-error-s<n>.txt; continue with: foreman resume <job>"}`, then
     rethrow (exit 2 stays). The append is inside its own try: a writer killed by the test seam (`afterAppend`,
     `joblog.ts:573-581`) must write nothing more. Record only when this run has already written its `job_state`
     running (`foreman.ts:201-205`): a refusal before that (no plan, a missing `verbs.json`, an unreadable kernel
     version) changes nothing in the log, as today.
  2. Add `maxRetries: 5, retryDelay: 100` to the three removes named in F13 (now in `workspace.ts` and
     `foreman.ts` after WP-09-02).
  3. `claude-cli.ts` `normalize` (`:445-457`): when the stream has no `result` event, take the last `message.usage` of
     each distinct `message.id` of the `assistant` events: `tokensIn` = input + cache creation + cache read,
     `tokensCacheRead` = cache read, `tokensOut` = output (a lower bound). Say so in `capabilities.json`
     `tokens.onTimeout`.
  4. A new reduced envelope cut from a real stream (no identity fields, as the four existing ones) with assistant
     events and no result.
- **What not to do.** Do not turn an error into `failed`: the work so far stands and resume is the next step. Do not
  catch inside `runPackage`.
- **Red first.** (a) A verifier stub that throws a plain `Error` on its second call: the last `job_state` must be
  `paused` with a reason starting `foreman error:`; today it is `running`. (b) `normalize` on the new envelope with
  `timedOut` true: `tokensIn` must be above 0; today it is undefined.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/crash_log.test.js dist/test/builder.test.js`
  with fail 0; `npm test` with fail 0, including the stop-at-every-event resume tests.
- **Size** S. **Depends on** WP-09-02. **Risk.** The catch must not swallow the simulated kills the resume tests use;
  they are the check. A job paused by an error resumes into the same error if its cause is in the files: the reason
  and the stack file then say so twice, which is still better than `running`. Rollback: revert.

---

### WP-09-08: a machine fault is never a builder's failure (M)

- **Goal.** A runner the Foreman killed on its own clock, or could not start, is tried again on a quiet machine and
  then ends without a verdict: nothing goes to a builder, no round is spent.
- **Why.** F7; targets T3, T4.
- **Claim.** `foreman/src/verifyloop.ts`, `foreman/src/machine.ts`, `foreman/src/handcheck.ts`,
  `foreman/src/foreman.ts` (`finish` only), `foreman/src/testing/fake-runner-core.ts`,
  `foreman/src/test/machine_fault.test.ts`.
- **Approach, decided.**
  1. `machine.ts`: `machineFault(vr)` returns `"timeout"` for the flag `runner_timeout`, `"spawn"` for `spawn_error`,
     else undefined.
  2. In `verifyLogged`, before the clock branch: on a machine fault write the note `[foreman] inconclusive: machine
     busy. <verb> on <where> was stopped by the Foreman's own time limit after <ms> ms (or: could not be started:
     <error>); the engine's watchdog did not stop it, so this is no verdict about the pack`, wait with `waitForQuiet`
     (`machine.ts:153-161`), and run once more with twice the time limit (`Verifier.run` takes `timeoutMs`,
     `verifier.ts:172`).
  3. If the second run gives a real report, it decides. If it faults again: read the machine (`measureMachine`). Busy,
     or the processor above `busyCpuPct`: the result is `inconclusive` (package blocked with cause `machine_busy`, job
     paused, as for a clock failure). Quiet and the reference pack passed: report it to the builder as "did not finish
     within <ms> ms twice on a quiet machine (reference pack passed: <report>)". That case is a real hang.
  4. The reference run's report is named with the package: `reference-smoke-for-<verb>-<package or "pack">`.
  5. `runHandChecks` (`handcheck.ts:83-94`): any inconclusive seed is replaced by the next seed, as a never-started
     one is (at most 3); if a seed still has no verdict the whole check returns `inconclusive`, and `finish()` writes
     `job_state paused` with the machine-busy reason instead of a failure (`foreman.ts:1895-1896`).
  6. The fake runner: `FAKE_RUNNER_HANGS=<n>` makes the first n runs of pack code hang, counted in a file beside the
     reports as `FAKE_RUNNER_LOAD_TRIPS` is.
- **What not to do.** Do not raise the default time limit. Do not retry more than once. Do not treat
  `report_missing` or `stdout_not_json` alone as a machine fault (a crashed pack looks like that).
- **Red first.** `machine_fault.test.ts`, with a verifier time limit of a few hundred milliseconds: (1) one hang, then
  a pass: the package is promoted in round 1 with exactly one `builder_run`; today a second builder round runs. (2)
  Hangs on both tries with a busy reference: package `blocked` with cause `machine_busy`, job paused, one
  `builder_run`. (3) Hangs twice on a quiet machine: the next prompt names both runs. (4) Two packages measuring at
  once leave two reference reports. (5) A hand seed that hangs once does not fail the job.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/machine_fault.test.js` with fail 0;
  `npm test` with fail 0.
- **Size** M. **Depends on** WP-09-02, WP-09-03 (same file `handcheck.ts`), WP-09-07 (same file `foreman.ts`).
- **Risk.** A pack that truly hangs past the engine's watchdog now costs two long waits before the builder hears of
  it. Accepted: the engine's watchdog exists to make that rare (`contracts/RUNNER.md` "Limits count processor time").
  Rollback: revert; the notes it writes use the existing `[foreman] inconclusive: machine busy` words.

---

### WP-09-09: a dead Foreman's lock is recognized (S)

- **Goal.** A lock left by a killed Foreman never blocks `resume` and never swallows a request.
- **Why.** F12.
- **Claim.** `foreman/src/joblog.ts`, `foreman/src/requests.ts`, new `foreman/src/lockid.ts`,
  `foreman/src/test/lock_identity.test.ts`.
- **Approach, decided.**
  1. The lock file keeps its content (a pid): `engine/ui/job_model.gd` reads it.
  2. `lockid.ts`: `holder(pid)` returns `alive` and `foreman` (`true`, `false` or `unknown`). On Windows, when the pid
     is alive, one `Get-CimInstance Win32_Process -Filter "ProcessId=<pid>"` call (the form `orphans.ts:66-70` uses)
     gives the image name and command line: not `node.exe`, or a readable command line without `cli.js` and without
     `foreman`, is `false`. Anything unreadable is `unknown`. Elsewhere `unknown`.
  3. A lock is stale only when `alive` is false or `foreman` is `false`. `unknown` counts as held, as today.
  4. `acquireLock(dir)`: create with the flag `wx`; on `EEXIST` read it, ask `holder`, remove a stale one and try
     once more. Move `pidAlive` and the lock lines out of `joblog.ts` (`:482-489`, `:526-532`); the file must not
     grow.
  5. `lockHolder` (`requests.ts:14-26`) uses `holder`: a stale lock reads as not alive, so `change` and `answer`
     write the log themselves.
- **What not to do.** No heartbeat file, no second lock file (the job directory's file list is contract).
- **Red first.** On Windows: a lock holding the pid of a live `node -e "setTimeout(()=>{},30000)"` process.
  `JobLog.open` must succeed and replace the lock; today it throws "another Foreman (pid N) holds". And
  `requestChange` on that job must write a `change_requested` event, not an inbox line. The test is skipped elsewhere
  with a reason, as `robust.test.ts:29` does.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/lock_identity.test.js dist/test/robust.test.js`
  with fail 0; `wc -l foreman/src/joblog.ts` at most 600.
- **Size** S. **Depends on** nothing. **Risk.** Calling a live Foreman's lock stale would let two writers into one
  log: that is why only a process proven not to be a Foreman counts, and `unknown` stays held. The identity call
  costs under a second and runs only when a live foreign pid holds the lock. Rollback: revert.
- **Note for area 10.** `engine/ui/foreman_door.gd:362-379` asks `tasklist` for the pid alone and has the same blind
  spot; this package does not edit it.

---

### WP-09-10: a job that outruns its estimate pauses for the person (M)

- **Goal.** A cap on what a job may spend between two decisions of a person, off until the owner sets the numbers.
- **Why.** F8; target T3.
- **Claim.** `foreman/src/budget.ts`, `foreman/src/options.ts`, `foreman/src/cli_run.ts`, `foreman/src/cli_args.ts`,
  `foreman/src/explain.ts`, `foreman/src/test/spend.test.ts`.
- **Approach, decided.**
  1. `spendStop(state, events, o)` in `budget.ts` (the seam of WP-09-02) becomes real. Spent = weighted tokens
     (`weightedTokens`, `joblog.ts:251`) of every `builder_run` after the latest of these **window starts**:
     `brief_approved`, the last `promoted`, the last `change_requested`, and a `job_state` running that follows a
     pause whose reason starts `spend:`. A phase pass, a quality answer and a builder's question do not start a
     window: they decide content, not spend.
  2. The cap, before the first promotion: `--spend-cap <weighted tokens>`; else `--spend-factor <k>` times
     `state.estimate.tokens` when both exist. In a change after a promotion: `--change-cap <weighted tokens>` when
     given. No flag: no cap (today's behaviour).
  3. Over the cap: `spendStop` returns `spend: <spent> weighted tokens since <the decision, in words>, cap <cap>;
     the estimate was <e>. Continue with: foreman resume <job>`. The seams do the rest: no new builder starts, running
     ones finish, the job pauses (exit 3).
  4. A plain `resume` continues and opens a fresh window (the person typed it: that is the decision). No new flag,
     no new event, no new key.
  5. `foreman status` and `explain` already print a pause's reason (`explain.ts:149-152`); add the spent figure
     against the cap to `explain`'s head line when a cap is set.
- **What not to do.** Do not stop a running builder. Do not add a budget kind (`events.ts:41` is contract). Do not
  put numbers into `engine/ui/flags/real.json` (decision 5, area 10).
- **Red first.** `spend.test.ts`: fake builder steps that report tokens, `--spend-cap 1000`: the job must pause with a
  reason starting `spend:` after the run that crossed it, and `resume` must go on to `done`. Today it runs through.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/spend.test.js` with fail 0; `npm test` with
  fail 0 (no flag given anywhere else, so nothing else moves).
- **Size** M. **Depends on** WP-09-02. **Risk.** A cap set too low pauses healthy jobs and trains people to resume
  without reading; that is why the numbers are the owner's (decision 5). Rollback: drop the flags; the seam returns
  undefined.

---

### WP-09-11: the critic's gate is data, and it can be calibrated (M)

- **Goal.** Which rubric items decide a look is one file; one command scores a set of packs so the owner can see
  whether an item separates games he rejected from games he accepts.
- **Why.** F3; target T6; decision 3.
- **Claim.** `foreman/src/designer.ts` (`critic` only), new `foreman/data/critic-gate.json`, new
  `foreman/src/packjob.ts`, new `foreman/src/cli_calibrate.ts`, `foreman/src/cli.ts` (one case),
  `foreman/src/test/critic_gate.test.ts`.
- **Approach, decided.**
  1. `foreman/data/critic-gate.json` (`tl.foreman.critic-gate/1`): `threshold` 0.6 and `notes_only: []`. `critic()`
     (`designer.ts:484-530`) computes `allPass` over the rubric items not listed in `notes_only`; listed items are
     still scored and still in the report and the notes. The default file changes nothing.
  2. `packjob.ts`: a throwaway job directory around a pack directory: a synthetic log (`job_created`, a minimal
     `brief_set`, `brief_approved`, a one-package `plan_set`, the package merged and promoted) and `pack/` as a copy.
     It lets the existing dry look (`cli_critique.ts`; read it first for what it needs of a job) film and judge a
     pack that no job built.
  3. `foreman critique-set --packs <dir,dir,...> --groups <json> --out <dir>`: for each pack one dry look, then
     `calibration.md`: a row per pack with every item's score; per item the minimum, median and maximum by group.
     With `--adapter fake` the critic is scripted.
  4. The table's last column says for each item whether its ranges overlap between the groups.
- **What not to do.** Do not change the default gate. Do not run it with a real adapter without decision 1 (it films
  through Godot and makes one model call per pack).
- **Red first.** `critic_gate.test.ts`: with `notes_only: ["slop"]` and a scripted answer scoring `slop` 0 and every
  other item 0.8, the look is ok and its notes still name the slop finding; with the default file the same answer is
  NOT ok.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/critic_gate.test.js` with fail 0; a fake run:
  `node dist/cli.js critique-set --packs <two fixture packs> --groups <json> --out <tmp> --adapter fake --runner fake`
  writes `calibration.md` with two rows.
- **Size** M. **Depends on** WP-09-02, WP-09-04 (same file `designer.ts`, earlier day). **Risk.** Twelve packs are a
  small set: the table shows ranges, it proves nothing by itself, and the report must say so. Rollback: the default
  gate file is today's behaviour; delete the command.
- **Paid step, only with decision 1.** The set: the six house games of `engine/packs/` and the last Create version of
  the same six under `.tl/proof-games/` of the main checkout (per-machine state; the folders the teardowns of 29 Nov
  copied from, for example `n_robot_taught` and `n_kart_shelled`). Twelve looks.

---

### WP-09-12: a job starts from a house game on the rink core (L)

- **Goal.** `foreman new "<sentence>" --house <folder>` designs, plans, builds and changes a game that begins as a
  copy of `engine/packs/<folder>` (robot soccer, Arsenal hockey), held to the rink route's floor tests and the
  core's measured check.
- **Why.** F1, F9, F10; direction 10 ("a few deep genre cores, many cartridges ... 'Robot soccer' is the test: the
  second cartridge on hockey's core", `docs/design/DIRECTIONS.md:51-55`); targets T1, T2.
- **Claim.** new `foreman/src/houseroute.ts`, `coreroute.ts`, `templates.ts`, `coregate.ts`, `coreplan.ts`,
  `fastchange.ts`, `phases.ts`, `roomtext.ts`, `room.ts`, `designer.ts`, `designfix.ts`, `designctx.ts`,
  `cli_design.ts`, `cli_args.ts`, `cli_plan.ts`, `cli_rebase.ts`, `reference.ts`, `buildercall.ts`, `foreman.ts`
  (`jobIdentity` and its `coreRouteOf` calls), `foreman/prompts/designer.md`, `concept.md`,
  `foreman/src/test/house_route.test.ts`.
- **Design decisions, all made.**
  1. **The record is a labelled line**, as the owner ruled for design lines on 23 Nov ("no contract keys"):
     `HOUSE: packs/<folder>` in `brief.rules`, after the method lines. `houseLine(rules)` in `houseroute.ts` reads it;
     exactly one is allowed.
  2. **Who writes it.** `foreman new --house <folder>` checks that `engine/packs/<folder>/pack.json` exists and that
     its data names a game cartridge (`baseCartridges(dir).game`, `coreroute.ts:109-120`); otherwise a usage error.
     The design step is told the house, must write the line, and `designerExactFix` inserts it when it is the only
     thing missing. A redesign reads it back from the previous brief.
  3. **Template.** A house on the rink core is a rink-core game: the concept's template id is `rink_sport` whatever
     the sentence's words say; `conceptTemplateProblems` (`templates.ts:520-530`) skips the sentence rule when a
     house is given. No new template id (the enum is contract, `room_wire.ts:44`).
  4. **Route.** `coreRouteOf(template, rules?)`: for `rink_sport` with a HOUSE line it returns the rink route with
     `house: <folder>`, `base: <folder>`, `baseFrom: "packs"`. `baseEngineDir` and `baseRefDir`
     (`coreroute.ts:62-64`) answer `engine/packs/<folder>` and `ref/packs/<folder>` then. The house's cartridge is
     read from the pack (`baseCartridges`), not from the constant. Pass `brief.rules` at every call site
     (`git grep -n "coreRouteOf(" foreman/src` lists 13 and the definition, in 9 files) and in `jobCore`
     (`coregate.ts:35`). The second argument is optional, so a caller without a brief keeps today's answer.
  5. **Reference.** `ensureHouseRef(refDir, engineDir, folder)` copies the house into `ref/packs/<folder>` when it is
     not there; called where the reference is prepared for `plan` and `run`.
  6. **Base package and the floor.** `basePackage` (`coreroute.ts:140-156`) from the house: scope from its files,
     capabilities, assets and cameras from its manifest, the contract "Start from the house game: the Foreman copies
     engine/packs/<folder>/ ...". Tests: a house game's own tests pin its own numbers (robot soccer's `bot_gym.gd`
     holds its tempo rows), and a variant changes numbers. So the job registers only the **floor**: the house tests
     whose file names the rink base's manifest also lists (read live from `engine/templates/rink_game/pack.json`:
     today `tests/bot_match_hand.gd`, `tests/bot_first_match.gd`, `tests/bot_skin.gd`, `tests/bot_toys.gd`; both
     house games carry all four), plus any house test with a comment line starting `VARIANT FLOOR:` (none today: the
     offer to areas 01 and 05 in section 6). The other house tests are copied and left out of the job's manifest, as
     the ladder cells already are, and the base round's note names them. The final verification runs the floor.
     `measureTests` (WP-09-03) takes the base directory from the route, so the floor is kept from the start as the
     house ships it.
  7. **Manifest.** `jobIdentity` (`foreman.ts:516-523`) writes the `base` the house's own `pack.json` declares
     (`rink_game` for robot soccer, none for Arsenal), never the folder name: lint resolves `base` under
     `engine/templates/` only.
  8. **Plan.** The core plan rules stand (`corePlanProblems`, `coreroute.ts:179-203`): the cartridge package owns the
     house's game cartridge and its rules sidecar, the skin package `data/skin.json`. The card stays `card.rink_core`
     until a card of the house exists (decision 6).
  9. **Checks.** The measured check compares the game's cartridge with the house's cartridge in `ref/packs/<folder>`
     (`coregate.ts:121`). The data-only path is unchanged.
  10. **Rebase.** `foreman rebase` on such a job refuses in words ("this game started from a house game; rebase moves
      games on the rink_game base").
  11. **Prompts.** The design and Planner excerpts (`coreExcerpt`, `coreroute.ts:576-600`) say "the house game
      engine/packs/<folder>" where they say "the base", paste the house README up to its first code section
      (`readmeForDesign`), and carry the standing sentence of WP-09-04.
- **What not to do.** No route for house games that carry their own simulation (half-court, karts, biplane, shield
  wall): they need cards and hand tests first (section 6). No Create button (area 10). No change of the route for a
  job without a HOUSE line: every test of `core_route.test.ts` passes unchanged. No edit of `engine/packs/**`.
- **Red first.** `house_route.test.ts`, on a fake engine with a small house pack shaped like robot soccer (follow how
  `core_route.test.ts` builds its base): (1) `new --house` gives a brief whose rules hold the HOUSE line; today the
  flag is unknown and no line is written. (2) The plan's base package takes its scope from `ref/packs/<folder>` and
  registers the floor tests only; a house test with a `VARIANT FLOOR:` line joins them. (3) A run copies the house,
  writes the house's `base` into `pack.json`, edits the house's cartridge and promotes v0.1.0. (4) "make the goals
  wider" takes the data-only path to v0.1.1. (5) Stopped at every event and resumed, the pack is the same. (6) A
  floor test edited by a builder is put back.
- **Acceptance.**
  ```
  cd foreman && npm run build && node --test dist/test/house_route.test.js dist/test/core_route.test.js   # fail 0
  cd foreman && npm test                                                                                   # fail 0
  node dist/cli.js prompts <the test's job copy> --designer      # shows the house section and the HOUSE rule
  ```
- **Size** L. **Depends on** WP-09-02, WP-09-03, WP-09-04.
- **Risk.** The call sites: one left without `rules` silently takes the plain rink route. The test in (3) asserts
  the copied files and the cartridge name, which catches the ones on the build path; read the other callers by hand
  (`phases.ts`, `fastchange.ts`, `roomtext.ts`). A variant is held to the floor, not to the house game's tuning
  tests: say so in the handoff, with the house tests the job did not run. Rollback: revert; a brief with a HOUSE
  line then plans as a plain rink job from the `rink_game` base, so stop any such job before the revert.

---

### WP-09-13: the screen is read at every promotion (M)

- **Goal.** At each promotion a model reads the game's HUD-on pictures as text and the Foreman says, as a note, which
  of the design's keys the screen never names.
- **Why.** F4: the first defect of both teardowns was a screen that does not name the keys.
- **Claim.** new `foreman/src/screenfacts.ts`, `foreman/src/promohooks.ts`, new `foreman/prompts/screen-facts.md`,
  `foreman/src/generate.ts` (one role name), `foreman/src/test/screen_facts.test.ts`.
- **Approach, decided.**
  1. Through the seam of WP-09-02 (`afterPromotionPictures`), when the runner lists `capture --hud` (`hudOn`,
     `quality.ts:47`) and the critic is not switched off: three HUD-on stills of the first manifest test, at frame 60
     (the opening screen) and at the two frames `captureFramesFor` gives for that test (`foreman.ts:1466-1470`). On
     the data-only path: the one promotion picture.
  2. One generate call, role `screen_reader`, with the stills and `prompts/screen-facts.md`. The answer is facts, no
     scores: `{keys_named: string[], movement_named: boolean, win_condition_named: boolean, texts: string[],
     clipped_text: string[]}`.
  3. `keyTokens(text)` reads keys from the design: `brief.design.verbs[].input` and `brief.controls`; for a game
     with a HOUSE line, the key table of the house README. One tokenizer for W A S D, arrows, mouse buttons, Space,
     Shift, Ctrl, Tab, Enter and single letters.
  4. A verb whose key is in no still's `keys_named` is a finding; so is `movement_named: false`.
  5. The result is a report `reports/screen-promotion<n>-s<seq>.json` (`tl.foreman.screen/1`) and one note on the
     package re-opened last (or the root): `[foreman] screen: the screen does not name <verb> (<key>), ...`. Nothing
     is refused and no round is sent, in line with "a person's change is built as asked" (27 Nov).
  6. An engine without `--hud`: the note says "screen not read: this engine films without the HUD".
- **What not to do.** No taste question in the prompt. No gate. No second critic call.
- **Red first.** `screen_facts.test.ts` with a scripted reader answer naming only Space and F, and a design whose
  verbs use W A S D, Space and F: the note must name the move verb and W A S D; today no note exists.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/screen_facts.test.js` with fail 0; `npm test`
  with fail 0.
- **Size** M. **Depends on** WP-09-02.
- **Limit, said plainly.** A model reading a picture can misread. This is a note for a person, and the durable form
  is a runner metric of the HUD's visible strings (section 6, areas 06 and 10). It adds one small model call and up
  to three captures to every promotion. Rollback: empty the hook.

---

### WP-09-14: the builder checks its whole acceptance with one command (M)

- **Goal.** One allowed command runs the package's acceptance in order and prints one short line per verb.
- **Why.** F16: 57 of 323 turns in one job were single runner commands.
- **Claim.** new `foreman/src/selfcheck.ts`, `foreman/src/builder/allowlist.ts`, `foreman/src/buildercall.ts`,
  `foreman/prompts/builder.md` (the self-check paragraph), `foreman/src/test/selfcheck.test.ts`.
- **Approach, decided.**
  1. Before a builder run the Foreman writes `ws/<package>.selfcheck.json` beside the workspace (not inside it, so a
     builder cannot write it): the runner, the engine directory, the acceptance with its arguments, the report
     directory.
  2. `dist/selfcheck.js <spec file>` runs each verb with the argv the single commands use, stops at the first
     failure, and prints per verb `{"verb", "ok", "failed_checks", "errors" (the first five), "report"}` and a last
     line `SELFCHECK ok` or `SELFCHECK FAILED at <verb>`.
  3. `deriveBashAllowlist` adds one allow rule for exactly `node <abs selfcheck.js> <abs spec file>`. The single
     commands stay allowed.
  4. Behind the option `--selfcheck-command` (default off) until the allow rule was seen honoured by the real CLI
     (one run of `foreman/scripts/live-preflight.mjs` in its pattern: decision 1).
- **What not to do.** No free arguments to the script. No pipes or shells in it. Do not remove the single commands.
- **Red first.** `selfcheck.test.ts`: against the fake runner, a pack that fails smoke prints lint ok, smoke failed
  and stops; with the option on, the builder prompt holds the command and the allowlist the rule.
- **Acceptance.** `cd foreman && npm run build && node --test dist/test/selfcheck.test.js` with fail 0; `npm test`
  with fail 0.
- **Size** M. **Depends on** WP-09-02; starts from the tree WP-09-12 landed on (both edit `buildercall.ts`).
  **Note.** `ws/<pkg>.selfcheck.json` joins the `ws/<pkg>.*.json` family that `contracts/JOB.md` lists (section 7,
  decision 2). **Risk.** The real CLI may not honour an allow rule for a `node` script; hence the option, off by
  default. Rollback: the option stays off.

---

### WP-09-15: proof, integration and handoff (M)

- **Goal.** The week's before and after in ledger rows, on the merged tree.
- **Why.** Targets T1 to T6.
- **Steps.**
  1. Fake proof of the house route into a temporary site: the scripted job of `house_route.test.ts` run through the
     CLI; `TL_SITE_DIR=<tmp> node devx/bin/tl.mjs ledger` shows it landed with versions 0.1.0 and 0.1.1.
  2. Only with decision 1, on a quiet machine through the slot governor, with a freshly built Foreman on the merged
     tree: job A `--house robot_soccer`, job B the same sentence shape on the plain rink route (the control). Flags as
     `engine/ui/flags/real.json` with the model the owner names (decision 4), plus `--spend-cap 4000000`. Record the
     ledger rows, the `screen` notes and every `[foreman]` note.
  3. Only with decision 1: `foreman critique-set` on the twelve packs of WP-09-11.
  4. `node devx/bin/tl.mjs check --tier fast`, then `--tier full` once on the merged tree; a step that could not run
     is reported as NOT RUN, never as a pass (`docs/GATE-HONESTY.md`). `bash engine/tools/ui.sh selftest` (the panel
     reads job directories; the new pause reasons are plain text).
  5. If area 04's kernel API has landed on main, take its text for `foreman/prompts/juice_pass.md` items 4 to 6
     (`docs/plans/week-2026-12-01/04-feel-audio.md`, WP-04-12); otherwise leave it and say so.
  6. Handoff: a section "Week of 2026-12-01" appended to `foreman/JOURNAL.md`: what landed with its commit, the ledger
     table before (section 3 of this file) and after, each target met or not with the figure, what was not run, the
     open decisions.
- **Acceptance.** The fast tier 5 of 5 PASS; `PASS  foreman.test` with 0 fail; the journal section exists; no claim
  of this plan is left in `.claude/sessions.json`.
- **Size** M. **Depends on** everything landed. **Context.** `foreman` (the journal is `foreman/JOURNAL.md`).

---

### WP-09-16 (stretch, only with decision 7): `foreman revert <job> --to <version>` (L)

Built exactly to lane T3's write-up, which carries the rule, the refusals, the seven steps and the test plan
(`docs/shifts/2026-11-27-juice-day/lanes/T3-editor/REPORT.md:342-394`). It needs a JOB.md entry from the Director
before it lands. Not scheduled; it takes a free day 6 if decisions 1 and 7 leave one.

## 5. Day-by-day schedule

| Day | Packages | Parallel or serial | End-of-day check |
|---|---|---|---|
| 1 | WP-09-02 (tree A, alone on `foreman.ts`, `cli.ts`, `coreroute.ts`); WP-09-01 (tree B, devx); WP-09-03 (tree C); WP-09-04 steps 1, 2, 4, 5, 6 (tree D); WP-09-05 (tree E) | all five in parallel: their claims are disjoint | each tree: `npm test` 0 fail and the fast tier; land order A, B, C, D, E; B's ledger figures agree with section 3 |
| 2 | WP-09-07 then WP-09-08 (tree A, one builder, same files in turn); WP-09-06 (tree B); WP-09-09 (tree C); WP-09-04 step 3 (tree D, small) | A serial inside; A, B, C, D in parallel | merged main: `npm test` 0 fail; `foreman probe` prints a fresh build line; the stop-at-every-event tests pass |
| 3 | WP-09-10 (tree A); WP-09-11 (tree B) | parallel (`cli_run.ts` against `cli.ts`, `budget.ts` against `designer.ts`) | merged main: the fast tier 5 of 5; `PASS foreman.test`; **cut line** |
| 4 | WP-09-12 (tree A, the whole day); WP-09-13 (tree B) | parallel: B stays in its own files and the hook | A: tests 1 to 3 of `house_route.test.ts` green; B landed |
| 5 | WP-09-12 finishes and lands; then WP-09-14 (tree B) | serial: both edit `buildercall.ts`, so WP-09-14 starts from the tree WP-09-12 landed on | merged main: `npm test` 0 fail; `foreman prompts --sources` exit 0 |
| 6 | WP-09-14 lands if it did not on day 5; WP-09-15 steps 1 to 3 (paid ones only with decision 1); fixes of size S from what they show; WP-09-16 only if free and decided | the proofs serial: one Godot user at a time through the slot governor | the ledger rows of the proofs written down; nothing left running |
| 7 | WP-09-15 steps 4 to 6 | serial | the fast tier and one full tier read on a quiet machine; the journal section |

**If only 3 days happen**, what ships: WP-09-01 to WP-09-11. The ledger is truthful; a stale build cannot start a
job; a machine fault costs no builder round; the measures the Foreman judges by cannot be edited by the builder they
judge; a dead lock cannot strand a job; an error is in the log; a prompt cannot lose a section or quote a verdict that
moved; a spend cap and the critic's gate list exist as switches for the owner. The house route and the screen reader
do not ship.

## 6. Cross-area dependencies and collisions

| Area | Files or symbols both may touch | What this plan needs or offers | Order |
|---|---|---|---|
| 10 designer-ux | `engine/ui/foreman_door.gd`, `engine/ui/flags/real.json`, `engine/ui/job_model.gd`, Create's pages | Not edited here. New plain-text pause reasons start `spend:` and `foreman error:`; a stale build ends a step with the line of WP-09-06. Offers: `--house` for a "start from this game" picker; the `screen` note for the done screen. Asks: `foreman_door.gd:362-379` gets the lock identity of WP-09-09; a card for the spend pause | after day 3 |
| 08 world-sandbox | `foreman/src/world_edit*.ts`, `prompts/world_edit*.md`, `tl ledger --home`, `engine/kernel/world/site/event_schema.gd` | Not edited here; WP-09-01 keeps the Home table byte for byte; WP-09-02 keeps the `place` and `world-edit` case in `cli.ts`. The command bar goes through the same door: a stale build now refuses (WP-09-06). Asks: the site reader learns `kind` on a package and `lifts` on an alternative once the Director words them (F10) | WP-09-02 lands on day 1: 08 should not edit `cli.ts` that day |
| 06 code-quality | `devx/lib/commands/ledger.mjs`, `devx/lib/commands/doctor.mjs`, `devx/arch.baseline.json`, the gate step `devx/lib/gate/steps/foreman.mjs` | WP-09-01 edits the ledger command and its test only. `foreman.ts` and `cli.ts` shrink; the baseline needs no edit (a held file may shrink). Asks: a `tl doctor` line "foreman build fresh or stale" from `dist/BUILD.json`; a runner metric of the HUD's visible strings so WP-09-13 needs no model | any |
| 05 bot-ai | `devx/lib/cards/hands.mjs` (imported by `foreman/src/handcheck.ts:10`), pack tests | Offers: a house test that must hold for every variant of its game says so in a comment line starting `VARIANT FLOOR:`, and WP-09-12 then runs and keeps it. Asks, for the next route: every accepted house game carries `tests/bot_hand_idle.gd` and `tests/bot_hand_newcomer.gd` in its manifest at its easiest level (cards check hands through those names, `contracts/CARDS.md`); a scripted newcomer that presses only keys the screen names, and a dead-key probe, as runner-level checks the Foreman can call | after their week |
| 01 game-design | `engine/cards/*.json`, `docs/GAME-QUALITY.md`, `docs/design/METHOD.md`, `engine/packs/robot_soccer/**`, `engine/cores/rink/lab/` | 01 changes robot soccer during the week: the proof of day 6 copies it as it is on main that day. Their rule holds here too: `check_cartridge.mjs`'s arguments and its `tl.rink.check/1` line are parsed by `coreroute.ts:434-473` and stay. Section numbers of the two handbooks are pasted by number: WP-09-04 turns a renumbering into a red test. Asks: `engine/cards/team_possession.json` still shows the old hockey; cards for accepted house games (decision 6) | WP-09-04 on day 1 |
| 04 feel-audio | `foreman/prompts/juice_pass.md`, `foreman/src/juicepass.ts`, `engine/templates/rink_game/**` | 04 hands text for the juice pass and offers a `bot_feel` metrics block in place of the builder's `JUICE:` line: taken on day 7 if their API is on main (WP-09-15 step 5). This plan changes nothing in the base; the base must stay inside the growth test's cap (`foreman/src/test/e3g_growth.test.ts:75`) | day 7 |
| 03 animation-rigs | `engine/rigs/RIGS.md` (builders' reference), the duel's `moves.json` described at `foreman/src/templates.ts:204` | If their WP-03-13 lands, that sentence is stale: a one-line edit in the file WP-09-04 owns on day 1, WP-09-12 on days 4-5 | tell 09 at landing |
| 07 performance | the runner's clocks and budgets | WP-09-08 depends on the engine's own watchdog staying the first stop of a runaway script; the old hockey's `many_budget` flake reaches the Foreman only as a clock failure, which is already not judged | none |
| Director | `contracts/JOB.md`, `contracts/CARDS.md` | Section 7, decisions 2 and 6 | any |

## 7. Owner decisions needed

0. **Rebuild the Foreman in the main checkout today?** The exe's Create runs a build of 25 Nov 13:52 (F6); your picks
   of 30 Nov are not in it. Recommendation: yes, the Director runs `npm ci` and `npm run build` in `foreman/` of the
   main checkout before you next open Create. Without an answer: builders leave it alone and the exe keeps running
   the old build; WP-09-06 protects only builds made after it lands.
1. **Paid proof jobs next week?** Asked for: two builds on day 6 (a robot soccer variant from the house game, and the
   same sentence on the plain rink route as the control) and twelve critic looks, each build under a spend cap of 4 M
   weighted tokens; plus one small CLI preflight for WP-09-14. House estimate of the whole: about 7 M weighted
   tokens (two builds at the 2.6 to 3.2 M of the E5b jobs, twelve looks at about 0.1 M each); the caps bound it at
   about 9 M. Recommendation: yes.
   Without an answer: every package still lands on the fake adapter; targets T1 and T2 stay unmeasured and the plan
   says so in its handoff.
2. **The contract catches up (Director).** `contracts/JOB.md` does not describe what the code has written since 24
   Nov: a package's `kind: "base"`, the template id `rink_sport`, `ref/base/`, `foreman rebase` (F10). This plan adds
   a labelled line `HOUSE: packs/<folder>` in `brief.rules`, pause reasons starting `spend:` and `foreman error:`,
   and the file `ws/<package>.selfcheck.json`. Recommendation: one amendment naming all of them, and the village
   reader follows (area 08). Without an answer: the code works as it does today; a core-route job on a village lot
   stays a risk.
3. **The quality loop.** Your rule of 21 Nov: two revise rounds, keep the better, then hold. The record to 22 Nov: 7
   of 67 looks ok; 18 of 19 revise-round looks still NOT ok; 31 % of builder spend. Recommendation: (a) one revise
   round instead of two, and (b) `slop` and `house_game` become notes, not gate items, until the calibration of
   WP-09-11 shows they separate games you rejected from games you accept. Without an answer: nothing in the loop
   changes; WP-09-11 only makes your answer a one-line edit.
4. **Where sentences go, and with which model.** Today a soccer or basketball sentence builds from scratch beside the
   old hockey (F9). Recommendation: once you have played the six house games, a sentence that fits an accepted one
   starts from it, and a from-scratch build is offered with its measured cost on the pitch. For the proof: the
   model. Recommendation: Create's default (Sonnet), because every quoted baseline of 24 to 28 Nov ran it (F1, F18);
   the Director's jobs of 18 to 22 Nov ran Opus and are no baseline for it. Without an answer: `--house` exists on
   the command line only and the proof is not run.
5. **Spend cap defaults.** Recommendation: a fixed cap, not one tied to the Designer's estimate (F8): pause at 6 M
   weighted tokens before a first version and at 1.5 M inside one change, and set both again when the ledger holds
   five landed jobs. House estimates from the quoted jobs: every scratch game that landed spent 4.0 to 4.7 M and
   every rink game 1.07 to 3.17 M; the half-court job stood at 7.5 M with nothing to play; the hammer loop of 27 Nov
   (14 M raw tokens) is about 3.5 M weighted at the 0.25 ratio that day's jobs show. Without an answer: the cap
   exists and is off.
6. **Cards for the house games.** A card is how a job learns a kind of game and how its hands are checked; none of
   the six has one, and the card for team games shows the old hockey. Recommendation: after your play, the Director
   (with area 01's design pages) writes a card per accepted game; builders may draft. Without an answer: the house
   route uses `card.rink_core`.
7. **`foreman revert`** (your open ask 11 of 28 Nov). Recommendation: yes, to T3's write-up, after this week's
   packages. Without an answer: not built.
8. **Kept measures** (your open ask 7 of 28 Nov): may a person say "this test is wrong, change it"? Recommendation:
   not this week; a kept measure answers "Not applied" in words. Without an answer: as recommended.

## 8. Risks, unknowns, and what was not evaluated

- **No job log after 22 Nov is on disk.** The pipeline's main route changed on 24-25 Nov (cores, the data-only path),
  and the hardening of 25 Nov (25 landed rounds) and 27 Nov (about 45 items) followed. Every rate in F2 and F3 is from
  before, on Opus; the later figures are quoted from standups, on Sonnet. WP-09-01 cannot change that: only new jobs
  can.
- **Nothing was run.** No `npm test`, no Godot, no job, no model call. Test counts are quoted from shift documents.
  The seam between WP-09-02's moves and 530 tests is the week's largest technical risk; it is why that package lands
  alone and first.
- **Read in full:** `foreman.ts`, `cli.ts`, `builder/claude-cli.ts`, `builder/json.ts`, `proc.ts`, `verifier.ts`,
  `machine.ts`, `budget.ts`, `generate.ts`, `designer.ts`, `templates.ts`, `handcheck.ts`, `explain.ts`, `orphans.ts`,
  `method.ts`, `coreplan.ts`, `quality_state.ts`, `prompts/builder.md`, `engine/ui/foreman_door.gd`,
  `engine/ui/foreman_run.mjs`, `devx/lib/commands/ledger.mjs`, `contracts/JOB.md`, `CARDS.md`, `RUNNER.md`,
  `docs/shifts/STATE.md`, the verdicts of 25, 27 and 29 Nov.
  **Read in part:** `joblog.ts` (the writer), `coreroute.ts`, `quality.ts`, `reference.ts`, `house.ts`, `repair.ts`,
  `fastchange.ts`, `requests.ts`, `roomtext.ts`, `prompts/critic.md`, `foreman/JOURNAL.md` (to 10 Nov; it ends 18
  Nov), `docs/GATE-HONESTY.md`, the lane reports cited above.
  **Not read:** `contracts/PACK.md`, `world_edit*.ts`, `place.ts`, `inbox.ts`, `phases.ts`, `rounds.ts`, `tofu.ts`,
  `tofugate.ts`, `filmcheck.ts`, `shots.ts`, `landcheck.ts`, `juicepass.ts`, `botsdefault.ts`, `halfmade.ts`,
  `boundlift.ts`, `cartridge*.ts`, `rinkjudge.ts`, `grow.ts`, `room.ts`, `concepts.ts`, `designctx.ts`, `events.ts`
  beyond its enumerations, the cards in `engine/cards/`, `engine/ui/job_model.gd`, `job_v2.gd`, the bodies of
  `docs/GAME-QUALITY.md`, `docs/design/METHOD.md`, `docs/SPIKE-PLAN.md` and `docs/FEASIBILITY.md`, and the test files
  (the head of `engine.test.ts` and greps of the others only). WP-09-12 touches several of these: its builder reads
  them first.
- **The standing table of WP-09-04** is my reading of `docs/shifts/STATE.md`; the Director confirms it. If the owner
  rejects the six house games this week, WP-09-12 still serves `hokej`'s family and the table says "rejected".
- **F7's file collision, F9's stale reference, F10's village reader, F12's pid reuse and F13's Windows removes** are
  inferred from code, not seen in a run. Each has a cheap test in its package; none is the reason a package exists
  alone.
- **The CLI is newer than its capability entry** (2.1.322 observed; 2.1.330 ran the jobs of 22 Nov). The flags
  worked there. WP-09-06 prints the version; re-observing the matrix costs a few live calls (decision 1).
- **WP-09-13 reads pictures with a model.** It can be wrong in both directions, which is why it only writes a note.
- **Not planned, with the reason.** A structured final report from the builder in place of the `DEVIATIONS:` family
  of text lines (F14): right, and too wide for a week in which the same files are split and extended. An idle
  watchdog for a silent builder: no recorded builder timeout to justify it (0 of 98 runs). An estimate computed from
  the ledger's history in place of the Designer's guess: it needs WP-09-01 and a few landed jobs first. A fresh
  engine snapshot for the real-engine tests: it loads the machine and belongs to a quiet day with the Director.
