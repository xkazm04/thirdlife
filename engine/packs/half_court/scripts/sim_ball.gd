extends "sim_base.gd"
## Half-court 3 v 3, the simulation's ball: the carry and the dribble, the pass, the shot and its odds, the block, the rim,
## the loose ball and the rebound, the dead ball and the inbound.

# ------------------------------------------------------------------------------------------------ the ball
func _give(id: String, how: String) -> void:
	_gain(by_id[id], how)


func _gain(p: P, how: String) -> void:
	var was := side
	owner = p.id
	ball_state = "held"
	flight = {}
	last_touch = p.team
	if was != p.team or how in ["start", "inbound"]:
		side = p.team
		cleared = how == "start" or hoop_dist(p.pos) > float(tune["court"]["arc"])
		shot_clock = int(float(tune["rules"]["shot_clock_s"]) * 60.0)
		emit("possession", p.id, "", {"how": how})
	elif how in ["rebound"]:
		shot_clock = int(float(tune["rules"]["shot_clock_s"]) * 60.0)
	emit("pickup", p.id, "", {"how": how})


func _loose(v: Vector3, touch: String) -> void:
	owner = ""
	ball_state = "loose"
	ball_vel = v
	flight = {}
	last_touch = touch


func hand_pos(p: P) -> Vector3:
	var f := face_dir(p)
	var right := Vector2(-f.y, f.x)
	# the dribbling hand is the right one, a little ahead: seen from behind as well as from the front
	var at := p.pos + f * 0.18 + right * 0.4
	return Vector3(at.x, 0.0, at.y)


func _ball_follow() -> void:
	var c := carrier()
	if c == null:
		return
	var at := hand_pos(c)
	var sc := float(tune["body"]["scale"])
	match c.act:
		"gather", "fake", "dunk_gather", "crouch":
			at.y = 1.35 * sc + c.y
			at = Vector3(c.pos.x, at.y, c.pos.y) + Vector3(face_dir(c).x, 0, face_dir(c).y) * 0.25
		"air_shot", "layup":
			at = Vector3(c.pos.x, float(tune["shoot"]["release_h"]) * sc + c.y, c.pos.y) + Vector3(face_dir(c).x, 0, face_dir(c).y) * 0.2
		"dunk":
			at = Vector3(c.pos.x, 2.2 * sc + c.y, c.pos.y) + Vector3(face_dir(c).x, 0, face_dir(c).y) * 0.3
		"pass":
			at = Vector3(c.pos.x, float(tune["body"]["chest_h"]) * sc, c.pos.y) + Vector3(face_dir(c).x, 0, face_dir(c).y) * 0.35
		_:
			# the dribble: two bounces a second standing, faster running
			var rate := 2.0 + c.vel.length() * 0.12
			dribble = fposmod(dribble + rate * DT, 1.0)
			at.y = 0.14 + 0.85 * absf(cos(PI * dribble))
	ball = at
	ball_vel = Vector3(c.vel.x, 0.0, c.vel.y)


func _throw(p: P, dir: Vector2, to_id: String) -> void:
	var pk: Dictionary = tune["pass"]
	var best: P = by_id.get(to_id, null)
	if best == null or best.team != p.team or best == p:
		best = null
		var score_best := -9.0
		for q in players:
			if q.team != p.team or q == p:
				continue
			var v = (q.pos - p.pos).normalized()
			var s = v.dot(dir.normalized()) if dir.length() > 0.2 else v.dot(face_dir(p)) * 0.3 + _openness(q) * 0.3
			if s > score_best:
				score_best = s
				best = q
	if best == null:
		return
	var from := Vector3(p.pos.x, float(tune["body"]["chest_h"]), p.pos.y) + Vector3(face_dir(p).x, 0, face_dir(p).y) * 0.4
	var dist := Vector2(from.x, from.z).distance_to(best.pos)
	var t := maxf(0.12, dist / float(pk["speed"]))
	var lead := best.pos + best.vel * t * float(pk["lead"])
	var to := Vector3(lead.x, float(tune["body"]["chest_h"]), lead.y)
	_turn_to(p, lead - p.pos, 99.0)
	owner = ""
	ball_state = "pass"
	ball = from
	var T := t
	flight = {"from": from, "v0": (to - from) / T + Vector3(0, 0.5 * G * T, 0) * 0.35, "t": 0.0, "T": T, "by": p.id, "to": best.id, "team": p.team, "tried": {}}
	flight["v0"] = (to - from) / T
	flight["v0"].y += 0.5 * G * T * 0.35
	flight["g"] = G * 0.35
	last_touch = p.team
	p.nopick = frame + 12
	emit("pass", p.id, best.id)


