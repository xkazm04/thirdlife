extends RefCounted
## A bot driver: Rocket League's three roles (the first man goes to the ball, the second supports, the third keeps
## goal) and its verbs (drive, boost, jump, dodge into the ball, the kickoff flip), seen through a reaction delay and
## driven with an aim error and a wobbling hand. A level is the same brain with clumsier numbers (data/bots.json):
## a rookie chases the ball with all three, turns late and wide and never flips; nobody is ever absent.

var g
var k
var p: Dictionary
var role: String = "go"
var seq: Array = []              # a macro of [frames, {throttle, steer, boost, jump}] steps (a jump, a flip)
var away: int = 0
var stuck: int = 0
var backing: int = 0
var aim_err: float = 0.0
var aim_until: int = 0
var kick_live: bool = false
var last_out: Dictionary = {}
var jump_cool: int = 0
var flip_roll_f: int = -9999
var will_flip: bool = false


func setup(game, car, params: Dictionary) -> void:
	g = game
	k = car
	p = params


func kickoff() -> void:
	seq.clear()
	away = 0
	stuck = 0
	backing = 0
	kick_live = true
	jump_cool = 0


func _rng() -> RandomNumberGenerator:
	return g.ctx.rng


func think(frame: int) -> Dictionary:
	jump_cool = maxi(jump_cool - 1, 0)
	if not seq.is_empty():
		var step: Array = seq[0]
		step[0] = int(step[0]) - 1
		if int(step[0]) <= 0:
			seq.pop_front()
		return step[1]
	if away > 0:
		away -= 1
		return last_out
	if _rng().randf() < float(p["away_per_min"]) / 3600.0:
		var lf: Array = p["away_f"]
		away = _rng().randi_range(int(lf[0]), int(lf[1]))
	var s: Dictionary = g.seen(int(p["reaction_f"]))
	if s.is_empty():
		return {}
	var out: Dictionary = _decide(s, frame)
	last_out = out
	return out


func _goal(team: String) -> Vector3:
	var hz: float = g.law.arena["hz"]
	return Vector3(0, 0, hz if team == "red" else -hz)


func _opp_goal() -> Vector3:
	return _goal("mint" if k.team == "red" else "red")


func _own_goal() -> Vector3:
	return _goal(k.team)


## The ball where this car can meet it: the first point of the predicted path it can reach in time.
func _intercept(s: Dictionary) -> Dictionary:
	var shift: int = int(p["reaction_f"]) / 2
	var sp: float = k.speed()
	var best: Vector3 = s["ball"]
	var t_best: float = 0.0
	var traj: Array = g.traj
	var reach_h: float = 2.6 + (2.2 if float(p["jump_chance"]) > 0.5 else 0.6)
	for i: int in range(shift, traj.size()):
		var bp: Vector3 = traj[i]
		var t: float = (i - shift + 1) * 2.0 / 60.0
		var d: float = Vector2(bp.x - k.pos.x, bp.z - k.pos.z).length()
		var v: float = clampf(sp + 5.0, 12.0, maxf(23.0 if k.boost > 10.0 else 14.0, sp))   # a supersonic car reaches at its speed
		if d / v <= t and bp.y < reach_h:
			return {"pos": bp, "t": t}
		best = bp
		t_best = t
	return {"pos": best, "t": t_best}


func _roles(s: Dictionary) -> String:
	var rot: float = p["rotate"]
	if rot < 0.3:
		return "go"
	var mates: Array = []
	var ball: Vector3 = s["ball"]
	var og: Vector3 = _own_goal()
	for i: int in g.cars.size():
		var c = g.cars[i]
		if c.team != k.team or not c.alive():
			continue
		var cp: Vector3 = s["cars"][i][0]
		var d: float = Vector2(cp.x - ball.x, cp.z - ball.z).length()
		# on the wrong side of the ball (nearer the rival goal than it) costs the time to come round
		var wrong: bool = absf(cp.z - og.z) > absf(ball.z - og.z) + 2.0
		mates.append([d + (25.0 if wrong else 0.0), c.id])
	mates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var rank: int = 0
	for i: int in mates.size():
		if mates[i][1] == k.id:
			rank = i
	if rank == 0:
		return "go"
	if rank == 1 or rot < 0.8:
		return "support"
	return "goalie"


