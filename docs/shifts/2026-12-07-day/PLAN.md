# Day of 7 Dec 2026: your two answers, and a professional HUD

Owner, 7 Dec ~08:55, on the asks of 6 Dec: "1. Yes to both 2. Remove overlay next...process both now during the day. Focus
also this day on professional HUD as now visual style and polish is non-existing often, items not ordered and space
efficient". Handshake 09:00: HUD style **broadcast sports** (one compact score bar top centre: teams, score, clock,
level; a small key strip at the bottom; everything else hidden until it matters); **4 Opus lanes, land and push by
18:00**; HUD first on **the six sports games** (robot soccer, half-court, bumper-kart football, shield wall, Arsenal
hockey, biplane duel).

## Lanes

| Lane | Agent | Tree / branch | Scope | Packages |
|---|---|---|---|---|
| fake | rivals agent of 5-6 Dec (resumed) | `d1207-fake` | `engine/packs/half_court/**` | ask 1: pump fake window 3 -> 9 frames (a person's tap fakes, a hold shoots); ALL-STAR shooting 1.05 -> 1.0; ladder band cells against the baseline |
| look | look agent of 5-6 Dec (resumed) | `d1207-look` | `engine/packs/bumper_kart_football/**`, then `biplane_duel/**`, `half_court/**` (after fake lands) | ask 2: remove the kart's plank overlay; then the broadcast HUD on kart, biplane, half-court once the kit lands |
| hudkit | new Opus | `d1207-hudkit` | `engine/kernel/api/tl_hud*.gd`, new HUD files, `engine/style/hud/**`, `engine/kernel/API.md`, version (API 1.41) | the house broadcast HUD kit: score bar, key strip (rest of WP-10-11), event banner, type scale, safe area, ordering rules; proven on one game |
| huda | new Opus | `d1207-huda` | `engine/packs/robot_soccer/**`, `shield_wall/**`, `arsenal_hockey/**` | inventory + before stills + a HUD spec per game now; restyle each on the kit once it lands |

Selftest blocks: hudkit 970-974, huda 975-979, look 980-984, fake 985-989. Kernel API: hudkit 1.41; any other asks first.
Order: hudkit sends an API sketch for the Director's review in its first hour; huda and look build on it only after
the kit lands (or against the reviewed sketch, merging main before LANDABLE). Half-court's HUD waits for fake to land.

## Times
Start 09:15. Standups hourly at :37. Last landing 16:15; the verdict list (full tier ~90 min alone, export, push)
from 16:30; land and push by 18:00. Governor `docs/shifts/2026-12-07-day/tools/slot.sh` (4 slots, CPU gate 62 %);
the owner is at the machine. Director re-runs in `.claude/worktrees/n1205-verify` (fast-forwarded to main).

## Launched (08:59)

| Lane | Tree | Agent | Started |
|---|---|---|---|
| fake | `.claude/worktrees/d1207-fake` | a89754b9e0aaf5090 (rivals agent, resumed) | 08:59 |
| look | `.claude/worktrees/d1207-look` | afb05b20907f3e9e6 (look agent, resumed) | 08:59 |
| hudkit | `.claude/worktrees/d1207-hudkit` | a8b4f3cfb3e6ea169 (new) | 08:59 |
| huda | `.claude/worktrees/d1207-huda` | a9f4fa0cc60f62315 (new) | 08:59 |

Timers: standups 10:37-15:37 hourly (job 24786840), verdict list 16:27 (job d54cb692).
