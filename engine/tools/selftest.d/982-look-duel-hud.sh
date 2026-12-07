# The duel's broadcast HUD (lane look, day of 7 Dec 2026; kernel 1.41 kit): duel/tests/bot_hud.gd plays one best-of-3
# match against the Duelist through a regular hand and reads the kit back every frame at 1280x720 and 1920x1080.
#   look.hud.duel   no overlap of bar, tab, strip, status, banner; no centre banner in the fight (a K.O. ends it); the
#                   strip starts with "move"; the bar's scores are the round wins; STAMINA and POSTURE up; FIGHT! seen
check look.hud.duel 0 bot "--pack=$HERE/../packs/duel" --test=tests/bot_hud.gd -- '"id":"bot.ok","ok":true' 'HUD: [0-9]+ frames at 2 sizes, faults 0'