func _decide(s: Dictionary, frame: int) -> Dictionary:
	var ball: Vector3 = s["ball"]
	if kick_live:
		if (g.ball["vel"] as Vector3).length() > 1.0 or g.kick_f > 240:
			kick_live = false
	role = _roles(s)
	var og: Vector3 = _own_goal()
	# a ball coming at our goal fast: whoever is nearest the goal goes for it (a save), as often as the level reads it
	var bv: Vector3 = s["bvel"]
	var to_goal: float = bv.dot((og - ball).normalized())
	if role == "goalie" and to_goal > 8.0 and ball.distance_to(og) < 40.0 and _rng().randf() < float(p["save"]) * 0.2:
		role = "go"
	if kick_live and role == "go":
		return _kickoff(ball)
	match role:
		"go":
			return _attack(s, frame)
		"support":
			# the second man pressures a ball that comes to him (RL's rotation: the first man missed, the next one goes)
			var near: float = Vector2(ball.x - k.pos.x, ball.z - k.pos.z).length()
			var goal_side: bool = absf(k.pos.z - og.z) < absf(ball.z - og.z) + 2.0
			if near < float(p.get("press_m", 18.0)) and goal_side:
				return _attack(s, frame)
			var hunt: Dictionary = _demo_hunt(s)
			if not hunt.is_empty():
				return hunt
			if k.boost < float(p["pad_low"]):
				var pad: Vector3 = _pad()
				if pad != Vector3.INF:
					return _drive(pad, 0.0, false)
			var spot: Vector3 = og.lerp(ball, 0.55)
			spot.x = clampf(spot.x + (12.0 if k.slot % 2 == 0 else -12.0), -50.0, 50.0)
			return _drive(spot, 14.0, false)
		_:
			# the last man shadows: a spot between the ball and the goal's middle that moves as the ball moves
			var gz: Vector3 = og.lerp(Vector3(ball.x, 0, ball.z), 0.22)
			gz.x = clampf(gz.x, -14.0, 14.0)
			gz.y = 0.0
			return _drive(gz, 10.0, false)


## A rival lined up ahead and a full enough tank: go for the demolition (boost to supersonic, nose first).
var hunting: String = ""
var hunt_f: int = 0


func _demo_hunt(s: Dictionary) -> Dictionary:
	if float(p.get("demo_chance", 0.0)) <= 0.0:
		return {}
	if hunting == "":
		if k.boost < 40.0 or g.ctx.frame % 30 != 0 or _rng().randf() >= float(p["demo_chance"]) * 0.3:
			return {}
		var f: Vector3 = k.fwd()
		for i: int in g.cars.size():
			var c = g.cars[i]
			if c.team == k.team or not c.alive():
				continue
			var cp: Vector3 = s["cars"][i][0]
			var to: Vector3 = cp - k.pos
			to.y = 0.0
			if to.length() > 12.0 and to.length() < 45.0 and f.dot(to.normalized()) > 0.85:
				hunting = c.id
				hunt_f = 150
				break
		if hunting == "":
			return {}
	hunt_f -= 1
	var v = g.car_by_id(hunting)
	if hunt_f <= 0 or v == null or not v.alive() or k.boost <= 0.0:
		hunting = ""
		return {}
	var out: Dictionary = _drive(v.pos + v.vel * 0.3, 0.0, true)
	out["boost"] = true
	return out


func _kickoff(ball: Vector3) -> Dictionary:
	var d: float = Vector2(ball.x - k.pos.x, ball.z - k.pos.z).length()
	# a rookie taker sees GO late (data/bots.json kick_late_f), then drives in on the throttle alone
	if g.kick_f < int(p.get("kick_late_f", 0)):
		return {"throttle": 0.0, "steer": 0.0, "boost": false, "jump": false}
	var out: Dictionary = _drive(ball, 0.0, true)
	# RL's kickoff is a race on boost; a rookie drives in on the throttle alone (clumsiness: the newcomer can contest it)
	out["boost"] = bool(p.get("kick_boost", true))
	if bool(p["kick_dodge"]) and d < 11.0 and k.on_ground and jump_cool == 0:
		_flip(1.0)
	return out


func _attack(s: Dictionary, frame: int) -> Dictionary:
	var hit: Dictionary = _intercept(s)
	var bp: Vector3 = hit["pos"]
	var goal: Vector3 = _opp_goal()
	if frame >= aim_until:
		aim_err = _rng().randf_range(-1.0, 1.0) * float(p["aim_error"])
		aim_until = frame + 90
	var line: Vector3 = Vector3(bp.x - goal.x, 0, bp.z - goal.z).normalized().rotated(Vector3.UP, aim_err)
	var approach: Vector3 = Vector3(bp.x, 0, bp.z) + line * float(p["offset"])
	var me := Vector3(k.pos.x, 0, k.pos.z)
	# on the goal side of the ball: come round it, never through it toward our own goal
	var side: float = (me - Vector3(bp.x, 0, bp.z)).dot(-line)
	var target: Vector3 = approach
	if side > 1.5:
		var perp := Vector3(-line.z, 0, line.x)
		var sgn: float = signf((me - bp).dot(perp))
		if sgn == 0.0:
			sgn = 1.0
		target = Vector3(bp.x, 0, bp.z) + perp * sgn * 7.0 + line * 7.0
	var out: Dictionary = _drive(target, 0.0, true)
	# the touch, read on the ball as seen now: close, lined up and low, a flip into it for power; high, a jump to meet it
	var now: Vector3 = s["ball"]
	var d: float = me.distance_to(Vector3(now.x, 0, now.z))
	var f: Vector3 = k.fwd()
	var to_ball: Vector3 = (Vector3(now.x, 0, now.z) - me).normalized()
	var aligned: bool = f.dot(to_ball) > 0.85
	if k.on_ground and jump_cool == 0 and aligned:
		if now.y < 2.4 and d < 3.2 + k.speed() * 0.12:
			# one decision an approach: a level flips into the ball as often as its dodge_chance, not once a frame
			if frame - flip_roll_f > 60:
				flip_roll_f = frame
				will_flip = _rng().randf() < float(p["dodge_chance"])
			if will_flip:
				will_flip = false
				_flip(1.0)
		elif now.y > 2.8 and now.y < 6.0 and d < 3.0 + k.speed() * 0.3 and _rng().randf() < float(p["jump_chance"]) * 0.3:
			_jump(int(clampf((now.y - 2.0) * 5.0, 3.0, 12.0)))
	return out


