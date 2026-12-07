extends RefCounted
## The kart's broadcast HUD (day of 7 Dec 2026, on the kit of kernel API 1.41; the owner: "one compact score bar at the
## top centre, a small key strip at the bottom, everything else hidden until it matters"):
##   score bar   RED | score | clock | score | MINT, the level chip under the clock (overtime: "OT 0:12")
##   status      BOOST, value and bar, bottom right
##   key strip   bottom left from the live bindings: drive, boost, jump, (1 2 3 level while levels are open), ball cam
##   banners     the countdown digit (centre), GO (top: the ball is live), a goal and the final card (centre, held),
##               a demolition and an empty tank (lower)
## Drawing only: nothing here is read by the simulation (the state hash is the same with it skipped).

const LEVEL_WORD := {"rookie": "ROOKIE", "pro": "PRO", "allstar": "ALL-STAR"}

var hud: TLHud
var _strip_key: String = ""          # what the strip shows now (levels open, ball cam on), so it is set only on a change
var _shown: String = ""              # the banner pushed now ("" = none)


func setup(ctx, g, look: Dictionary) -> TLHud:
	hud = TLHud.create()
	ctx.root.add_child(hud)
	hud.score_bar([{"id": "red", "name": "RED", "color": Color(str(look["red"]))},
		{"id": "mint", "name": "MINT", "color": Color(str(look["mint"]))}], {"rules": g.rules})
	controls(false, true)
	return hud


## Every row for the exe's pause card; the strip shows the rows of play (drive, boost, jump, level while open, ball cam).
func controls(levels_open: bool, ball_cam: bool) -> void:
	var key: String = "%s|%s" % [levels_open, ball_cam]
	if key == _strip_key:
		return
	_strip_key = key
	var rows: Array = [[[&"forward", &"left", &"back", &"right"], "drive"], [&"boost", "boost"], [&"jump", "jump, again: flip"]]
	var now: Array = rows.duplicate()     # the strip: what matters in play (1.42); the pause card keeps every row
	if levels_open:
		rows.append([[&"level_1", &"level_2", &"level_3"], "level"])
		now.append([[&"level_1", &"level_2", &"level_3"], "level"])
	rows.append([&"ball_cam", "ball cam %s" % ("on" if ball_cam else "off")])
	now.append([&"ball_cam", "ball cam %s" % ("on" if ball_cam else "off")])
	rows.append([&"restart", "new match after the whistle; hold in play: start again"])
	rows.append([&"next", "next level, after a win"])
	hud.set_controls(rows, {"strip": true, "strip_rows": now})


## Once a frame, after the match moved (main.gd `_screen`).
func frame(g) -> void:
	controls(g.levels_open(), g.ball_cam)
	hud.set_score(&"red", g.rules.score("red"))      # pushed: a new match makes a new TLRules (restart_match), the bar keeps up
	hud.set_score(&"mint", g.rules.score("mint"))
	var left: int = int(ceilf(g.rules.seconds_left()))
	var over_s: int = maxi(int(g.rules.seconds_played()) - int(g.cfg["rules"]["period_seconds"]), 0)
	if left <= 0 and g.phase != &"over":
		hud.set_clock_text("OT %d:%02d" % [over_s / 60, over_s % 60])
	else:
		hud.set_clock_text("%d:%02d" % [left / 60, left % 60])
	hud.set_level(LEVEL_WORD.get(g.level, str(g.level).to_upper()))
	var b: float = g.player.boost
	hud.set_status(&"boost", {"label": "BOOST", "value": str(int(b)), "frac": b / 100.0, "warn": true})   # 1.42: green, yellow under 30 %, red under 10 %
	_banners(g)


func _banners(g) -> void:
	var red: int = g.rules.score("red")
	var mint: int = g.rules.score("mint")
	if g.phase == &"countdown":
		var n: int = ceili((int(g.cfg["match"]["countdown_f"]) - g.phase_f) / 60.0)
		_want("count%d" % n, str(n), {"place": &"centre", "priority": 2, "frames": 0})
	elif g.phase == &"live" and g.phase_f < 40 and g.live_f < 40:
		_want("go", "GO!", {"place": &"top", "priority": 2, "frames": 40})   # play runs: not centre
	elif g.phase == &"goal":
		var team: String = str(g.view.last_goal.get("team", ""))
		_want("goal", "GOAL", {"sub": "%s SCORES   %d : %d" % [team.to_upper(), red, mint], "place": &"centre", "priority": 3,
			"frames": 0, "side": StringName(team)} if team != "" else {"place": &"centre", "priority": 3, "frames": 0})
	elif g.phase == &"over":
		var w: String = g.rules.winner
		var sub: String = "%d : %d    R  play again" % [red, mint]
		if w == g.player_team() and LEVEL_WORD.keys().find(g.level) < 2:
			sub += "    ENTER  next level"
		sub += "    1 2 3  level"
		_want("over", "%s WINS" % w.to_upper() if w != "" else "DRAW", {"sub": sub, "place": &"centre", "priority": 4, "frames": 0})
	elif not g.player.alive():
		_want("demo", "DEMOLISHED", {"place": &"lower", "priority": 2, "frames": 0})
	elif g.empty_f > 0:
		_want("noboost", "NO BOOST", {"sub": "drive over the glowing pads", "place": &"lower", "frames": 0})
	else:
		_want("", "", {})


## One banner for one moment: a new moment clears what is shown at once (no queue behind an old one).
func _want(key: String, text: String, opts: Dictionary) -> void:
	if key == _shown:
		return
	_shown = key
	hud.clear_banners()
	if text != "":
		hud.banner(text, opts)
