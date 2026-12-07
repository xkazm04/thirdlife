extends Node
## Bumper-kart football: Rocket League's Soccar (3 v 3, five minutes, overtime by golden goal) on the pier,
## in bumper karts. The game owns its simulation (scripts/sim/law.gd); this script runs the match, the keys,
## the bots, the HUD and the drawing. Keys: README.md.

const Car := preload("sim/car.gd")
const Law := preload("sim/law.gd")
const Brain := preload("bot/brain.gd")
const View := preload("view/view.gd")
const Cam := preload("view/cam.gd")
const DT := 1.0 / 60.0

var ctx
var cfg: Dictionary
var law
var view
var cam
var rules: TLRules
var hud: TLHud
var cars: Array = []
var player
var ball: Dictionary = {}
var pads: Array = []                 # {pos, big, timer}
var phase: StringName = &"countdown"
var phase_f: int = 0
var live_f: int = 0
var kick_f: int = 0                  # live frames since this kickoff's GO (every kickoff, not only the match's first)
var match_index: int = 0
var kick: int = 0                    # which kickoff layout this one is
var conceded: String = ""
var last_touch: Dictionary = {}      # {id, team, f}
var events: Array = []
var level: String = "pro"
var levels: Dictionary = {}
var ball_cam: bool = true
var traj: Array = []                 # the ball's predicted path, one point every 2 frames (shared by the bots)
var history: Array = []              # the last 40 frames of what a bot can see (positions), newest last
var goals: Dictionary = {"red": 0, "mint": 0}
var stats: Dictionary = {}
var hint_f: int = 0
var empty_f: int = 0                 # frames left of the empty-tank hint
var session_live_f: int = 0          # live frames since the game was opened (restarts too): the keys line's time
var gym: bool = false
var scenes: Dictionary = {}
var scene: String = ""


func _pack_setup(c) -> void:
	ctx = c
	cfg = ctx.read_json("tuning.json")
	var mode: Variant = ctx.read_json("match.json")
	if mode is Dictionary:
		_apply_mode(mode)
	levels = ctx.read_json("bots.json")
	_check_bot_keys()
	law = Law.new()
	law.setup(cfg)
	ball_cam = bool(cfg["camera"]["ball_cam"])
	for a: Array in [["forward", [KEY_W, KEY_UP], []], ["back", [KEY_S, KEY_DOWN], []], ["left", [KEY_A, KEY_LEFT], []], ["right", [KEY_D, KEY_RIGHT], []],
			["boost", [KEY_SHIFT], [MOUSE_BUTTON_LEFT]], ["jump", [KEY_SPACE], [MOUSE_BUTTON_RIGHT]], ["ball_cam", [KEY_C], []], ["restart", [KEY_R], []],
			["keys", [KEY_H], []], ["next", [KEY_ENTER], []], ["level_1", [KEY_1], []], ["level_2", [KEY_2], []], ["level_3", [KEY_3], []]]:
		ctx.input.declare(StringName(a[0]), a[1], a[2])
	# test hooks (no key): the gym, the team size, the bots' level, an ability off, a staged scene
	scenes = ctx.read_json("scenes.json")
	for h: String in hooks():
		ctx.input.declare(StringName(h), [])
	var built: Dictionary = TLKit.build_layout(ctx.read_json("venue.json"), ctx.root)
	if not built["ok"]:
		push_error("venue.json does not build: %s" % "; ".join(built["errors"]))
	view = View.new()
	view.setup(ctx, self)
	for t: String in ["red", "mint"]:
		for s: int in 3:
			var k = Car.new()
			k.id = ("p1" if t == "red" and s == 0 else "%s_%d" % [t, s + 1])
			k.team = t
			k.slot = s
			if k.id != "p1":
				k.brain = Brain.new()
				k.brain.setup(self, k, _level_of(k))
			cars.append(k)
			view.add_car(k)
	player = cars[0]
	var pc: Dictionary = cfg["pads"]
	for big: bool in [true, false]:
		for p: Array in pc["big" if big else "small"]:
			pads.append({"pos": Vector3(float(p[0]), 0, float(p[1])) * law.M, "big": big, "timer": 0})
	view.add_pads(pads)
	ball = {"pos": Vector3(0, law.ball_c["r"], 0), "vel": Vector3.ZERO, "wall_hit": 0.0, "out": false}
	view.add_ball()
	rules = TLRules.create(cfg["rules"])
	ctx.root.add_child(rules)
	hud = TLHud.create()
	ctx.root.add_child(hud)
	for l: Array in [[&"score_red", &"top_left"], [&"clock", &"top"], [&"score_mint", &"top_right"], [&"banner", &"center"],
			[&"level", &"top"], [&"keys", &"bottom_left"], [&"boost", &"bottom_right"], [&"hint", &"bottom"]]:
		hud.add_label(l[0], "", l[1])
	hud.set_color(&"score_red", Color(str(cfg["look"]["red"])))
	hud.set_color(&"score_mint", Color(str(cfg["look"]["mint"])))
	hud.set_controls([[[&"forward", &"back"], "drive"], [[&"left", &"right"], "steer"], [&"boost", "boost"], [&"jump", "jump; again with a direction: flip"],
		[&"ball_cam", "ball camera"], [&"restart", "new match after the whistle; hold in play: start again"], [&"next", "next level, after a win"],
		[[&"level_1", &"level_2", &"level_3"], "level"], [&"keys", "key lines on and off"]])   # WP-10-05, WP-01-11: the exe's pause card
	ctx.offer_levels(LEVEL_ROWS, maxi(0, LEVEL_IDS.find(level)))
	cam = Cam.new()
	cam.setup(ctx, self)
	view.dress()


