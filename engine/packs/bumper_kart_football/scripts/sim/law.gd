extends RefCounted
## The game's own simulation (direction 8): Rocket League's car, ball and arena law, in its numbers
## (data/tuning.json, uu), drawn at units.m_per_uu. Deterministic: no engine physics, no clock, no random draw.
##
## Sources of the numbers: docs/shifts/2026-11-29-night/lanes/G-kart/PROOF-G-kart.md section 0a.

const DT := 1.0 / 60.0

var cfg: Dictionary            # the tuning as read (uu)
var M: float = 0.016           # metres per uu
var car_c: Dictionary = {}     # car constants in metres
var jmp: Dictionary = {}
var air: Dictionary = {}
var ball_c: Dictionary = {}
var arena: Dictionary = {}
var bump: Dictionary = {}
var abil: Dictionary = {}
var events: Array = []         # this frame's events (the game reads and clears them)


func setup(tuning: Dictionary) -> void:
	cfg = tuning
	M = float(cfg["units"]["m_per_uu"])
	var c: Dictionary = cfg["car"]
	car_c = {"max_speed": c["max_speed"] * M, "supersonic": c["supersonic"] * M, "boost_accel": c["boost_accel"] * M,
		"air_boost_accel": c["air_boost_accel"] * M, "brake": c["brake"] * M, "coast": c["coast"] * M,
		"air_throttle": c["air_throttle"] * M, "reverse_max": c["reverse_max"] * M, "grip": c["grip"] * M, "radius": c["radius"] * M,
		"half": Vector3(c["hitbox"][0], c["hitbox"][1], c["hitbox"][2]) * M * 0.5,
		"hit_offset": Vector3(c["hit_offset"][0], c["hit_offset"][1], c["hit_offset"][2]) * M, "wall_keep": float(c["wall_keep"]),
		"tank": float(c["boost_tank"]), "burn": float(c["boost_burn"])}
	var thr: Array = []
	for p: Array in c["throttle"]:
		thr.append([p[0] * M, p[1] * M])
	car_c["throttle"] = thr
	var cur: Array = []
	for p: Array in c["curvature"]:
		cur.append([p[0] * M, p[1] / M])
	car_c["curvature"] = cur
	var j: Dictionary = cfg["jump"]
	jmp = {"impulse": j["impulse"] * M, "hold_accel": j["hold_accel"] * M, "hold_f": int(j["hold_f"]), "double": j["double"] * M,
		"window_f": int(j["window_f"]), "dodge": j["dodge"] * M, "dodge_f": int(j["dodge_f"]), "fall_keep": float(j["dodge_fall_keep"]),
		"gravity": j["gravity"] * M, "land_f": int(j["land_f"]), "flip_tip": j["flip_tip"] * M, "flip_tip_f": j["flip_tip_f"]}
	air = cfg["air"]
	var b: Dictionary = cfg["ball"]
	ball_c = {"r": b["radius"] * M, "mass_ratio": float(b["mass_ratio"]), "e": float(b["restitution"]), "drag": float(b["drag"]),
		"max_speed": b["max_speed"] * M, "slip": float(b["ground_slip"]), "psy_z": float(b["psy_z"]), "psy_fwd": float(b["psy_fwd"]),
		"psy_cool": int(b["psy_cool_f"])}
	var psy: Array = []
	for p: Array in b["psy"]:
		psy.append([p[0] * M, p[1]])
	ball_c["psy"] = psy
	var a: Dictionary = cfg["arena"]
	arena = {"hx": a["half_x"] * M, "hz": a["half_z"] * M, "cr": a["corner_r"] * M, "ceiling": a["ceiling"] * M,
		"goal_half": a["goal_half"] * M, "goal_h": a["goal_h"] * M, "goal_depth": a["goal_depth"] * M, "post_r": a["post_r"] * M,
		"e": float(a["wall_e"])}
	var bp: Dictionary = cfg["bump"]
	bump = {"min_closing": bp["min_closing"] * M, "push": float(bp["push"]), "lift": bp["lift"] * M, "keep": float(bp["attacker_keep"]),
		"stun_f": int(bp["stun_f"]), "cone": float(bp["demo_cone"]), "mate_e": float(bp["mate_e"])}
	abil = cfg["abilities"]


static func curve(table: Array, x: float) -> float:
	if x <= float(table[0][0]):
		return float(table[0][1])
	for i: int in range(1, table.size()):
		if x <= float(table[i][0]):
			var a: Array = table[i - 1]
			var b: Array = table[i]
			return lerpf(float(a[1]), float(b[1]), (x - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001))
	return float(table[-1][1])