func shot_odds(p: P, timing: String) -> float:
	var s: Dictionary = tune["shoot"]
	var d := hoop_dist(p.pos)
	var odds := float(s["odds_close"] if d < float(s["close_d"]) else (s["odds_mid"] if d < float(s["mid_d"]) else (s["odds_arc"] if d <= float(tune["court"]["arc"]) else s["odds_two"])))
	odds *= float(s[timing + "_mult"])
	var c := contest(p)
	if c["near"] < float(s["contest_tight"]):
		odds *= float(s["tight_mult"])
	elif c["near"] < float(s["contest_near"]):
		odds *= float(s["near_mult"])
	if c["air"]:
		odds *= float(s["air_mult"])
	if p.turbo:
		odds *= float(tune["turbo"]["shot_mult"])
	# a bot's aim is its level's (a rookie's hand is looser); the person's shot is his own
	if p.id != "you":
		odds *= float(level_t(p.team).get("aim", 1.0))
	return minf(odds, float(s["cap"]))


func _release(p: P, layup: bool) -> void:
	var s: Dictionary = tune["shoot"]
	var d := hoop_dist(p.pos)
	var timing := "good"
	var odds := 0.0
	if layup:
		timing = "layup"
		odds = float(tune["layup"]["odds"])
		var c := contest(p)
		if c["near"] < float(s["contest_tight"]):
			odds *= float(s["near_mult"])
		if c["air"]:
			odds *= float(s["air_mult"])
	else:
		var err := absi(p.af - int(s["apex_f"]))
		timing = "perfect" if err <= int(s["perfect"]) else ("good" if err <= int(s["good"]) else "poor")
		odds = shot_odds(p, timing)
	var pts := 2 if d > float(tune["court"]["arc"]) else 1
	var make := rng.randf() < odds
	var h := hoop()
	var back := Vector2(p.pos.x - h.x, p.pos.y - h.z).normalized()
	var target := h + Vector3(0, 0.05, 0)
	var cause := ""
	if not make:
		var r := rng.randf()
		cause = "front" if r < 0.4 else ("back" if r < 0.75 else "side")
		var rim := float(tune["court"]["rim_r"])
		if cause == "front":
			target = h + Vector3(back.x, 0, back.y) * rim
		elif cause == "back":
			target = h - Vector3(back.x, 0, back.y) * rim
		else:
			var side_v := Vector2(-back.y, back.x) * (1.0 if rng.randf() < 0.5 else -1.0)
			target = h + Vector3(side_v.x, 0, side_v.y) * rim
	var sc := float(tune["body"]["scale"])
	var from := Vector3(p.pos.x, float(s["release_h"]) * sc + p.y, p.pos.y) + Vector3(face_dir(p).x, 0, face_dir(p).y) * 0.2
	var T := float(s["flight_base"]) + float(s["flight_per_m"]) * d
	if layup:
		T = 0.45
	owner = ""
	ball_state = "shot"
	ball = from
	flight = {"from": from, "v0": (target - from) / T + Vector3(0, 0.5 * G * T, 0), "t": 0.0, "T": T, "g": G, "by": p.id, "team": p.team,
		"make": make, "cause": cause, "pts": pts, "timing": timing, "odds": snappedf(odds, 0.001), "dist": snappedf(d, 0.01), "cleared": cleared}
	last_touch = p.team
	p.nopick = frame + 20
	emit("shot", p.id, "", {"timing": timing, "make": make, "pts": pts, "dist": snappedf(d, 0.01), "odds": snappedf(odds, 0.001)})
	# a hand already up and in reach at the release: the block happens now
	_block_check(true)