## data/match.json: the team size, the bots' level and the abilities switched on or off (ablation runs, modes).
func _apply_mode(m: Dictionary) -> void:
	for k: String in m.keys():
		match k:
			"team_size":
				cfg["match"]["team_size"] = int(m[k])
			"level":
				level = str(m[k])
			"period_seconds":
				cfg["rules"]["period_seconds"] = float(m[k])
			"abilities":
				for a: String in (m[k] as Dictionary).keys():
					if not cfg["abilities"].has(a):
						push_error("match.json: unknown ability '%s'" % a)
					else:
						cfg["abilities"][a] = bool(m[k][a])
			"ball_cam":
				cfg["camera"]["ball_cam"] = bool(m[k])
			_:
				push_error("match.json: unknown key '%s'" % k)


func hooks() -> Array:
	var out: Array = ["t_gym", "t_size_1", "t_size_2", "t_size_3", "t_level_rookie", "t_level_pro", "t_level_allstar", "t_minute"]
	for a: String in cfg["abilities"].keys():
		out.append("t_no_" + a)
	for n: String in scenes.keys():
		out.append("t_scene_" + n)
	return out


func _hooks() -> void:
	var i = ctx.input
	var again: bool = false
	for n: int in [1, 2, 3]:
		if i.just_pressed(StringName("t_size_%d" % n)):
			cfg["match"]["team_size"] = n
			gym = false
			again = true
	for l: String in ["rookie", "pro", "allstar"]:
		if i.just_pressed(StringName("t_level_" + l)):
			set_level(l)
	for a: String in cfg["abilities"].keys():
		if i.just_pressed(StringName("t_no_" + a)):
			cfg["abilities"][a] = false
			law.abil = cfg["abilities"]
	if i.just_pressed(&"t_minute"):
		cfg["rules"]["period_seconds"] = 60.0          # a one-minute match: the film of a whole round
		again = true
	if i.just_pressed(&"t_gym"):
		gym = true
		again = true
	for n: String in scenes.keys():
		if i.just_pressed(StringName("t_scene_" + n)):
			gym = true
			scene = n
			again = true
	if again:
		restart_match()


func _pack_start() -> void:
	rules.start()
	rules.pause()
	_kickoff()


const LEVEL_ROWS: Array = [["ROOKIE", &"t_level_rookie"], ["PRO", &"t_level_pro"], ["ALL-STAR", &"t_level_allstar"]]
const LEVEL_IDS: Array = ["rookie", "pro", "allstar"]
var hold_r: int = 0                   # WP-01-11: frames R has been held during play (45: a new match)


func set_level(l: String) -> void:
	level = l
	ctx.offer_levels(LEVEL_ROWS, maxi(0, LEVEL_IDS.find(level)))
	for k in cars:
		if k.brain != null:
			k.brain.setup(self, k, _level_of(k))


