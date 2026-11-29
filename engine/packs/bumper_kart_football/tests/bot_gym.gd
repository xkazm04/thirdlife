extends Node
## Step 1, the gym: the player's kart alone (t_gym), the game's camera, the keys pressed as drills. Each drill
## re-stages the kart at rest. Measured, not read from code: the frames from a key to the first drawn answer, and the
## tempo rows against Rocket League's own numbers (PROOF-G-kart.md, 0a), every distance in RL units drawn at 1.6 cm
## per uu. The visual tests (support/eye.gd) run on every frame. ok: every key answers within 3 frames, every row
## within 10 %, the eye found nothing.

const Eye := preload("support/eye.gd")
const UU := 0.016
var ctx
var eye
var drills: Array = []
var at: int = 0                     # the drill running
var start: int = -1                 # its first frame (the frame its keys go down)
var log: Array = []                 # this drill's rows: [frame, x, y, z, speed, yaw, visual origin, visual basis, driver rot]
var rows: Array = []                # {name, ours, ref, unit, ok}
var answers: Dictionary = {}        # key -> frames to the first drawn answer
var done: bool = false


func _bot_setup(c) -> void:
	ctx = c
	eye = Eye.new()
	eye.setup(c)
	# [name, frames, [[from, to, action], ...]] frames relative to the drill's start
	drills = [
		["throttle", 260, [[0, 260, "forward"]]],
		["boost", 200, [[0, 200, "forward"], [0, 200, "boost"]]],
		["boost_alone", 30, [[0, 30, "boost"]]],
		["coast", 320, [[0, 200, "forward"]]],
		["brake", 260, [[0, 200, "forward"], [200, 260, "back"]]],
		["turn", 330, [[0, 330, "forward"], [130, 330, "right"]]],
		["steer_still", 20, [[0, 20, "left"]]],
		["jump", 120, [[0, 20, "jump"]]],
		["jump_tap", 90, [[0, 1, "jump"]]],
		["double", 130, [[0, 12, "jump"], [22, 27, "jump"]]],
		["dodge", 220, [[0, 220, "forward"], [150, 153, "jump"], [156, 160, "jump"]]],
		["reverse", 150, [[0, 150, "back"]]],
	]


func _bot_tick(frame: int) -> void:
	if done:
		return
	var s: Dictionary = ctx.pack_state()
	if s.is_empty():
		return
	if start < 0:
		ctx.input.tap(&"t_gym")
		eye.last.clear()                # the re-staging is a cut, not a pop
		start = frame + 4
		log.clear()
		return
	if frame >= start:
		eye.tick(s)
	var d: Array = drills[at]
	var t: int = frame - start
	for k: Array in d[2]:
		if t >= int(k[0]) and t < int(k[1]):
			ctx.input.press(StringName(k[2]))
		elif t == int(k[1]):
			ctx.input.release(StringName(k[2]))
	var me: Dictionary = s["cars"][0]
	var v: Node3D = ctx.root.find_child("Kart_p1", true, false)
	var dr: Node3D = v.find_child("Driver", true, false)
	log.append([t, float(me["x"]), float(me["y"]), float(me["z"]), Vector3(me["vx"], me["vy"], me["vz"]).length(), float(me["yaw"]),
		v.global_position, v.global_basis, dr.rotation, float(me["vx"]), float(me["vz"])])
	if t >= int(d[1]):
		_score(str(d[0]))
		ctx.input.release_all()
		at += 1
		start = -1
		if at >= drills.size():
			done = true


## The first frame at or after `from` on which the drawn kart (place, turn or the driver) differs from frame from-1.
func _answer(from: int) -> int:
	var base: Array = []
	for r: Array in log:
		if int(r[0]) == from - 1:
			base = r
	if base.is_empty():
		return 99
	for r: Array in log:
		if int(r[0]) < from:
			continue
		var moved: bool = (r[6] as Vector3).distance_to(base[6]) > 0.01
		var turned: bool = (r[7] as Basis).get_rotation_quaternion().angle_to((base[7] as Basis).get_rotation_quaternion()) > 0.005
		var hands: bool = (r[8] as Vector3).distance_to(base[8]) > 0.005
		if moved or turned or hands:
			return int(r[0]) - from + 1
	return 99


func _row(name: String, ours: float, ref: float, unit: String, tol: float = 0.1) -> void:
	var ok: bool = absf(ours - ref) <= absf(ref) * tol
	rows.append({"name": name, "ours": snappedf(ours, 0.001), "ref": snappedf(ref, 0.001), "unit": unit, "ok": ok})


func _dist_time(metres: float) -> float:
	var p0 := Vector2(log[0][1], log[0][3])
	for r: Array in log:
		if Vector2(r[1], r[3]).distance_to(p0) >= metres:
			return int(r[0]) / 60.0
	return 99.0


