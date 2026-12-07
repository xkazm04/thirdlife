# The biplane's broadcast HUD (lane look, day of 7 Dec 2026; kernel 1.41 kit): biplane_duel/tests/bot_hud.gd plays one
# whole match at pro through a regular hand and reads the kit back every frame at 1280x720 and 1920x1080.
#   look.hud.biplane  no overlap of bar, tab, strip, status, banner; no centre banner in the fight; the strip starts
#                     with steering; the bar's scores are the match's; ENERGY and KM/H rows up; ROUND 1 seen
check look.hud.biplane 0 bot "--pack=$HERE/../packs/biplane_duel" --test=tests/bot_hud.gd -- '"id":"bot.ok","ok":true' 'HUD: [0-9]+ frames at 2 sizes, faults 0'
