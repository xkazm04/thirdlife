extends "sim_ball.gd"
## Half-court 3 v 3: the game's own simulation, its frame (sim_base.gd says what an intent is). The bodies, the verbs,
## the contact and the rules.

var sudden := false             # WP-01-10: the horn sounded on a tie: the next basket wins (said once)


## WP-01-10: the level may change (keys 1 2 3) before anything happened (0:0 in the first 10 s), after the end, and in a drill.
func levels_open() -> bool:
	return over or drill != "" or (int(score["crew"]) == 0 and int(score["quarry"]) == 0 and clock < 600)


func setup(t: Dictionary, r: RandomNumberGenerator) -> void:
	tune = t
	rng = r
	verbs = t["verbs"]
	level = int(t["level"])
	players.clear()
	by_id.clear()
	for i in IDS.size():
		var p := P.new()
		p.id = IDS[i]
		p.team = "crew" if i < 3 else "quarry"
		players.append(p)
		all_players.append(p)
		by_id[p.id] = p
		stats[p.id] = {}
	restart()


func restart() -> void:
	drill = ""
	players = all_players.duplicate()
	var sp: Array = tune["rules"]["start_pos"]
	for i in players.size():
		var p: P = players[i]
		p.pos = Vector2(sp[i][0], sp[i][1])
		p.vel = Vector2.ZERO
		p.face = 0.0 if p.team == "crew" else PI
		p.y = 0.0
		p.vy = 0.0
		p.act = "free"
		p.af = 0
		p.energy = 1.0
		p.stop = 0
		p.push_f = 0
		p.data = {}
	score = {"crew": 0, "quarry": 0}
	over = false
	winner = ""
	clock = 0
	dead_f = 0
	sudden = false
	restart_n += 1
	_give("you", "start")
	cleared = true
	emit("match_start")


## A drill: everybody but you leaves the court (not drawn, not simulated). "gym": no ball. "ball": the ball is yours
## and comes back to you after every shot.
const BUFFER_F := 8
const DRILLS := {
	# who stands where (x, z, facing in degrees: 0 = toward the hoop) and who holds the ball; the rest leave the court
	"gym": {"at": {"you": [-6.8, 6.0, -90]}, "ball": ""},
	"ball": {"at": {"you": [0.0, 8.0, 0]}, "ball": "you"},
	"ball_deep": {"at": {"you": [0.0, 9.2, 0]}, "ball": "you"},
	"loose": {"at": {"you": [0.0, 9.0, 0]}, "ball": "floor"},
	"pass": {"at": {"you": [0.0, 8.0, 0], "mags": [4.0, 6.0, 0]}, "ball": "you"},
	"block": {"at": {"you": [0.0, 5.9, 180], "crane": [0.0, 7.0, 0]}, "ball": "crane"},
	"block_dunk": {"at": {"you": [0.0, 2.6, 180], "crane": [0.0, 5.2, 0]}, "ball": "crane"},
	"steal": {"at": {"you": [0.0, 6.2, 180], "crane": [0.0, 7.1, 0]}, "ball": "crane"},
	"steal_back": {"at": {"you": [0.0, 6.2, 180], "crane": [0.0, 7.1, 180]}, "ball": "crane"},
	"shove": {"at": {"you": [0.0, 6.2, 180], "crane": [0.0, 7.1, 0]}, "ball": "crane"},
	"rebound": {"at": {"you": [0.9, 2.9, 0]}, "ball": "rim"},
	"drive": {"at": {"you": [0.0, 8.5, 0], "crane": [0.0, 6.0, 180]}, "ball": "you"},
}
var drill_f := 0

