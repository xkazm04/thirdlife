# House games: the design debt register (WP-01-12, night of 2 Dec 2026)

What each house game owes its design: named, with its anchor, the first experiment that would answer it and whose
area it is. It is a list of open questions, not of faults found by a person. Every figure names its hand and seeds.
Tonight only robot soccer's rows are written. The other games' rows are in the week plan's findings
(`docs/plans/week-2026-12-01/01-game-design.md` F10 to F12) until someone moves them here.

## Robot soccer (`engine/packs/robot_soccer`, 0.2.0 at main `055d1fd1`)

| Debt | Anchor | First experiment | Whose |
|---|---|---|---|
| The feint (wheel, the core's deke) is dead: taking it away costs nothing (planning hand at pro: +0.0 ±1.4 points of wins, -0.01 goals; 100 seeds). Cut candidate, as the deke is in hockey | `docs/design/ROBOT-SOCCER.md` sections 4-5; `docs/design/HOCKEY-BALANCE.md` section 5 | The owner's hand first: does a person ever feint? If not, cut the key. "Only the feint" cannot be read in the lab (the planning hand's feint needs its shot verbs) | 01 game design; the owner |
| Spin (E) is within noise: -2.0 ±2.0 points, -0.84 goals (planning hand, pro, 100 seeds). Cut candidate | `ROBOT-SOCCER.md` sections 4-5 | Read it again after the next rule that changes the carry; else offer it to the owner as a cut | 01 game design; the owner |
| The tackle (Space) costs neither scripted hand alone (R1 pack: planning -1.0, thirdjam +1.0 points; 100 seeds). R2 (`carry_holds_body`) did not change that and was rejected | `ROBOT-SOCCER.md` section 7, R2 | Written down as a cut for the owner (the playtest card asks); no new rule this week | the owner |
| T4's knockdown bar is missed on main: the human is knocked down 4.36 times a match at pro through thirdjam's regular hand and 3.08 through the planning regular (bar: at most 3; R1 pack, 100 seeds) | `ROBOT-SOCCER.md` section 6; `docs/plans/week-2026-12-01/01-game-design.md` T4 | First decide whether the bar of 3 (K8's hockey figure) is the right one for robots; then one bot or cartridge number at a time (`skater.knockdown_frames`, the bots' check rate per level) | 05 bot AI (level rows); 01 for the bar |
| The hammer (the owner's ask of 27 Nov) does not exist: R3 measured it on every robot with the bots swinging (share 0.3) and rejected it. Knockdowns of the human at pro went 4.36 to 9.70; its holder gained +3 points, not clear at 80 seeds | `ROBOT-SOCCER.md` section 7, R3 | A different shape, one change: the bots swing rarely (`bot_ability_share` about 0.1) or only the rivals' strikers. Settle the knockdown bar first | 01 game design; 05 for the bots' share |
| The bump has opposite signs in the two hands: without it the planning hand loses 2.07* goals and thirdjam's wins 5.0* more (R1 pack, pro, 100 seeds) | `ROBOT-SOCCER.md` section 7, R2 (the before column) | Read the bump with the owner's hand; a lab cell at all-star where neither hand is saturated | 01 game design |
| The lab's hands win far more than the kernel's TLHand through Godot (planning hand 96-99 % at pro; TLHand regular 3 of 8 on 29 Nov), so wins saturate at pro | `ROBOT-SOCCER.md` section 5 | Read the matrix at all-star (`pack_cells.mjs --set matrix@all_star`), where the planning hand wins 75 % | 01 game design; 05 for the hands |
| A newcomer's first 30 s has no kick on two seeds of four: the newcomer hand kicks within 1,800 frames on seeds 1 and 3 only, on main and with R1 alike (`tests/bot_first30.gd`, Godot) | `engine/packs/robot_soccer/tests/bot_first30.gd` | The owner's first 30 seconds: does he kick? The test then holds what a person reaches | 01 game design; 10 for the first-minute screen |