## One car, one frame. i: throttle -1..1, steer -1..1, boost, jump (held) as booleans.
func step_car(k, i: Dictionary) -> void:
	k.did = {}
	if k.demo_f > 0:
		return
	k.stun_f = maxi(k.stun_f - 1, 0)
	k.land_f = maxi(k.land_f - 1, 0)
	k.psy_cool = maxi(k.psy_cool - 1, 0)
	var stunned: bool = k.stun_f > 0
	var th: float = 0.0 if stunned else clampf(float(i.get("throttle", 0.0)), -1.0, 1.0)
	var st: float = 0.0 if stunned else clampf(float(i.get("steer", 0.0)), -1.0, 1.0)
	var want_boost: bool = bool(i.get("boost", false)) and not stunned and bool(abil["boost"])
	var jump: bool = bool(i.get("jump", false)) and not stunned and bool(abil["jump"])
	var jump_new: bool = jump and not k.jump_was
	k.jump_was = bool(i.get("jump", false))
	k.boosting = want_boost and k.boost > 0.0
	if k.boosting:
		k.boost = maxf(k.boost - float(car_c["burn"]) * DT, 0.0)
		k.did["boost"] = true
	var g: float = jmp["gravity"]
	if k.on_ground:
		_ground(k, th, st)
		if jump_new:
			k.on_ground = false
			k.vel += Vector3.UP * float(jmp["impulse"])
			k.air_f = 0
			k.hold_f = 0
			k.holding = true
			k.second_used = false
			k.did["jump"] = true
			events.append({"type": "jump", "car": k.id})
	else:
		k.air_f += 1
		if k.holding and (jump or k.hold_f < 2) and k.hold_f < int(jmp["hold_f"]):
			k.vel.y += float(jmp["hold_accel"]) * DT
			k.hold_f += 1
		elif not jump:
			k.holding = false
		if jump_new and not k.second_used and k.air_f <= int(jmp["window_f"]) and not k.holding:
			k.second_used = true
			var dir := Vector2(st, th)
			if dir.length() > 0.5 and bool(abil["dodge"]):
				dir = dir.normalized()
				k.flip_f = 0
				k.flip_dir = dir
				var world: Vector3 = (k.right() * dir.x + k.fwd() * dir.y).normalized()
				k.flip_world = world
				k.vel += world * float(jmp["dodge"])
				if k.vel.y < 0.0:
					k.vel.y *= float(jmp["fall_keep"])
				k.pitch_rate = 0.0
				k.did["dodge"] = true
				events.append({"type": "dodge", "car": k.id, "dir": [dir.x, dir.y]})
			else:
				k.vel.y += float(jmp["double"])
				k.did["double"] = true
				events.append({"type": "double", "car": k.id})
		_air(k, th, st)
		k.vel.y -= g * DT
	if k.flip_f >= 0:
		k.flip_f += 1
		if k.flip_f > int(jmp["dodge_f"]):
			k.flip_f = -1
	if k.vel.length() > float(car_c["max_speed"]):
		k.vel = k.vel.normalized() * float(car_c["max_speed"])
	k.pos += k.vel * DT
	if not k.on_ground and k.pos.y <= 0.0 and k.vel.y <= 0.0:
		_land(k)
	if k.pos.y < 0.0:
		k.pos.y = 0.0
	k.supersonic = k.vel.length() >= float(car_c["supersonic"])
	_walls(k)


func _ground(k, th: float, st: float) -> void:
	var f: Vector3 = k.fwd()
	var along: float = k.vel.dot(f)
	var side: Vector3 = k.vel - f * along
	side.y = 0.0
	var acc: float = 0.0
	if k.boosting:
		acc = curve(car_c["throttle"], absf(along)) * (1.0 if along >= 0.0 else 0.0) + float(car_c["boost_accel"])
		if along < 0.0:
			acc += float(car_c["brake"])
		k.did["throttle"] = true
	elif absf(th) > 0.01:
		if along * th < 0.0 and absf(along) > 0.1:
			acc = signf(th) * float(car_c["brake"])                     # pressing against the motion brakes
			k.did["brake"] = true
		else:
			var top: float = float(car_c["reverse_max"]) if th < 0.0 else 1e9
			acc = th * curve(car_c["throttle"], absf(along)) if absf(along) < top else 0.0
			k.did["throttle"] = true
	if acc != 0.0:
		along += acc * DT
	else:
		along = move_toward(along, 0.0, float(car_c["coast"]) * DT)   # coasting
	if k.did.has("brake") and along * th > 0.0:
		along = 0.0                                                      # a brake stops, it does not reverse in the same frame
	# the turn: Rocket League's curvature by forward speed (a car cannot turn on the spot)
	if absf(st) > 0.01:
		var kappa: float = curve(car_c["curvature"], absf(along))
		var rate: float = st * kappa * along
		k.yaw = wrapf(k.yaw + rate * DT, -PI, PI)
		k.did["steer"] = true
	side = side.move_toward(Vector3.ZERO, float(car_c["grip"]) * DT)
	k.vel = k.fwd() * along + side
	k.vel.y = 0.0
	k.pitch = move_toward(k.pitch, 0.0, float(air["land_pitch"]) * TAU * DT)
	k.pitch_rate = 0.0
	k.yaw_rate = 0.0


