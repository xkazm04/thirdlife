extends Node
## Step 2, the ball: staged scenes (data/scenes.json, the t_scene_<name> hooks), each with its expected result from
## Rocket League's law (PROOF-G-kart.md, step 2). The eye (support/eye.gd) runs on every frame.

const Eye := preload("support/eye.gd")
const UU := 0.016
var ctx
var eye
# [scene, frames, keys [[from, to, action]]]
var plan: Array = [
	["drive_in", 150, [[0, 150, "forward"]]],
	["boost_in", 150, [[0, 150, "forward"], [0, 150, "boost"]]],
	["flip_in", 80, [[0, 80, "forward"], [3, 6, "jump"], [9, 13, "jump"]]],
	["pop", 90, [[0, 90, "forward"], [14, 30, "jump"]]],
	["roll_at", 120, []],
	["wall", 180, []],
	["drop", 240, []],
	["shot", 240, [[0, 240, "forward"]]],
	["bar", 120, []],
	["carry", 90, [[0, 90, "forward"]]],
]
var at: int = 0
var start: int = -1
var log: Array = []
var rows: Array = []
var done: bool = false


func _bot_setup(c) -> void:
	ctx = c
	eye = Eye.new()
	eye.setup(c)


func _bot_tick(frame: int) -> void:
	if done:
		return
	var s: Dictionary = ctx.pack_state()
	if s.is_empty():
		return
	var d: Array = plan[at]
	if start < 0:
		ctx.input.tap(StringName("t_scene_" + str(d[0])))
		eye.last.clear()
		start = frame + 3
		log.clear()
		return
	var t: int = frame - start
	if t >= 0:
		eye.tick(s)
	for k: Array in d[2]:
		if t >= int(k[0]) and t < int(k[1]):
			ctx.input.press(StringName(k[2]))
		elif t == int(k[1]):
			ctx.input.release(StringName(k[2]))
	var me: Dictionary = s["cars"][0]
	var b: Dictionary = s["ball"]
	var touched: bool = false
	var goal: bool = false
	for e: Dictionary in s["events"]:
		if e["type"] == "touch":
			touched = true
		if e["type"] == "goal":
			goal = true
	log.append({"t": t, "car": Vector3(me["x"], me["y"], me["z"]), "cv": Vector3(me["vx"], me["vy"], me["vz"]),
		"ball": Vector3(b["x"], b["y"], b["z"]), "bv": Vector3(b["vx"], b["vy"], b["vz"]), "touch": touched, "goal": goal})
	if t >= int(d[1]) or (goal and str(d[0]) == "shot"):
		_score(str(d[0]))
		ctx.input.release_all()
		at += 1
		start = -1
		if at >= plan.size():
			done = true


func _row(name: String, ours: float, lo: float, hi: float, unit: String, why: String) -> void:
	rows.append({"name": name, "ours": snappedf(ours, 0.001), "expected": [lo, hi], "unit": unit, "ok": ours >= lo and ours <= hi, "why": why})


var trace: Array = []


func _first_touch() -> int:
	for i: int in log.size():
		if log[i]["touch"] and int(log[i]["t"]) >= 0:
			return i
	return -1


func _after(i: int) -> Dictionary:
	return log[mini(i + 2, log.size() - 1)]