## WP-01-11, the first match: 1 2 3 before a match's first GO (no restart) and on the final card (a new match); Enter after
## a win below ALL-STAR plays the next level; R held 45 frames during play starts again (a tap does nothing).
func _first_match_keys() -> void:
	for n: int in 3:
		if ctx.input.just_pressed(StringName("level_%d" % (n + 1))) and levels_open():
			set_level(LEVEL_IDS[n])
			if phase == &"over": restart_match()
	if ctx.input.just_pressed(&"next") and phase == &"over" and rules.winner == player_team() and LEVEL_IDS.find(level) < 2:
		set_level(LEVEL_IDS[LEVEL_IDS.find(level) + 1])
		restart_match()
	hold_r = hold_r + 1 if ctx.input.pressed(&"restart") and phase in [&"live", &"goal"] else 0
	if hold_r == 45: restart_match()


func levels_open() -> bool: return phase == &"over" or (phase == &"countdown" and live_f == 0)


## The keys a level of data/bots.json may carry: the ones scripts/bot/brain.gd reads (WP-05-06). A key nothing reads is a
## number somebody tunes for nothing, so it is an error.
const BOT_KEYS: Array = ["aim_error", "away_f", "away_per_min", "boost_angle", "boost_min_dist", "boost_top", "demo_chance",
	"dodge_chance", "jump_chance", "kick_boost", "kick_dodge", "kick_late_f", "offset", "pad_low", "press_m", "reaction_f", "rotate",
	"save", "steer_gain", "throttle", "wobble"]


func _check_bot_keys() -> void:
	for l: String in levels.keys():
		if l == "mates":
			continue
		for k: String in (levels[l] as Dictionary).keys():
			if not BOT_KEYS.has(k):
				push_error("data/bots.json: level '%s' has the key '%s', which the bot brain does not read (known: %s)" % [l, k, ", ".join(BOT_KEYS)])


## The rivals play at the chosen level; the player's mates at data/bots.json "mates": "level" fills both sides at the
## chosen level (Rocket League's offline rule; an idle player then leaves two against three of the same level), a level
## name fixes them there (the Create pack's mate_tier rule: two pro mates beat three rookies with p1 idle, 2 of 8).
func _level_of(k) -> Dictionary:
	if k.team == player_team() and str(levels["mates"]) != "level":
		return levels[str(levels["mates"])]
	return levels[level]


func player_team() -> String:
	return "red"


func restart_match() -> void:
	match_index += 1
	rules.queue_free()
	rules = TLRules.create(cfg["rules"])
	ctx.root.add_child(rules)
	rules.start()
	rules.pause()
	conceded = ""
	live_f = 0
	_kickoff()


func _kickoff() -> void:
	var kc: Dictionary = cfg["kickoff"]
	var n: int = int(cfg["match"]["team_size"])
	var layouts: Array = kc["by_size"][str(n)]
	var pick: Array = layouts[ctx.rng.randi_range(0, layouts.size() - 1)]
	kick += 1
	kick_f = 0
	for k in cars:
		k.out = gym and k != player or k.slot >= n
		if k.out:
			k.pos = Vector3(0, 0, 0)
			k.vel = Vector3.ZERO
			continue
		var s: Array = kc["spots"][int(pick[k.slot])]
		var m: float = 1.0 if k.team == "red" else -1.0
		_place(k, Vector3(float(s[0]) * m, 0, float(s[1]) * m) * law.M)
		k.boost = float(cfg["car"]["kickoff_boost"])
		if k.brain != null:
			k.brain.kickoff()
	ball["pos"] = Vector3(0, law.ball_c["r"], 0)
	ball["vel"] = Vector3.ZERO
	ball["out"] = gym and scene == ""
	if gym:
		_stage()
		phase = &"countdown"
	last_touch = {}
	traj.clear()
	phase = &"countdown"
	phase_f = 0
	events.append({"type": "countdown"})
	view.kickoff()
	if cam != null:
		cam.snap()


func _place(k, at: Vector3) -> void:
	k.pos = at
	k.vel = Vector3.ZERO
	k.yaw = atan2(-at.x, at.z) if at.length() > 0.1 else 0.0       # facing the centre spot
	k.pitch = 0.0
	k.pitch_rate = 0.0
	k.yaw_rate = 0.0
	k.on_ground = true
	k.air_f = -1
	k.flip_f = -1
	k.stun_f = 0
	k.demo_f = 0
	k.land_f = 0
	k.jump_was = false