## A drill: the players it names stand where it says, everybody else leaves the court (not drawn, not simulated).
## The brain plays the others' part of a drill (brain.gd, _drill). The rules do not run.
func set_drill(kind: String) -> void:
	drill = kind
	drill_f = frame
	level = int(tune.get("drill_level", level))      # WP-01-10: a drill stages its rivals at PRO whatever the match level
	sudden = false
	over = false
	winner = ""
	score = {"crew": 0, "quarry": 0}
	var d: Dictionary = DRILLS[kind]
	players = []
	for p in all_players:
		p.vel = Vector2.ZERO
		p.y = 0.0
		p.vy = 0.0
		p.act = "free"
		p.af = 0
		p.energy = 1.0
		p.push_f = 0
		p.stop = 0
		p.data = {}
		if d["at"].has(p.id):
			var a: Array = d["at"][p.id]
			p.pos = Vector2(a[0], a[1])
			p.face = deg_to_rad(float(a[2]))
			players.append(p)
		else:
			p.pos = Vector2(40.0 + all_players.find(p) * 2.0, 40.0)
	var b: String = d["ball"]
	if b == "":
		owner = ""
		ball_state = "none"
		ball = Vector3(0, -5, 0)
	elif b == "floor":
		_loose(Vector3(0, 0, 0), "")
		ball = Vector3(0.0, 0.12, 6.5)
		ball_vel = Vector3.ZERO
	elif b == "rim":
		_loose(Vector3(0.9, 2.6, 1.6), "crew")
		ball = hoop() + Vector3(0.1, 0.1, 0.2)
		flight = {"rim": true}
	else:
		_give(b, "start")
	side = by_id["you"].team if b in ["", "you", "floor", "rim"] else by_id[b].team
	cleared = true
	emit("drill", "you", "", {"kind": kind})


# ------------------------------------------------------------------------------------------------ the frame
func step(f: int, intents: Dictionary) -> void:
	frame = f
	if over:
		for p in players:
			p.vel = p.vel.move_toward(Vector2.ZERO, float(tune["move"]["brake"]) * DT)
			p.pos += p.vel * DT
		_ball_follow()
		return
	for p in players:
		var it: Dictionary = intents.get(p.id, {})
		var shoot: bool = bool(it.get("shoot", false))
		var passing: bool = bool(it.get("pass", false))
		var e := {"move": it.get("move", Vector2.ZERO), "turbo": bool(it.get("turbo", false)),
			"shoot_down": shoot and not p.held_shoot, "shoot_up": p.held_shoot and not shoot, "shoot": shoot,
			"pass_down": passing and not p.held_pass, "face": it.get("face", null)}
		p.held_shoot = shoot
		p.held_pass = passing
		if p.stop > 0:
			p.stop -= 1
			continue
		p.af += 1
		_act(p, e)
		_move(p, e)
	_bodies()
	_ball_step()
	_rules()


func _act(p: P, e: Dictionary) -> void:
	var mine: bool = owner == p.id and ball_state == "held"
	# a press while busy (landing, recovering) is kept BUFFER_F frames and played the moment the body is free
	if p.act != "free":
		if e["shoot_down"]:
			p.data["buf_shoot"] = frame + BUFFER_F
		if e["pass_down"]:
			p.data["buf_pass"] = frame + BUFFER_F
	else:
		if not e["shoot_down"] and e["shoot"] and frame <= int(p.data.get("buf_shoot", -1)):
			e["shoot_down"] = true
		if not e["pass_down"] and frame <= int(p.data.get("buf_pass", -1)):
			e["pass_down"] = true
		p.data.erase("buf_shoot")
		p.data.erase("buf_pass")
	var was := p.act
	var n_ev := int(counts.get("press", 0)) + int(counts.get("call", 0)) + int(counts.get("fake", 0))
	_act_step(p, e, mine)
	# a key that got no answer at all is counted (the playtester's dead key): free, pressed, and nothing started
	if was == "free" and (e["shoot_down"] or e["pass_down"]) and p.act == "free" 			and int(counts.get("press", 0)) + int(counts.get("call", 0)) + int(counts.get("fake", 0)) == n_ev:
		emit("dead_key", p.id, "", {"key": "shoot" if e["shoot_down"] else "pass"})


