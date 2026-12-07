# Lane fake (day of 7 Dec 2026): half-court's pump fake is a person's verb (the owner's yes of 7 Dec). With the ball,
# Space let go within shoot.fake_before_f (9) frames is a pump fake; held longer it is a shot.
#   half_court.fake_window   a scripted tap of 4, 6 and 9 frames fakes; 10, 12 and 20 frames shoot (tests/bot_fake_window.gd)
HC="$HERE/../packs/half_court"
check half_court.fake_window 0 bot "--pack=$HC" --test=tests/bot_fake_window.gd --seed=1 -- '"id":"bot.ok","ok":true' '4 f: fake; 6 f: fake; 9 f: fake; 10 f: shot; 12 f: shot; 20 f: shot;'