func _pack_tick(frame: int) -> void:
	events.clear()
	law.events.clear()
	phase_f += 1
	_hooks()
	_first_match_keys()
	if ctx.input.just_pressed(&"ball_cam"):
		ball_cam = not ball_cam
	if ctx.input.just_pressed(&"keys"):
		var shown: bool = (session_live_f < 1200 and hint_f == 0) or hint_f == 2
		hint_f = 1 if shown else 2
	match phase:
		&"countdown":
			if not gym:
				_frozen()
			if phase_f >= int(cfg["match"]["countdown_f"]) or gym:
				phase = &"live"
				phase_f = 0
				if not gym:
					rules.resume()
				events.append({"type": "kickoff"})
				TLAudio.play("horn")
		&"live":
			_live(frame)
		&"goal":
			_live(frame, true)
			if phase_f >= int(cfg["match"]["goal_hold_f"]):
				if rules.is_over():
					_over()
				else:
					_kickoff()
		&"over":
			_frozen()
			if ctx.input.just_pressed(&"restart"):
				restart_match()
	for e: Dictionary in law.events:
		events.append(e)
	view.tick(frame)
	cam.tick(frame)
	_screen()


func _frozen() -> void:
	for k in cars:
		k.did = {}
		k.vel = Vector3.ZERO
		k.boosting = false
	_record()


## One live frame: the inputs, the cars, the contacts, the ball, the pads, the goal. A goal's replay hold keeps the
## bodies moving with nobody driving (after_goal), as the match's ball rolls on into the net.
func _live(frame: int, after_goal: bool = false) -> void:
	live_f += 1
	kick_f += 1
	session_live_f += 1
	_predict()
	for k in cars:
		if k.out:
			continue
		if k.demo_f > 0:
			k.demo_f -= 1
			if k.demo_f == 0:
				_respawn(k)
			continue
		var i: Dictionary = {} if after_goal else _intent(k)
		k.intent = i
		law.step_car(k, i)
	for a: int in cars.size():
		for b: int in range(a + 1, cars.size()):
			var e: Dictionary = law.car_car(cars[a], cars[b])
			if not e.is_empty():
				events.append(e)
				_count(e["type"], e["attacker"])
				view.contact(e)
	if not ball["out"]:
		law.step_ball(ball)
	for k in cars:
		if ball["out"]:
			break
		var t: Dictionary = law.car_ball(k, ball, frame)
		if not t.is_empty():
			t["type"] = "touch"
			events.append(t)
			if not after_goal:
				last_touch = {"id": k.id, "team": k.team, "f": frame}
				_count("touch", k.id)
			view.touch(t)
	if not after_goal:
		_pads()
		var hz: float = law.arena["hz"]
		var r: float = law.ball_c["r"]
		if absf((ball["pos"] as Vector3).z) > hz + r and not ball["out"]:
			_goal("red" if (ball["pos"] as Vector3).z < 0.0 else "mint")
		elif rules.is_over():
			_over()
	_record()


## The gym and the staged scenes (data/scenes.json): the player's kart alone, the ball where the scene puts it.
func _stage() -> void:
	player.boost = float(cfg["car"]["boost_tank"])      # the gym's tank is full, as RL's free play
	if scene == "":
		_place(player, Vector3(0, 0, 40))
		return
	var sc: Dictionary = scenes[scene]
	var c: Array = sc["car"]
	_place(player, Vector3(float(c[0]), 0, float(c[1])))
	player.yaw = deg_to_rad(float(c[2]))
	player.vel = player.fwd() * float(c[3])
	if sc.has("ball"):
		var b: Array = sc["ball"]
		ball["pos"] = Vector3(float(b[0]), float(b[1]), float(b[2]))
		ball["vel"] = Vector3(float(b[3]), float(b[4]), float(b[5]))
	else:
		ball["out"] = true
	# a second kart, driverless: [x, z, yaw degrees, speed, id]
	if sc.has("rival"):
		var r: Array = sc["rival"]
		var k = car_by_id(str(r[4]))
		k.out = false
		_place(k, Vector3(float(r[0]), 0, float(r[1])))
		k.yaw = deg_to_rad(float(r[2]))
		k.vel = k.fwd() * float(r[3])
		k.boost = 100.0