func _act_step(p: P, e: Dictionary, mine: bool) -> void:
	match p.act:
		"free":
			if e["shoot_down"]:
				if mine:
					_start_shot(p, e)
				elif verbs["jump"]:
					_to_act(p, "crouch")
					emit("press", p.id, "", {"verb": "jump"})
			elif e["pass_down"]:
				if mine:
					if verbs["pass"]:
						_to_act(p, "pass")
						p.data["pass_dir"] = e["move"]
						emit("press", p.id, "", {"verb": "pass"})
				elif side == p.team and (ball_state == "held" or (ball_state in ["pass", "shot"] and not e["turbo"])):
					# on offence Q without the ball is the call, also while a mate's pass or shot is in the air (a late press
					# used to become a steal reach at nobody: 33 frames locked out of the play); a mate answers it once he holds
					# the ball, within the call's 45 frames
					p.data["called"] = frame
					emit("call", p.id, owner)
				elif e["turbo"] and verbs["shove"] and p.energy >= float(tune["turbo"]["shove_cost"]):
					p.energy -= float(tune["turbo"]["shove_cost"])
					_to_act(p, "shove")
					p.data["hit"] = false
					_aim_at_nearest(p, 2.0)
					emit("press", p.id, "", {"verb": "shove"})
				elif verbs["steal"] and frame >= p.lock_steal:
					_to_act(p, "steal")
					p.data["hit"] = false
					_aim_at_nearest(p, 1.8)
					p.lock_steal = frame + int(tune["steal"]["cooldown_f"])
					emit("press", p.id, "", {"verb": "steal"})
		"gather":
			_turn_to(p, hoop2() - p.pos, float(tune["move"]["turn"]))
			var s: Dictionary = tune["shoot"]
			if not e["shoot"] and p.af <= int(s["fake_before_f"]):
				_to_act(p, "fake")
				emit("fake", p.id)
			elif p.af >= int(s["gather_f"]):
				_to_act(p, "air_shot")
				p.vy = sqrt(2.0 * G * float(s["rise"]) * (float(tune["turbo"]["jump_mult"]) if p.turbo else 1.0))
				p.data["released"] = false
				p.data["let_go"] = not e["shoot"]
				emit("takeoff", p.id)
		"fake":
			if p.af >= int(tune["shoot"]["fake_recover_f"]):
				_to_act(p, "free")
		"air_shot":
			var s2: Dictionary = tune["shoot"]
			if not e["shoot"]:
				p.data["let_go"] = true
			if not p.data["released"] and (p.data["let_go"] or p.af >= int(s2["auto_release_f"])) and owner == p.id:
				p.data["released"] = true
				_release(p, false)
			if p.y <= 0.0 and p.af > 2:
				_land(p)
		"layup":
			if p.af == int(tune["layup"]["release_f"]) and owner == p.id:
				_release(p, true)
			if p.y <= 0.0 and p.af > 2:
				_land(p)
		"dunk_gather":
			_turn_to(p, hoop2() - p.pos, float(tune["move"]["turn"]) * 2.0)
			if p.af >= int(tune["dunk"]["gather_f"]):
				_to_act(p, "dunk")
				p.data["dunk_from"] = p.pos
				var to: Vector2 = hoop2() + (p.pos - hoop2()).normalized() * 0.35
				p.data["dunk_to"] = to
				emit("takeoff", p.id, "", {"dunk": true})
		"dunk":
			var k: Dictionary = tune["dunk"]
			var fly := int(k["fly_f"])
			var u: float = clampf(float(p.af) / fly, 0.0, 1.0)
			p.y = float(k["rise"]) * sin(PI * 0.5 * u) if p.af <= fly else float(k["rise"]) * (1.0 - clampf(float(p.af - fly - int(k["hang_f"])) / 18.0, 0.0, 1.0))
			if p.af == fly and owner == p.id:
				_slam(p)
			if p.af > fly + int(k["hang_f"]) + 18:
				p.y = 0.0
				_to_act(p, "land")
		"crouch":
			if p.af >= int(tune["jump"]["crouch_f"]):
				_to_act(p, "jump")
				p.vy = sqrt(2.0 * G * float(tune["jump"]["rise"]) * (float(tune["turbo"]["jump_mult"]) if p.turbo else 1.0))
				emit("takeoff", p.id, "", {"jump": true})
		"jump":
			if p.y <= 0.0 and p.af > 2:
				_land(p)
		"land":
			if p.af >= int(tune["jump"]["land_f"]):
				_to_act(p, "free")
		"pass":
			var pk: Dictionary = tune["pass"]
			if p.af == int(pk["windup_f"]) and owner == p.id:
				_throw(p, p.data.get("pass_dir", Vector2.ZERO), str(p.data.get("to", "")))
			if p.af >= int(pk["windup_f"]) + int(pk["recover_f"]):
				p.data.erase("to")
				_to_act(p, "free")
		"steal":
			var st: Dictionary = tune["steal"]
			var lo := int(st["windup_f"])
			if p.af >= lo and p.af < lo + int(st["active_f"]) and not p.data["hit"]:
				_steal_check(p)
			if p.af >= lo + int(st["active_f"]) + int(st["recover_f" if p.data["hit"] else "whiff_f"]):
				_to_act(p, "free")
		"shove":
			var sv: Dictionary = tune["shove"]
			var lo2 := int(sv["windup_f"])
			if p.af >= lo2 and p.af < lo2 + int(sv["active_f"]) and not p.data["hit"]:
				_shove_check(p)
			if p.af == lo2 + int(sv["active_f"]) and not p.data["hit"]:
				emit("whiff", p.id, "", {"verb": "shove"})
			if p.af >= lo2 + int(sv["active_f"]) + int(sv["recover_f" if p.data["hit"] else "whiff_f"]):
				_to_act(p, "free")
		"down":
			if p.af >= int(p.data.get("down_f", tune["shove"]["down_f"])):
				_to_act(p, "getup")
				emit("getup", p.id)
		"getup":
			if p.af >= int(tune["shove"]["getup_f"]):
				_to_act(p, "free")
		"stagger":
			if p.af >= int(tune["bump"]["stagger_f"]):
				_to_act(p, "free")
	# the air: a jump's own law (the dunk and the layup's height are written above)
	if p.act in ["air_shot", "jump", "layup"]:
		if p.act == "layup" and p.af == 1:
			p.vy = sqrt(2.0 * G * float(tune["layup"]["rise"]))
		p.y += p.vy * DT
		p.vy -= G * DT
		if p.y < 0.0:
			p.y = 0.0