func _slam(p: P) -> void:
	var h := hoop()
	var pts := 2 if Vector2(p.data["dunk_from"]).distance_to(hoop2()) > float(tune["court"]["arc"]) else 1
	# a defender in the air at the rim stops it (the rejection)
	for o in players:
		if o.team != p.team and o.y > 0.35 and o.pos.distance_to(p.pos) < float(tune["block"]["reach_xz"]) + 0.2:
			_blocked(o, p, true)
			return
	var make := rng.randf() < float(tune["dunk"]["odds"])
	owner = ""
	ball_state = "shot"
	ball = h + Vector3(0, 0.25, 0)
	flight = {"from": ball, "v0": Vector3(0, -2.0, 0), "t": 0.0, "T": 0.1, "g": G, "by": p.id, "team": p.team, "make": make, "cause": "" if make else "front",
		"pts": pts, "timing": "dunk", "odds": float(tune["dunk"]["odds"]), "dist": 0.0, "cleared": cleared, "dunk": true}
	last_touch = p.team
	p.nopick = frame + 30
	emit("shot", p.id, "", {"timing": "dunk", "make": make, "pts": pts, "dist": 0.0, "odds": float(tune["dunk"]["odds"])})
	emit("dunk", p.id)


func _block_check(at_release: bool) -> void:
	if ball_state != "shot" or flight.get("dunk", false):
		return
	var b: Dictionary = tune["block"]
	if int(flight["t"] * 60.0) > int(b["window_f"]):
		return
	var shooter: P = by_id[flight["by"]]
	var sc := float(tune["body"]["scale"])
	for o in players:
		if o.team == shooter.team or o.y < 0.15:
			continue
		var top = float(tune["body"]["hand_h"]) * sc + o.y
		var dxz := Vector2(ball.x, ball.z).distance_to(o.pos)
		# the hand must be up at the ball: its top at or over it, and not so far over that the ball passes under
		if dxz <= float(b["reach_xz"]) and top >= ball.y - float(b["under"]) and top <= ball.y + float(b["reach_h"]):
			# a hand in the shooter's face swats it; from a step off it gets a fingertip at best: the chance falls from 1 at
			# block.sure_m to 0 at block.none_m from the shooter, drawn once per shot and defender
			var tried: Dictionary = flight.get("tried_block", {})
			if tried.has(o.id):
				continue
			tried[o.id] = true
			flight["tried_block"] = tried
			var gap: float = o.pos.distance_to(shooter.pos)
			var chance := clampf((float(b["none_m"]) - gap) / (float(b["none_m"]) - float(b["sure_m"])), 0.0, 1.0)
			if chance >= 1.0 or rng.randf() < chance:
				_blocked(o, shooter, false)
				return


func _blocked(o: P, shooter: P, dunk: bool) -> void:
	var b: Dictionary = tune["block"]
	var away := (shooter.pos - o.pos)
	away = away.normalized() if away.length() > 0.01 else Vector2(0, 1)
	away = (away + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))).normalized()
	ball = Vector3(ball.x, maxf(ball.y, 2.4), ball.z)
	_loose(Vector3(away.x * float(b["ball_speed"]), float(b["ball_up"]), away.y * float(b["ball_speed"])), o.team)
	_hitstop(o, shooter, int(b["stop_f"]))
	emit("block", o.id, shooter.id, {"dunk": dunk})
	if dunk:
		shooter.y = minf(shooter.y, 1.0)
		_to_act(shooter, "jump")
		shooter.vy = 0.0


func _ball_step() -> void:
	match ball_state:
		"held":
			_ball_follow()
		"pass":
			_pass_step()
		"shot":
			_shot_step()
		"loose":
			_loose_step()
		"dead":
			_dead_step()


func _flight_pos(t: float) -> Vector3:
	var v0: Vector3 = flight["v0"]
	var from: Vector3 = flight["from"]
	return from + v0 * t - Vector3(0, 0.5 * float(flight["g"]) * t * t, 0)