func _score(sc: String) -> void:
	var i: int = _first_touch()
	match sc:
		"drive_in", "boost_in":
			if i < 1:
				_row(sc + ": touch", 0, 1, 1, "", "the kart reaches the ball")
				return
			var car_v: float = (log[i - 1]["cv"] as Vector3).length()
			var out: float = (_after(i)["bv"] as Vector3).length()
			_row(sc + ": ball speed / kart speed at the touch (kart %.0f uu/s)" % (car_v / UU), out / car_v, 1.3, 1.65, "x",
				"RL: inelastic at 6:1 mass, then the Psyonix push 0.55-0.65 of the closing speed: about 1.46x")
			var climb: float = (_after(i)["bv"] as Vector3).y
			_row(sc + ": the ball's climb off the nose", climb / out, 0.0, 0.45, "share",
				"the nose meets the ball under its middle: it lifts a little, never straight up")
		"flip_in":
			for r: Dictionary in log:
				if int(r["t"]) >= 0 and int(r["t"]) < 40:
					trace.append([r["t"], snappedf((r["car"] as Vector3).y, 0.01), snappedf((r["car"] as Vector3).z, 0.01), snappedf((r["cv"] as Vector3).length(), 0.1), r["touch"], snappedf((r["bv"] as Vector3).length(), 0.1)])
			if i < 1:
				_row("flip: touch", 0, 1, 1, "", "the flip reaches the ball")
				return
			var car_v2: float = (log[i - 1]["cv"] as Vector3).length()
			var out2: float = (_after(i)["bv"] as Vector3).length()
			_row("flip into the ball: ball speed (kart %.0f uu/s)" % (car_v2 / UU), out2 / UU, 2600, 3600, "uu/s",
				"a flip adds 500 uu/s to the closing speed: the hardest ground shot, about 3000 uu/s [estimate]")
		"pop":
			var up: float = 0.0
			for r: Dictionary in log:
				up = maxf(up, (r["bv"] as Vector3).y)
			_row("a dropping ball met by a jump: its climb", up / UU, 300, 2000, "uu/s", "the jumping kart sends it up")
		"roll_at":
			if i < 1:
				_row("roll_at: touch", 0, 1, 1, "", "the ball reaches the kart")
				return
			var off: Vector3 = _after(i)["bv"]
			var kick: float = (_after(i)["cv"] as Vector3).length()
			_row("a 15 m/s ball into a still kart: its speed off it", off.length() / 15.0, 0.4, 1.0, "x", "the kart weighs six balls; the Psyonix push sends it back and up over the nose")
			_row("... and it goes back, not on", 1.0 if off.z < 0.0 else 0.0, 1, 1, "", "never through the kart")
			_row("the still kart pushed by the ball", kick, 1.0, 3.5, "m/s", "15 m/s x 6/7 / 6 = 2.1 m/s")
		"wall":
			var hit: int = -1
			for j: int in range(1, log.size()):
				if (log[j]["bv"] as Vector3).x < 0.0 and (log[j - 1]["bv"] as Vector3).x > 0.0:
					hit = j
					break
			if hit < 0:
				_row("wall: bounce", 0, 1, 1, "", "the ball meets the boards")
				return
			var before: Vector3 = log[hit - 1]["bv"]
			var after: Vector3 = log[hit]["bv"]
			_row("boards: across kept", -after.x / before.x, 0.55, 0.65, "x", "RL restitution 0.6")
			_row("boards: along kept", after.z / before.z, 0.9, 1.0, "x", "no friction on the glass")
		"drop":
			var peaks: Array = []
			for j: int in range(1, log.size() - 1):
				var y0: float = (log[j - 1]["ball"] as Vector3).y
				var y1: float = (log[j]["ball"] as Vector3).y
				var y2: float = (log[j + 1]["ball"] as Vector3).y
				if y1 > y0 and y1 >= y2 and y1 > 2.0:
					peaks.append(y1 - 1.484)
			if peaks.is_empty():
				_row("drop: a bounce", 0, 1, 1, "", "it bounces")
				return
			_row("drop from 10 m: first bounce height / fall", float(peaks[0]) / (10.0 - 1.484), 0.32, 0.40, "x", "0.6 of the speed is 0.36 of the height")
		"shot":
			var g: bool = false
			for r: Dictionary in log:
				g = g or r["goal"]
			_row("a straight drive from 15 m: a goal", 1.0 if g else 0.0, 1, 1, "", "the ball goes in")
		"bar":
			var maxz: float = 0.0
			for r: Dictionary in log:
				if int(r["t"]) < 0:
					continue
				maxz = maxf(maxz, -(r["ball"] as Vector3).z)
			_row("a ball over the bar: how far it goes past the goal line", maxz - 81.92, -99, 0.0, "m", "the wall above the goal keeps it in")
		"carry":
			var on: int = 0
			for r: Dictionary in log:
				var dx: Vector3 = (r["ball"] as Vector3) - (r["car"] as Vector3)
				if Vector2(dx.x, dx.z).length() < 1.6 and dx.y > 1.5:
					on += 1
			_row("the ball on the roof while the kart drives on at full throttle (measured: RL holds it only with skill)", on, 0, 999, "frames", "a measurement, no RL figure")


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var bad: Array = []
	for r: Dictionary in rows:
		if not r["ok"]:
			bad.append("%s: %s (expected %s..%s %s)" % [r["name"], r["ours"], r["expected"][0], r["expected"][1], r["unit"]])
	var e: Dictionary = eye.result()
	return {"ok": bad.is_empty() and bool(e["ok"]), "summary": "rows %d (off: %s), eye %s" % [rows.size(), "; ".join(bad),
		"ok" if e["ok"] else ", ".join(e["fails"])], "rows": rows, "eye": e, "trace": trace}
