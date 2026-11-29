# Bumper-kart football (lane G-kart, night of 29-30 Nov 2026): the house game's own law against Rocket League's numbers.
#   kart.gym       every key answers within 3 frames, 17 tempo rows within 10 % of RL, the eye clean (no corner under the
#                  deck, no part moved in the kart, no pose popped, no kart through a kart)
#   kart.contact   bump, bumped, demolition, soft push, a mate: the frame timelines held
check kart.gym 0 bot "--pack=$HERE/../packs/bumper_kart_football" --test=tests/bot_gym.gd -- '"id":"bot.ok","ok":true' 'keys 8 \(late: \), rows 17 \(off: \), eye ok'
check kart.contact 0 bot "--pack=$HERE/../packs/bumper_kart_football" --test=tests/bot_contact.gd -- '"id":"bot.ok","ok":true' 'rows 15 \(off: \), eye ok'