func _at(t: int) -> Array:
	for r: Array in log:
		if int(r[0]) == t:
			return r
	return log[-1]


func _score(name: String) -> void:
	match name:
		"throttle":
			answers["W"] = _answer(0)
			_row("throttle: 1000 uu (16 m) from rest", _dist_time(1000 * UU), 1.38, "s")
			_row("throttle: 2000 uu (32 m) from rest", _dist_time(2000 * UU), 2.15, "s")
			_row("throttle: 4000 uu (64 m) from rest", _dist_time(4000 * UU), 3.57, "s")
			_row("throttle top speed", _at(250)[4] / UU, 1410, "uu/s")
		"boost":
			answers["SHIFT+W"] = _answer(0)
			_row("boost: 1000 uu from rest", _dist_time(1000 * UU), 1.03, "s")
			_row("boost: 2000 uu from rest", _dist_time(2000 * UU), 1.56, "s")
			_row("boost: 4000 uu from rest", _dist_time(4000 * UU), 2.43, "s")
		"boost_alone":
			answers["SHIFT"] = _answer(0)
		"coast":
			var v0: float = _at(200)[4]
			var v1: float = _at(260)[4]
			_row("coast deceleration (W let go)", (v0 - v1) / UU, 525, "uu/s^2")
		"brake":
			answers["S (braking)"] = _answer(200)
			var v0b: float = _at(199)[4]
			var stop: int = 999
			for r: Array in log:
				if int(r[0]) >= 200 and float(r[4]) < 0.05:
					stop = int(r[0]) - 200
					break
			_row("brake from %.0f uu/s to rest" % (v0b / UU), stop / 60.0, (v0b / UU) / 3500.0, "s", 0.12)
		"turn":
			answers["D (moving)"] = _answer(130)
			var y0: float = _at(250)[5]
			var y1: float = _at(310)[5]
			var rate: float = absf(wrapf(y1 - y0, -PI, PI))
			var v: float = _at(280)[4]
			var kappa: float = 0.0043 - 1.95e-6 * (v / UU)           # RLBot wiki curvature at that speed (1000..1500 uu/s band)
			_row("turn radius at %.0f uu/s" % (v / UU), (v / rate) / UU, 1.0 / kappa, "uu")
			_row("180 degrees at %.0f uu/s" % (v / UU), PI / rate, PI / (kappa * v / UU), "s")
		"steer_still":
			answers["A (at rest)"] = _answer(0)
		"jump":
			answers["SPACE"] = _answer(0)
			var peak: float = 0.0
			var up_f: int = 0
			for r: Array in log:
				if float(r[2]) > peak:
					peak = float(r[2])
					up_f = int(r[0])
			_row("full jump: height", peak / UU, 233.0, "uu")
			_row("full jump: time to the top", up_f / 60.0, 0.90, "s")
		"jump_tap":
			var pk: float = 0.0
			for r: Array in log:
				pk = maxf(pk, float(r[2]))
			_row("tapped jump: height (RL: 3 ticks of hold at least)", pk / UU, 83.0, "uu")
		"double":
			var pk2: float = 0.0
			for r: Array in log:
				pk2 = maxf(pk2, float(r[2]))
			rows.append({"name": "double jump: height (no RL figure: higher than the full jump)", "ours": snappedf(pk2 / UU, 0.1), "ref": 233.0,
				"unit": "uu", "ok": pk2 / UU > 260.0})
		"dodge":
			answers["SPACE again + W (flip)"] = _answer(156)
			var vb := Vector2(_at(155)[9], _at(155)[10]).length()
			var va := Vector2(_at(162)[9], _at(162)[10]).length()
			_row("forward flip: speed gained", (va - vb) / UU, 500.0, "uu/s", 0.15)
		"reverse":
			_row("reverse top speed", _at(149)[4] / UU, 1410, "uu/s")


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var slow: Array = []
	for k: String in answers:
		if int(answers[k]) > 3:
			slow.append("%s %d f" % [k, answers[k]])
	var bad: Array = []
	for r: Dictionary in rows:
		if not r["ok"]:
			bad.append("%s: %s against %s %s" % [r["name"], r["ours"], r["ref"], r["unit"]])
	var e: Dictionary = eye.result()
	var ok: bool = slow.is_empty() and bad.is_empty() and bool(e["ok"])
	return {"ok": ok, "summary": "keys %d (late: %s), rows %d (off: %s), eye %s over %d kart-frames" % [answers.size(), ", ".join(slow),
		rows.size(), "; ".join(bad), "ok" if e["ok"] else ", ".join(e["fails"]), e["checked"]],
		"answers": answers, "rows": rows, "eye": e}