func _pass_step() -> void:
	flight["t"] = float(flight["t"]) + DT
	var t: float = flight["t"]
	ball = _flight_pos(t)
	var pk: Dictionary = tune["pass"]
	var sc := float(tune["body"]["scale"])
	# a hand in the lane: inside steal_r it is taken, inside tip_r a coin decides (once per defender per pass)
	for o in players:
		if o.team == flight["team"] or o.act in ["down", "getup"]:
			continue
		var top = float(tune["body"]["hand_h"]) * sc + o.y
		if ball.y > top + 0.2:
			continue
		var d := Vector2(ball.x, ball.z).distance_to(o.pos)
		if d < float(pk["steal_r"]):
			emit("intercept", o.id, flight["by"])
			_gain(o, "intercept")
			return
		if d < float(pk["tip_r"]) and not flight["tried"].has(o.id):
			flight["tried"][o.id] = true
			if rng.randf() < float(pk["tip_chance"]) * (1.0 if level_t(o.team)["steal_rate"] > 0.3 else 0.6):
				emit("tip", o.id, flight["by"])
				_loose(Vector3((ball.x - o.pos.x) * 3.0, 1.5, (ball.z - o.pos.y) * 3.0), o.team)
				return
	var to: P = by_id[flight["to"]]
	if Vector2(ball.x, ball.z).distance_to(to.pos) < float(pk["pick_r"]) and to.act not in ["down", "getup"]:
		var by: String = flight["by"]
		_gain(to, "pass")
		to.data["caught"] = frame
		emit("catch", to.id, by)
		if hoop_dist(to.pos) > float(tune["court"]["arc"]):
			cleared = true
		return
	if t >= float(flight["T"]) + 0.25:
		var v0: Vector3 = flight["v0"]
		_loose(Vector3(v0.x * 0.6, v0.y - float(flight["g"]) * t, v0.z * 0.6), flight["team"])


func _shot_step() -> void:
	flight["t"] = float(flight["t"]) + DT
	var t: float = flight["t"]
	ball = _flight_pos(t)
	_block_check(false)
	if ball_state != "shot":
		return
	if t < float(flight["T"]):
		return
	var h := hoop()
	var team: String = flight["team"]
	var rb: Dictionary = tune["rebound"]
	if flight["make"]:
		var pts: int = int(flight["pts"])
		score[team] += pts
		emit("make", flight["by"], "", {"pts": pts, "timing": flight["timing"], "dunk": flight.get("dunk", false)})
		ball = h + Vector3(0, -0.3, 0)
		_loose(Vector3(0, -1.5, 0), team)
		# the scoring side may not touch it; the other side inbounds from under the rim
		dead_f = int(tune["rules"]["dead_f"])
		dead_to = other(team) if drill == "" else team
		dead_from = h + Vector3(0, -1.6, 0.4)
		ball_state = "dead"
		if score[team] >= int(tune["rules"]["to"]) and drill == "":
			_finish(team, "score")
		return
	emit("miss", flight["by"], "", {"cause": flight["cause"], "timing": flight["timing"]})
	emit("rim", flight["by"])
	var out := Vector2(ball.x - h.x, ball.z - h.z)
	out = out.normalized() if out.length() > 0.01 else Vector2(0, 1)
	var ang := deg_to_rad(rng.randf_range(-float(rb["rim_side"]), float(rb["rim_side"])))
	out = out.rotated(ang)
	if flight["cause"] == "back":
		out = -out if rng.randf() < 0.3 else out
	var sp := rng.randf_range(float(rb["rim_out"][0]), float(rb["rim_out"][1]))
	var up := rng.randf_range(float(rb["rim_up"][0]), float(rb["rim_up"][1]))
	ball = Vector3(ball.x, h.y + 0.08, ball.z)
	_loose(Vector3(out.x * sp, up, out.y * sp), team)
	# a rim touch: the shot clock starts again for whoever gets the ball
	shot_clock = int(float(tune["rules"]["shot_clock_s"]) * 60.0)
	flight = {"rim": true}