func _air(k, th: float, st: float) -> void:
	if k.flip_f >= 0:
		return                                         # a dodge owns the car until it ends
	var mr: float = float(air["max_rate"])
	if absf(th) > 0.01:
		k.pitch_rate += -th * float(air["pitch_accel"]) * DT
	else:
		k.pitch_rate -= k.pitch_rate * minf(float(air["pitch_damp"]) * DT, 1.0)
	if absf(st) > 0.01:
		k.yaw_rate += st * float(air["yaw_accel"]) * DT
	else:
		k.yaw_rate -= k.yaw_rate * minf(float(air["yaw_damp"]) * DT, 1.0)
	k.pitch_rate = clampf(k.pitch_rate, -mr, mr)
	k.yaw_rate = clampf(k.yaw_rate, -mr, mr)
	k.pitch = clampf(k.pitch + k.pitch_rate * DT, -PI * 0.5, PI * 0.5)
	if absf(k.pitch) >= PI * 0.5 - 0.001:
		k.pitch_rate = 0.0
	k.yaw = wrapf(k.yaw + k.yaw_rate * DT, -PI, PI)
	if k.boosting:
		k.vel += k.nose() * float(car_c["air_boost_accel"]) * DT
	elif absf(th) > 0.01:
		k.vel += k.fwd() * th * float(car_c["air_throttle"]) * DT


func _land(k) -> void:
	k.land_speed = -k.vel.y
	k.on_ground = true
	k.pos.y = 0.0
	k.vel.y = 0.0
	k.air_f = -1
	k.holding = false
	k.flip_f = -1
	k.land_f = int(jmp["land_f"])
	k.did["land"] = true
	events.append({"type": "land", "car": k.id, "speed": k.land_speed})


## The boards: a rounded rectangle; the goal mouths open into the goal boxes.
func _walls(k) -> void:
	var r: float = car_c["radius"]
	var hit: Dictionary = _box(k.pos, k.vel, r, float(car_c["wall_keep"]), true)
	k.pos = hit["pos"]
	k.vel = hit["vel"]
	if float(hit["hit"]) > 3.0:
		events.append({"type": "car_wall", "car": k.id, "speed": hit["hit"]})