# a reach or a shove turns at once to the nearest opponent in range (the carrier first): the press answers the man you meant
func _aim_at_nearest(p: P, within: float) -> void:
	var best: P = null
	var c := carrier()
	if c != null and c.team != p.team and c.pos.distance_to(p.pos) <= within:
		best = c
	else:
		for o in players:
			if o.team != p.team and o.pos.distance_to(p.pos) <= within and (best == null or o.pos.distance_to(p.pos) < best.pos.distance_to(p.pos)):
				best = o
	if best != null:
		p.face = angle_of(best.pos - p.pos)


func _land(p: P) -> void:
	p.y = 0.0
	p.vy = 0.0
	_to_act(p, "land")
	emit("land", p.id)


func _start_shot(p: P, e: Dictionary) -> void:
	var d := hoop_dist(p.pos)
	if not cleared or not verbs["shoot"]:
		# not allowed yet: the shot is a pump fake (an answer, never a dead key)
		_to_act(p, "fake")
		emit("fake", p.id, "", {"why": "clear"})
		return
	var dk: Dictionary = tune["dunk"]
	if verbs["dunk"] and e["turbo"] and p.energy > 0.0 and d <= float(dk["range"]) and d >= float(dk["min"]):
		_to_act(p, "dunk_gather")
		emit("press", p.id, "", {"verb": "dunk"})
		return
	if d <= float(tune["layup"]["range"]) and p.vel.length() > 1.5:
		_to_act(p, "layup")
		p.data["from"] = p.pos
		emit("press", p.id, "", {"verb": "layup"})
		emit("takeoff", p.id, "", {"layup": true})
		return
	_to_act(p, "gather")
	emit("press", p.id, "", {"verb": "shoot"})