func _flip(fwd: float) -> void:
	seq = [[3, {"throttle": 1.0, "steer": 0.0, "boost": true, "jump": true}], [3, {"throttle": 1.0, "steer": 0.0, "boost": true, "jump": false}],
		[4, {"throttle": fwd, "steer": 0.0, "boost": false, "jump": true}], [20, {"throttle": 1.0, "steer": 0.0, "boost": false, "jump": false}]]
	jump_cool = 90


func _jump(hold: int) -> void:
	seq = [[hold, {"throttle": 1.0, "steer": 0.0, "boost": false, "jump": true}], [24, {"throttle": 0.0, "steer": 0.0, "boost": false, "jump": false}]]
	jump_cool = 90


func _pad() -> Vector3:
	var best: Vector3 = Vector3.INF
	var bd: float = 1e9
	for pd: Dictionary in g.pads:
		if not pd["big"] or int(pd["timer"]) > 0:
			continue
		var pp: Vector3 = pd["pos"]
		if signf(pp.z) != signf(_own_goal().z):
			continue
		var d: float = pp.distance_to(k.pos)
		if d < bd:
			bd = d
			best = pp
	return best


## Steer and throttle toward a point; want_speed 0 means as fast as it can.
func _drive(target: Vector3, want_speed: float, may_boost: bool) -> Dictionary:
	var to: Vector3 = target - k.pos
	to.y = 0.0
	var dist: float = to.length()
	var f: Vector3 = k.fwd()
	var r: Vector3 = k.right()
	var ang: float = atan2(to.dot(r), to.dot(f))
	ang += _rng().randf_range(-1.0, 1.0) * float(p["wobble"]) * 0.3
	var steer: float = clampf(ang * float(p["steer_gain"]), -1.0, 1.0)
	var th: float = float(p["throttle"])
	var sp: float = k.forward_speed()
	if absf(ang) > 1.7 and sp > 12.0:
		th = 0.1
	# inside the turning circle a car at speed only orbits its target: off the throttle (and on the brake when deep
	# inside) until the circle is small enough (RL's curvature shrinks with speed: 1.2 car lengths at rest, 9.6 flat out)
	var radius: float = 1.0 / maxf(g.law.curve(g.law.car_c["curvature"], absf(sp)), 0.001)
	var need: float = 2.0 * radius * sin(minf(absf(ang), PI * 0.5))
	if absf(ang) > 0.25 and dist < need and sp > 4.0:
		th = -1.0 if dist < need * 0.5 else 0.0
	if want_speed > 0.0:
		var slow: float = want_speed * clampf(dist / 12.0, 0.0, 1.0)
		if sp > slow + 3.0:
			th = -0.4
		elif dist < 2.0:
			th = 0.0
	# boost up to the level's top speed (data/bots.json boost_top, m/s): a rookie stops at the throttle's 22.6 (1410 uu/s), a
	# pro and an allstar go on to supersonic (2200 uu/s = 35.2) as RL players do; the tank (3 s) and the pads ration it
	var boost: bool = may_boost and absf(ang) < float(p["boost_angle"]) and dist > float(p["boost_min_dist"]) and k.on_ground and sp < float(p.get("boost_top", 22.0))
	# arrived where it wanted to wait: turn to face the ball, creeping, never parked dead
	if want_speed > 0.0 and dist < 4.0:
		var bl: Vector3 = (g.ball["pos"] as Vector3) - k.pos
		var ab: float = atan2(bl.dot(r), bl.dot(f))
		return {"throttle": 0.45 if absf(ab) > 0.35 else 0.15, "steer": clampf(ab * 2.0, -1.0, 1.0), "boost": false, "jump": false}
	# stuck against the boards: back off for half a second
	if k.on_ground and absf(sp) < 1.0 and th > 0.5:
		stuck += 1
	else:
		stuck = maxi(stuck - 1, 0)
	if stuck > 30:
		backing = 30
		stuck = 0
	if backing > 0:
		backing -= 1
		return {"throttle": -1.0, "steer": -steer, "boost": false, "jump": false}
	return {"throttle": th, "steer": steer, "boost": boost, "jump": false}