## Keeps a sphere of radius r inside the arena and the goal boxes. e: restitution against the walls.
func _box(p: Vector3, v: Vector3, r: float, e: float, car: bool) -> Dictionary:
	var hx: float = arena["hx"]
	var hz: float = arena["hz"]
	var cr: float = arena["cr"]
	var gh: float = arena["goal_half"]
	var gz: float = arena["goal_h"]
	var depth: float = arena["goal_depth"]
	var hit: float = 0.0
	if absf(p.z) > hz:
		# inside a goal box: its side walls, roof and back
		var n := Vector3.ZERO
		if absf(p.x) > gh - r:
			n = Vector3(signf(p.x), 0, 0)
			p.x = n.x * (gh - r)
			hit = maxf(hit, _reflect(v, n, e))
			v = _bounce(v, n, e)
		if p.y > gz - r:
			n = Vector3.UP
			p.y = gz - r
			hit = maxf(hit, _reflect(v, n, e))
			v = _bounce(v, n, e)
		if absf(p.z) > hz + depth - r:
			n = Vector3(0, 0, signf(p.z))
			p.z = n.z * (hz + depth - r)
			hit = maxf(hit, _reflect(v, n, e))
			v = _bounce(v, n, e)
		return {"pos": p, "vel": v, "hit": hit}
	if absf(p.x) > hx - cr and absf(p.z) > hz - cr:
		var c := Vector3(signf(p.x) * (hx - cr), p.y, signf(p.z) * (hz - cr))
		var o: Vector3 = p - c
		o.y = 0.0
		if o.length() > cr - r:
			var n: Vector3 = o.normalized()
			p = Vector3(c.x, p.y, c.z) + n * (cr - r)
			hit = maxf(hit, _reflect(v, n, e))
			v = _bounce(v, n, e)
	else:
		if absf(p.x) > hx - r:
			var n := Vector3(signf(p.x), 0, 0)
			p.x = n.x * (hx - r)
			hit = maxf(hit, _reflect(v, n, e))
			v = _bounce(v, n, e)
		if absf(p.z) > hz - r and not (absf(p.x) < gh and p.y < gz):
			var n := Vector3(0, 0, signf(p.z))
			p.z = n.z * (hz - r)
			hit = maxf(hit, _reflect(v, n, e))
			v = _bounce(v, n, e)
	# the posts and the crossbar as round bars
	for s: float in [-1.0, 1.0]:
		for x: float in [-gh, gh]:
			var q := Vector3(x, clampf(p.y, 0.0, gz), s * hz)
			var res: Dictionary = _bar(p, v, r, q, e)
			p = res["pos"]
			v = res["vel"]
			hit = maxf(hit, float(res["hit"]))
		var qb := Vector3(clampf(p.x, -gh, gh), gz, s * hz)
		var rb: Dictionary = _bar(p, v, r, qb, e)
		p = rb["pos"]
		v = rb["vel"]
		hit = maxf(hit, float(rb["hit"]))
	if not car and p.y > float(arena["ceiling"]) - r:
		p.y = float(arena["ceiling"]) - r
		hit = maxf(hit, _reflect(v, Vector3.UP, e))
		v = _bounce(v, Vector3.UP, e)
	return {"pos": p, "vel": v, "hit": hit}


func _bar(p: Vector3, v: Vector3, r: float, q: Vector3, e: float) -> Dictionary:
	var d: Vector3 = p - q
	var pr: float = arena["post_r"]
	var dist: float = d.length()
	if dist >= r + pr or dist < 0.0001:
		return {"pos": p, "vel": v, "hit": 0.0}
	var n: Vector3 = -d / dist                   # from the ball towards the bar
	p = q - n * (r + pr)
	var h: float = _reflect(v, n, e)
	return {"pos": p, "vel": _bounce(v, n, e), "hit": h}


static func _reflect(v: Vector3, n: Vector3, _e: float) -> float:
	return maxf(v.dot(n), 0.0)


static func _bounce(v: Vector3, n: Vector3, e: float) -> Vector3:
	var into: float = v.dot(n)
	if into <= 0.0:
		return v
	return v - n * into * (1.0 + e)


## The ball, one frame: gravity, air drag, the deck, the arena, the goals.
func step_ball(b: Dictionary) -> void:
	var r: float = ball_c["r"]
	var v: Vector3 = b["vel"]
	var p: Vector3 = b["pos"]
	v.y -= float(jmp["gravity"]) * DT
	v *= 1.0 - float(ball_c["drag"]) * DT
	if v.length() > float(ball_c["max_speed"]):
		v = v.normalized() * float(ball_c["max_speed"])
	p += v * DT
	var ground: float = 0.0
	if p.y < r:
		p.y = r
		if v.y < 0.0:
			ground = -v.y
			v.y = -v.y * float(ball_c["e"])
			if v.y < 0.4:
				v.y = 0.0                       # it rolls
			var flat := Vector3(v.x, 0, v.z)
			if ground > 1.0:
				flat = flat.move_toward(Vector3.ZERO, ground * float(ball_c["slip"]))
			v.x = flat.x
			v.z = flat.z
	var hit: Dictionary = _box(p, v, r, float(arena["e"]), false)
	b["pos"] = hit["pos"]
	b["vel"] = hit["vel"]
	b["wall_hit"] = maxf(float(hit["hit"]), ground)