func _respawn(k) -> void:
	var sp: Array = cfg["kickoff"]["respawn"][k.slot % 4]
	var m: float = 1.0 if k.team == "red" else -1.0
	_place(k, Vector3(float(sp[0]) * m, 0, float(sp[1]) * m) * law.M)
	k.yaw = 0.0 if k.team == "red" else PI
	k.boost = float(cfg["car"]["kickoff_boost"])
	events.append({"type": "respawn", "car": k.id})


func _pads() -> void:
	if not bool(cfg["abilities"]["pads"]):
		return
	var pc: Dictionary = cfg["pads"]
	for p: Dictionary in pads:
		if p["timer"] > 0:
			p["timer"] -= 1
			continue
		var reach: float = float(pc["big_r" if p["big"] else "small_r"]) * law.M
		for k in cars:
			if not k.alive() or k.pos.y > 1.6 or k.boost >= float(cfg["car"]["boost_tank"]):
				continue
			var d := Vector2(k.pos.x - p["pos"].x, k.pos.z - p["pos"].z)
			if d.length() < reach:
				k.boost = minf(k.boost + float(pc["big_give" if p["big"] else "small_give"]), float(cfg["car"]["boost_tank"]))
				p["timer"] = int(pc["big_f" if p["big"] else "small_f"])
				events.append({"type": "pad", "car": k.id, "big": p["big"]})
				break


func _goal(side: String) -> void:
	var by: String = str(last_touch.get("id", ""))
	var own: bool = last_touch.get("team", side) != side
	events.append({"type": "goal", "team": side, "scorer": by, "own": own, "speed": (ball["vel"] as Vector3).length()})
	goals[side] = int(goals[side]) + 1
	conceded = "mint" if side == "red" else "red"
	rules.add_score(side)
	rules.pause()
	phase = &"goal"
	phase_f = 0
	TLAudio.play("horn")
	TLAudio.play("cheer")
	view.goal(side)


func _over() -> void:
	phase = &"over"
	phase_f = 0
	events.append({"type": "match_over", "winner": rules.winner, "red": rules.score("red"), "mint": rules.score("mint")})


func _count(kind: String, id: String) -> void:
	if not stats.has(id):
		stats[id] = {}
	stats[id][kind] = int(stats[id].get(kind, 0)) + 1


## What each car's driver presses: the player's keys, or a bot's wishes.
func _intent(k) -> Dictionary:
	if k == player:
		var i = ctx.input
		return {"throttle": i.strength(&"forward") - i.strength(&"back"), "steer": i.axis(&"left", &"right"),
			"boost": i.pressed(&"boost"), "jump": i.pressed(&"jump")}
	if k.brain != null and not gym:
		return k.brain.think(ctx.frame)
	if gym and scene != "" and scenes[scene].has("rival_keys"):
		var rk: Dictionary = scenes[scene]["rival_keys"]
		return {"throttle": float(rk.get("throttle", 0.0)), "steer": 0.0, "boost": bool(rk.get("boost", false)), "jump": false}
	return {}


## The ball's path for the next 2 s, one point every 2 frames, by the game's own law (shared by every bot).
func _predict() -> void:
	if live_f % 4 != 1 and not traj.is_empty():
		return
	traj.clear()
	var b: Dictionary = {"pos": ball["pos"], "vel": ball["vel"], "wall_hit": 0.0, "out": false}
	for f: int in 120:
		law.step_ball(b)
		if f % 2 == 1:
			traj.append(b["pos"])


## What a bot can see, kept for its reaction time: the ball and every car, by frame.
func _record() -> void:
	var cs: Array = []
	for k in cars:
		cs.append([k.pos, k.vel, k.alive()])
	history.append({"f": ctx.frame, "ball": ball["pos"], "bvel": ball["vel"], "cars": cs})
	if history.size() > 40:
		history.pop_front()


func seen(delay: int) -> Dictionary:
	if history.is_empty():
		return {}
	return history[maxi(history.size() - 1 - delay, 0)]


func car_by_id(id: String):
	for k in cars:
		if k.id == id:
			return k
	return null


