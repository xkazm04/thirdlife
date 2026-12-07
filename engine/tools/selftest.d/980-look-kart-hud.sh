# The kart's broadcast HUD (lane look, day of 7 Dec 2026; kernel 1.41 kit): bumper_kart_football/tests/bot_hud.gd plays a
# one-minute round through a regular hand and reads the kit back every frame at 1280x720 and 1920x1080.
#   look.hud.kart   no overlap of bar, tab, strip, status, banner; no centre banner while the ball is live; the strip
#                   starts with "drive"; the bar has both sides; GO seen
check look.hud.kart 0 bot "--pack=$HERE/../packs/bumper_kart_football" --test=tests/bot_hud.gd -- '"id":"bot.ok","ok":true' 'HUD: [0-9]+ frames at 2 sizes, faults 0'