# ------------------------------------------------------------------------------------------------ movement
func _move(p: P, e: Dictionary) -> void:
	var m: Dictionary = tune["move"]
	var mv: Vector2 = e["move"]
	if mv.length() > 1.0:
		mv = mv.normalized()
	var mine := owner == p.id and ball_state == "held"
	var wants: bool = e["turbo"] and mv.length() > 0.1 and verbs["turbo"]
	p.turbo = wants and p.energy > 0.0
	if p.turbo:
		p.energy = maxf(0.0, p.energy - DT / float(tune["turbo"]["seconds"]))
		p.rest = 0
	else:
		p.rest += 1
		if p.rest > int(tune["turbo"]["rest_f"]):
			p.energy = minf(1.0, p.energy + float(tune["turbo"]["refill"]) * DT)
	var speed := float(m["turbo"] if p.turbo else m["run"]) * (float(m["carrier"]) if mine else 1.0)
	speed *= float(p.data.get("speed_mult", 1.0))
	var grounded := p.act in ["free", "pass", "steal", "shove", "fake", "land", "stagger", "gather", "crouch", "dunk_gather", "down", "getup"]
	if p.act in ["air_shot", "jump"]:
		# a jump keeps most of its take-off speed and steers a little
		var keep := p.vel
		p.vel = keep.move_toward(mv * speed * float(m["air_keep"]), float(m["air_steer"]) * DT)
	elif p.act == "layup":
		var to := hoop2() - p.pos
		p.vel = to.normalized() * float(tune["layup"]["speed"]) if to.length() > 0.6 else Vector2.ZERO
	elif p.act == "dunk":
		# the flight to the rim: the path's own step (a body met on the way does not fling him)
		var k: Dictionary = tune["dunk"]
		var fly := float(k["fly_f"])
		var u1: float = clampf(float(p.af) / fly, 0.0, 1.0)
		var u0: float = clampf(float(p.af - 1) / fly, 0.0, 1.0)
		p.vel = ((p.data["dunk_to"] as Vector2) - (p.data["dunk_from"] as Vector2)) * (u1 - u0) / DT
	else:
		var allow := 1.0
		match p.act:
			"gather", "fake", "crouch", "dunk_gather", "down", "getup":
				allow = 0.0
			"land":
				allow = 0.3
			"pass", "steal":
				allow = 0.6
			"stagger":
				allow = float(tune["bump"]["slow"])
			"shove":
				allow = 0.0
		var target := mv * speed * allow
		if p.act == "shove" and p.af < int(tune["shove"]["windup_f"]) + int(tune["shove"]["active_f"]):
			target = face_dir(p) * 3.0
		var rate := float(m["accel"]) if target.length() >= p.vel.length() * 0.9 and target.dot(p.vel) >= 0.0 else float(m["brake"])
		p.vel = p.vel.move_toward(target, rate * DT)
	# the push of a hit travels over its frames
	if p.push_f > 0:
		p.push_f -= 1
		p.pos += p.push
	p.pos += p.vel * DT
	# facing: the way you move; while standing, a bot may ask to face its man
	if p.act in ["free", "pass", "steal", "land", "stagger"] and grounded:
		var want: Variant = e.get("face", null)
		# on defence a body squares up to the carrier near him (a defensive slide): steal and shove reach the way he faces
		var c := carrier()
		if want == null and c != null and c.team != p.team and c.pos.distance_to(p.pos) < 3.0 and p.vel.length() < float(m["run"]) * 0.8:
			want = c.pos - p.pos
		if want != null and c != null and c.team != p.team and c.pos.distance_to(p.pos) < 3.0 and mv.length() > 0.1 and p.vel.length() < float(m["run"]) * 0.8:
			_turn_to(p, want, float(m["turn"]))
		elif mv.length() > 0.1:
			_turn_to(p, mv, float(m["carrier_turn"] if mine else m["turn"]))
		elif want != null:
			_turn_to(p, want, float(m["turn"]))
	# the court's edge holds the bodies (the fence is just beyond it)
	var c: Dictionary = tune["court"]
	var lim := float(c["half_w"]) - 0.3
	p.pos.x = clampf(p.pos.x, -lim, lim)
	p.pos.y = clampf(p.pos.y, 0.3, float(c["depth"]) - 0.3)


func _bodies() -> void:
	var c: Dictionary = tune["court"]
	var lim := float(c["half_w"]) - 0.3
	for k in 7:
		_separate(k == 0)
		if k == 6:
			break
		for p in players:
			p.pos.x = clampf(p.pos.x, -lim, lim)
			p.pos.y = clampf(p.pos.y, 0.3, float(c["depth"]) - 0.3)