## The car's hitbox (an oriented box) against the ball. Two impulses, as Rocket League: the bodies' own (inelastic,
## by mass), then the Psyonix push along a flattened normal that scales with the relative speed. Returns the touch.
func car_ball(k, b: Dictionary, frame: int) -> Dictionary:
	if not k.alive():
		return {}
	var r: float = ball_c["r"]
	var bs: Basis = k.basis()
	var centre: Vector3 = k.pos + bs * (car_c["hit_offset"] as Vector3)
	var local: Vector3 = bs.inverse() * ((b["pos"] as Vector3) - centre)
	var half: Vector3 = car_c["half"]
	var closest := Vector3(clampf(local.x, -half.x, half.x), clampf(local.y, -half.y, half.y), clampf(local.z, -half.z, half.z))
	var d: Vector3 = local - closest
	var dist: float = d.length()
	if dist >= r:
		return {}
	var n_local: Vector3
	if dist > 0.0001:
		n_local = d / dist
	else:
		n_local = Vector3(0, 1, 0)
	var n: Vector3 = (bs * n_local).normalized()
	b["pos"] = (b["pos"] as Vector3) + n * (r - dist)
	var vb: Vector3 = b["vel"]
	# a flip's nose sweeps down and on: the point that meets the ball moves faster than the car
	var vc: Vector3 = k.vel
	var tf: Array = jmp["flip_tip_f"]
	if k.flip_f >= int(tf[0]) and k.flip_f <= int(tf[1]):
		vc += k.flip_world * float(jmp["flip_tip"])
	var rel: Vector3 = vb - vc
	var vn: float = rel.dot(n)
	if vn >= 0.0:
		return {}
	var mr: float = ball_c["mass_ratio"]               # ball mass over car mass
	var j: float = -vn / (1.0 + mr)                    # inelastic: the contact speeds along n become equal
	vb += n * j
	k.vel -= n * j * mr
	var psy: float = 0.0
	if k.psy_cool <= 0:
		var dv: float = minf(rel.length(), 4600.0 * M)
		var np: Vector3 = (b["pos"] as Vector3) - centre
		np.y *= float(ball_c["psy_z"])
		var f: Vector3 = k.nose()
		np = (np - float(ball_c["psy_fwd"]) * np.dot(f) * f).normalized()
		psy = dv * curve(ball_c["psy"], dv)
		vb += np * psy
		k.psy_cool = int(ball_c["psy_cool"])
	if vb.length() > float(ball_c["max_speed"]):
		vb = vb.normalized() * float(ball_c["max_speed"])
	b["vel"] = vb
	k.last_touch_f = frame
	k.touches += 1
	return {"car": k.id, "team": k.team, "speed": vb.length(), "rel": -vn, "psy": psy, "flip": k.flip_f >= 0, "air": not k.on_ground}


## Two cars meet: same team, a soft push apart; rivals, a bump (the faster nose throws the other) or, at supersonic
## speed with the nose into it, a demolition. Returns the event or {}.
func car_car(a, b) -> Dictionary:
	if not a.alive() or not b.alive():
		return {}
	var gap: Vector3 = b.pos - a.pos
	if absf(gap.y) > float(car_c["half"].y) * 2.0 + 0.2:
		return {}
	gap.y = 0.0
	var dist: float = gap.length()
	var reach: float = float(car_c["radius"]) * 2.0
	if dist >= reach:
		return {}
	var n: Vector3 = gap / dist if dist > 0.0001 else a.fwd()
	var push: Vector3 = n * (reach - dist) * 0.5
	a.pos -= push
	b.pos += push
	var closing: float = (a.vel - b.vel).dot(n)
	if closing <= 0.0:
		return {}
	if a.team == b.team or not bool(abil["bump"]):
		var j: float = closing * (1.0 + float(bump["mate_e"])) * 0.5
		a.vel -= n * j
		b.vel += n * j
		return {}
	# who hits whom: the car whose own speed drives into the other
	var att = a if a.vel.dot(n) >= -b.vel.dot(n) else b
	var vic = b if att == a else a
	var to: Vector3 = n if att == a else -n
	if closing < float(bump["min_closing"]):
		var j2: float = closing * (1.0 + float(bump["mate_e"])) * 0.5
		a.vel -= n * j2
		b.vel += n * j2
		return {}
	if att.supersonic and att.fwd().dot(to) >= float(bump["cone"]) and bool(abil["demo"]):
		vic.demo_f = int(cfg["match"]["demo_respawn_f"])
		vic.vel = Vector3.ZERO
		return {"type": "demo", "attacker": att.id, "victim": vic.id, "closing": closing}
	vic.vel += to * closing * float(bump["push"]) + Vector3.UP * float(bump["lift"])
	if vic.on_ground:
		vic.on_ground = false
		vic.air_f = 0
		vic.second_used = true
		vic.holding = false
		vic.pos.y = maxf(vic.pos.y, 0.01)
	vic.stun_f = int(bump["stun_f"])
	att.vel *= float(bump["keep"])
	return {"type": "bump", "attacker": att.id, "victim": vic.id, "closing": closing}