func _screen() -> void:
	hud.set_text(&"score_red", "RED %d" % rules.score("red"))
	hud.set_text(&"score_mint", "MINT %d" % rules.score("mint"))
	var left: int = int(ceilf(rules.seconds_left()))
	var over_s: int = maxi(int(rules.seconds_played()) - int(cfg["rules"]["period_seconds"]), 0)
	hud.set_text(&"clock", ("OVERTIME +%d:%02d" % [over_s / 60, over_s % 60]) if left <= 0 and phase != &"over" else "%d:%02d" % [left / 60, left % 60])
	hud.set_text(&"boost", "BOOST %d" % int(player.boost))
	# SHIFT on an empty tank answers: a click and where the boost is
	if phase == &"live" and ctx.input.just_pressed(&"boost") and player.boost <= 0.0 and player.alive():
		empty_f = 120
		TLAudio.play("beep", player.pos, -10.0)
	empty_f = maxi(empty_f - 1, 0)
	hud.set_text(&"hint", "NO BOOST: drive over the glowing pads" if empty_f > 0 else "")
	hud.set_text(&"level", "BOTS %s%s" % [level.to_upper(), "   1 2 3: LEVEL" if levels_open() else ""])
	var banner: String = ""
	if phase == &"countdown":
		banner = str(ceili((int(cfg["match"]["countdown_f"]) - phase_f) / 60.0))
	elif phase == &"live" and phase_f < 40 and live_f < 40:
		banner = "GO!"
	elif phase == &"goal":
		var e: Dictionary = view.last_goal
		banner = "%s SCORES!" % str(e.get("team", "")).to_upper()
	elif phase == &"over":
		var w: String = rules.winner
		banner = ("%s WINS %d - %d" % [w.to_upper(), rules.score("red"), rules.score("mint")] if w != "" else "DRAW") + "\nR  play again" \
			+ ("\nENTER  next level" if w == player_team() and LEVEL_IDS.find(level) < 2 else "") + "\n1 2 3  level"
	elif not player.alive():
		banner = "DEMOLISHED"
	hud.set_text(&"banner", banner)
	var show_keys: bool = (session_live_f < 1200 and hint_f == 0) or hint_f == 2
	hud.set_text(&"keys", "W/S drive   A/D steer
SHIFT boost
SPACE jump, twice + W/A/S/D: flip
C ball cam %s   H keys" % ("on" if ball_cam else "off") if show_keys else "")


func _pack_state() -> Dictionary:
	var s: Dictionary = rules.snapshot()
	s["phase"] = str(phase)
	s["phase_f"] = phase_f
	s["live_f"] = live_f
	s["time_left_s"] = rules.seconds_left()
	s["level"] = level
	s["gym"] = gym
	s["scene"] = scene
	s["abilities"] = cfg["abilities"].duplicate()
	s["match_index"] = match_index
	s["ball_cam"] = ball_cam
	var list: Array = []
	for k in cars:
		var row: Dictionary = {"id": k.id, "team": k.team, "x": k.pos.x, "y": k.pos.y, "z": k.pos.z, "vx": k.vel.x, "vy": k.vel.y, "vz": k.vel.z,
			"yaw": k.yaw, "pitch": k.pitch, "ground": k.on_ground, "boost": k.boost, "boosting": k.boosting, "supersonic": k.supersonic,
			"stun_f": k.stun_f, "demo_f": k.demo_f, "flip_f": k.flip_f, "air_f": k.air_f, "did": k.did.keys(), "touches": k.touches}
		if k.brain:
			row["role"] = k.brain.role             # a bot's role (go, support, goalie: scripts/bot/brain.gd); p1 has none (WP-05-04c)
		list.append(row)
	s["cars"] = list
	var p: Vector3 = ball["pos"]
	var v: Vector3 = ball["vel"]
	s["ball"] = {"x": p.x, "y": p.y, "z": p.z, "vx": v.x, "vy": v.y, "vz": v.z, "last_id": str(last_touch.get("id", "")),
		"last_team": str(last_touch.get("team", "")), "out": bool(ball.get("out", false))}
	var pl: Array = []
	for pd: Dictionary in pads:
		pl.append(pd["timer"])
	s["pads"] = pl
	s["events"] = events.duplicate(true)
	s["goals"] = goals.duplicate()
	s["stats"] = stats.duplicate(true)
	s["arena"] = {"hx": law.arena["hx"], "hz": law.arena["hz"], "goal_half": law.arena["goal_half"], "goal_h": law.arena["goal_h"],
		"ball_r": law.ball_c["r"]}
	return s