func _separate(first: bool) -> void:
	var r := float(tune["body"]["radius"])
	for i in players.size():
		for j in range(i + 1, players.size()):
			var a: P = players[i]
			var b: P = players[j]
			var d := b.pos - a.pos
			var dist := d.length()
			if dist >= 2.0 * r or dist < 0.0001:
				if dist < 0.0001:
					d = Vector2(1, 0)
					dist = 0.0001
				else:
					continue
			var n := d / dist
			var over_by := 2.0 * r - dist
			# a body that stands set is the heavier: a mover is turned by it
			var wa := 0.5
			if a.vel.length() < 1.0 and b.vel.length() > 2.0:
				wa = 0.2
			elif b.vel.length() < 1.0 and a.vel.length() > 2.0:
				wa = 0.8
			a.pos -= n * over_by * wa
			b.pos += n * over_by * (1.0 - wa)
			# a carrier running into a set defender is stopped (the body-up): he staggers, the defender holds
			if not first:
				continue
			for pair in [[a, b, n], [b, a, -n]]:
				var mover: P = pair[0]
				var wall: P = pair[1]
				var nn: Vector2 = pair[2]
				if mover.id == owner and ball_state == "held" and mover.team != wall.team and mover.act == "free" \
						and mover.vel.length() > float(tune["bump"]["speed"]) and wall.vel.length() < 1.6 \
						and mover.vel.normalized().dot(nn) > 0.6 and frame >= mover.bumped and wall.act in ["free", "land"]:
					mover.bumped = frame + 40
					mover.vel *= 0.3
					_to_act(mover, "stagger")
					emit("bump", wall.id, mover.id)
					_hitstop(mover, wall, 3)


func _steal_check(p: P) -> void:
	var c := carrier()
	if c == null or c.team == p.team or c.act in ["air_shot", "layup", "dunk", "dunk_gather"]:
		return
	var st: Dictionary = tune["steal"]
	if not _in_cone(p, c, float(st["reach"]), float(st["cone"])):
		return
	p.data["hit"] = true
	var chance := float(st["chance"])
	if c.vel.length() < 1.0:
		chance *= float(st["still_mult"])
	# the ball is on the carrier's far side when he turns his back to the stealer
	if face_dir(c).dot((p.pos - c.pos).normalized()) < -0.2:
		chance *= float(st["shield_mult"])
	if c.act == "gather":
		chance *= 0.5
	if rng.randf() < chance:
		_hitstop(p, c, int(st["stop_f"]))
		emit("steal", p.id, c.id)
		_gain(p, "steal")
	else:
		emit("steal_miss", p.id, c.id)


func _shove_check(p: P) -> void:
	var sv: Dictionary = tune["shove"]
	for q in players:
		if q.team == p.team or q.act in ["down", "getup"] or q.y > 0.8:
			continue
		if not _in_cone(p, q, float(sv["reach"]), float(sv["cone"])):
			continue
		p.data["hit"] = true
		var away = (q.pos - p.pos).normalized()
		q.push = away * float(sv["push"]) / float(sv["push_f"])
		q.push_f = int(sv["push_f"])
		q.vel = Vector2.ZERO
		q.y = 0.0
		q.vy = 0.0
		q.data["down_f"] = int(sv["down_f"])
		q.data["fell_back"] = face_dir(q).dot(away) < 0.0
		_to_act(q, "down")
		_hitstop(p, q, int(sv["stop_f"]))
		emit("shove", p.id, q.id)
		if owner == q.id and ball_state == "held":
			_loose(Vector3(away.x * 2.0 + rng.randf_range(-1.0, 1.0), 2.5, away.y * 2.0 + rng.randf_range(-1.0, 1.0)), q.team)
			emit("strip", p.id, q.id)
		return


func _rules() -> void:
	var c := carrier()
	if c != null and not cleared and hoop_dist(c.pos) > float(tune["court"]["arc"]) + 0.1:
		cleared = true
		emit("cleared", c.id)
	if over or drill != "":
		return
	clock += 1
	if ball_state == "held" or ball_state == "pass":
		shot_clock -= 1
		if shot_clock <= 0:
			emit("shot_clock", owner, "", {"team": side})
			dead_f = int(tune["rules"]["dead_f"])
			dead_to = other(side)
			var top: Array = tune["court"]["top"]
			dead_from = Vector3(top[0], 1.0, top[1])
			if c:
				c.nopick = frame + 30
			_loose(Vector3.ZERO, side)
			ball_state = "dead"
	if clock >= int(float(tune["rules"]["time_s"]) * 60.0) and not over:
		if score["crew"] != score["quarry"]:
			_finish("crew" if score["crew"] > score["quarry"] else "quarry", "time")
		elif not sudden:
			emit("sudden")
			sudden = true