func _loose_step() -> void:
	var rb: Dictionary = tune["rebound"]
	ball_vel.y -= G * DT
	ball += ball_vel * DT
	if ball.y < 0.12:
		ball.y = 0.12
		if ball_vel.y < -0.6:
			ball_vel.y = -ball_vel.y * float(rb["bounce"])
		else:
			ball_vel.y = 0.0
			var hv := Vector2(ball_vel.x, ball_vel.z).move_toward(Vector2.ZERO, float(rb["roll_decel"]) * DT)
			ball_vel.x = hv.x
			ball_vel.z = hv.y
	# the backboard and the fence send it back
	var c: Dictionary = tune["court"]
	var fence := float(c["fence"])
	if absf(ball.x) > float(c["half_w"]) + fence:
		ball.x = signf(ball.x) * (float(c["half_w"]) + fence)
		ball_vel.x = -ball_vel.x * 0.5
	if ball.z < -1.5:
		ball.z = -1.5
		ball_vel.z = -ball_vel.z * 0.5
	if ball.z > float(c["depth"]) + fence:
		ball.z = float(c["depth"]) + fence
		ball_vel.z = -ball_vel.z * 0.5
	# out of bounds: the side that did not touch it last inbounds from the top
	if absf(ball.x) > float(c["half_w"]) + 0.15 or ball.z > float(c["depth"]) + 0.15 or ball.z < -0.15:
		if ball.y < 1.0:
			var top: Array = c["top"]
			emit("out", "", "", {"touch": last_touch})
			dead_f = int(tune["rules"]["dead_f"])
			dead_to = other(last_touch) if last_touch != "" else other(side)
			dead_from = Vector3(clampf(ball.x, -float(c["half_w"]), float(c["half_w"])), 1.0, clampf(ball.z, 0.0, float(c["depth"])))
			ball_state = "dead"
			return
	# the pick-up: on the floor in reach, or caught in the air by a jumper
	var sc := float(tune["body"]["scale"])
	var best: P = null
	var best_d := 99.0
	for p in players:
		if frame < p.nopick or p.act in ["down", "getup", "dunk", "dunk_gather"]:
			continue
		var d := Vector2(ball.x, ball.z).distance_to(p.pos)
		var ok := false
		if ball.y < float(rb["floor_h"]) + p.y and d < float(rb["pick_xz"]):
			ok = true
		var top = float(tune["body"]["hand_h"]) * sc + p.y
		if p.y > 0.1 and d < float(rb["reach_xz"]) and ball.y <= top + 0.1 and ball.y >= top - float(rb["reach_h"]) - 0.6:
			ok = true
		if ok and d < best_d:
			best_d = d
			best = p
	if best != null:
		var was_rim: bool = flight.get("rim", false)
		emit("rebound" if was_rim else "loose_pick", best.id, "", {"off": best.team == side})
		_gain(best, "rebound" if was_rim else "loose")


func _dead_step() -> void:
	# the ball drops through the net and lies under the rim, then the other side inbounds it
	ball_vel.y -= G * DT
	ball += ball_vel * DT
	if ball.y < 0.12:
		ball.y = 0.12
		ball_vel = Vector3(ball_vel.x * 0.5, -ball_vel.y * 0.4 if ball_vel.y < -1.0 else 0.0, ball_vel.z * 0.5)
	dead_f -= 1
	if dead_f > 0 or over:
		return
	# the inbound: a pass from under the rim (or the line) to the receiving side's man nearest it; no hand intercepts it
	var best: P = null
	# the person inbounds his side's ball when he stands (NBA Jam: the player gets it first, every possession)
	var you: P = by_id["you"]
	if you.team == dead_to and players.has(you) and you.act not in ["down", "getup"]:
		best = you
	for p in players:
		if best == you and best != null:
			break
		if p.team == dead_to and p.act not in ["down", "getup"] and (best == null or Vector2(dead_from.x, dead_from.z).distance_to(p.pos) < Vector2(dead_from.x, dead_from.z).distance_to(best.pos)):
			best = p
	if best == null:
		dead_f = 1
		return
	ball = Vector3(dead_from.x, 1.0, dead_from.z)
	_gain(best, "inbound")
	emit("inbound", best.id)
