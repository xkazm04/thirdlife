extends Node
## Step 1, the gym: your plane alone over the valley under the game's chase camera (drill_gym parks Vesper). Every key
## through ctx.input, scene by scene, and what answered: frames from the press to the first visible change, the speeds,
## the turn, the stall, the climb, the roll and the loop. Each row is held to the tempo map (PROOF-G-plane.md, step 0)
## and every frame to the visual checks: no plane under the ground, no camera under the ground, the plane's frame stays
## rigid (no part changes length), no pose that pops, no camera jump.

var ctx
var i := 0
var t0 := 0
var rows := {}
var cur := {}
var done := false
var bad: Array = []
var prev := {}
var checked := 0

# [name, frames, [[at, action, down?]...]]
const SCRIPT := [
	["cruise", 240, []],
	["left", 60, [[0, "left", true], [40, "left", false]]],
	["right", 60, [[0, "right", true], [40, "right", false]]],
	["up", 60, [[0, "up", true], [30, "up", false]]],
	["down", 60, [[0, "down", true], [20, "down", false]]],
	["fire", 40, [[0, "fire", true], [30, "fire", false]]],
	["boost", 420, [[0, "boost", true], [400, "boost", false]]],
	["brake", 300, [[0, "brake", true], [280, "brake", false]]],
	["roll", 60, [[0, "roll", true], [6, "roll", false]]],
	["loop", 120, [[0, "loop", true], [6, "loop", false]]],
	["turn360", 400, [[0, "right", true], [399, "right", false]]],
	["stall", 420, [[0, "up", true], [419, "up", false]]],
	["buffer", 80, [[0, "roll", true], [6, "roll", false], [12, "loop", true], [18, "loop", false]]],
	["empty", 240, [[0, "boost", true], [200, "boost", false], [200, "loop", true], [206, "loop", false]]],
]


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if done:
		return
	if frame == 2:
		_begin()
		return
	if frame < 3:
		return
	var sc: Array = SCRIPT[i]
	var k := frame - t0
	for a in sc[2]:
		if int(a[0]) == k:
			if a[2]:
				ctx.input.press(StringName(a[1]))
			else:
				ctx.input.release(StringName(a[1]))
	if k >= 0:
		_measure(sc[0], k)
	if k >= int(sc[1]):
		rows[sc[0]] = cur
		i += 1
		if i >= SCRIPT.size():
			done = true
			return
		_begin()


func _begin() -> void:
	ctx.input.release_all()
	ctx.input.tap(&"drill_gym")
	t0 = ctx.frame + 3
	cur = {"answer_f": -1, "v0": -1.0, "v_end": 0.0, "v_max": 0.0, "v_min": 999.0, "t90_f": -1, "yaw0": 0.0, "yaw_turned": 0.0,
		"turn360_f": -1, "y0": 0.0, "y_max": 0.0, "stall_f": -1, "stall_seen": false, "side_m": 0.0, "loop_f": -1, "loop_dy_max": 0.0,
		"heading_after_deg": 0.0, "pos0": [0, 0, 0], "states": {}, "refused": "", "rolls": 0, "loops": 0, "shots": 0, "e0": 0.0, "e_min": 999.0}
	prev = {}


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _measure(name: String, k: int) -> void:
	var s: Dictionary = ctx.pack_state()
	var p: Dictionary = s["you"]
	var pos: Vector3 = _v3(p["pos"])
	var v: float = float(p["speed"])
	if k == 0:
		cur["v0"] = v
		cur["yaw0"] = float(p["yaw"])
		cur["y0"] = pos.y
		cur["pos0"] = p["pos"]
		cur["e0"] = float(p["energy"])
		cur["c0"] = (p["counts"] as Dictionary).duplicate()
		cur["bank0"] = float(p["bank"])
		cur["pitch0"] = float(p["pitch"])
	cur["v_end"] = v
	cur["v_max"] = maxf(float(cur["v_max"]), v)
	cur["v_min"] = minf(float(cur["v_min"]), v)
	cur["e_min"] = minf(float(cur["e_min"]), float(p["energy"]))
	cur["y_max"] = maxf(float(cur["y_max"]), pos.y)
	cur["states"][p["state"]] = int(cur["states"].get(p["state"], 0)) + 1
	if p["refused"] != "" and int(p["refused_f"]) >= t0:
		cur["refused"] = p["refused"]
	var c0: Dictionary = cur.get("c0", {})
	var cn: Dictionary = p["counts"]
	cur["rolls"] = int(cn["rolls"]) - int(c0.get("rolls", 0))
	cur["loops"] = int(cn["loops"]) - int(c0.get("loops", 0))
	cur["shots"] = int(cn["shots"]) - int(c0.get("shots", 0))
	# the first visible answer to the scene's first key: a lean, a nose move, a muzzle flash, a speed change, a manoeuvre
	if int(cur["answer_f"]) < 0 and k >= 1:
		var seen := false
		match name:
			"left", "right":
				seen = absf(float(p["bank"]) - float(cur["bank0"])) > deg_to_rad(2.0)
			"up", "down", "stall":
				seen = absf(float(p["pitch"]) - float(cur["pitch0"])) > deg_to_rad(0.5)
			"fire":
				seen = int(cur["shots"]) > 0
			"boost":
				seen = v > float(cur["v0"]) + 0.05 and float(p["energy"]) < float(cur["e0"])
			"brake":
				seen = v < float(cur["v0"]) - 0.05
			"roll", "buffer":
				seen = p["state"] == "roll"
			"loop":
				seen = p["state"] == "loop"
			"turn360":
				seen = absf(float(p["bank"]) - float(cur["bank0"])) > deg_to_rad(2.0)
		if seen:
			cur["answer_f"] = k
	if name == "boost" and int(cur["t90_f"]) < 0 and v >= 30.0 + 0.9 * 16.0:
		cur["t90_f"] = k
	if name == "brake" and int(cur["t90_f"]) < 0 and v <= 30.0 - 0.9 * 10.0:
		cur["t90_f"] = k
	if name == "turn360":
		var turned: float = float(cur["yaw0"]) - float(p["yaw"])
		cur["yaw_turned"] = rad_to_deg(turned)
		if int(cur["turn360_f"]) < 0 and turned >= TAU:
			cur["turn360_f"] = k
	if name == "stall" and bool(p["stall"]) and int(cur["stall_f"]) < 0:
		cur["stall_f"] = k
		cur["climb_m"] = pos.y - float(cur["y0"])
	if name == "roll":
		var right := Vector3(cos(float(cur["yaw0"])), 0, -sin(float(cur["yaw0"])))
		cur["side_m"] = maxf(float(cur["side_m"]), absf((pos - _v3(cur["pos0"])).dot(right)))
	if name == "loop":
		cur["loop_dy_max"] = maxf(float(cur["loop_dy_max"]), pos.y - float(cur["y0"]))
		if prev.get("state", "") == "loop" and p["state"] == "fly" and int(cur["loop_f"]) < 0:
			cur["loop_f"] = k
			cur["heading_after_deg"] = rad_to_deg(wrapf(float(p["yaw"]) - float(cur["yaw0"]), -PI, PI))
			cur["loop_back_m"] = (pos - _v3(cur["pos0"])).length()
	_visual(s, p, pos)
	prev = {"state": p["state"], "pos": pos, "yaw": float(p["yaw"]), "pitch": float(p["pitch"]), "bank": float(p["bank"])}


## Every frame: nothing under the ground, the drawn plane rigid, no pose pop, no camera jump.
func _visual(s: Dictionary, p: Dictionary, pos: Vector3) -> void:
	checked += 1
	var plane: Node3D = ctx.root.get_node_or_null("Plane_me")
	if pos.y < 0.5:
		bad.append("f%d plane under the ground y=%.2f" % [ctx.frame, pos.y])
	if not bool(s["cam"]["you_in_frame"]) and ctx.frame > t0 + 10:
		bad.append("f%d your plane out of the picture (%s)" % [ctx.frame, p["state"]])
	var eye: Vector3 = _v3(s["cam"]["eye"])
	if eye.y < 0.5:
		bad.append("f%d camera under the ground" % ctx.frame)
	if plane != null:
		var b: Basis = plane.global_transform.basis
		for axis: Vector3 in [b.x, b.y, b.z]:
			if absf(axis.length() - 1.0) > 0.001:
				bad.append("f%d plane frame scaled %.4f" % [ctx.frame, axis.length()])
				break
	if not prev.is_empty() and ctx.frame > t0 + 1:
		var dpos: float = (pos - (prev["pos"] as Vector3)).length()
		if dpos > 2.0:
			bad.append("f%d plane jumped %.2f m" % [ctx.frame, dpos])
		var dturn: float = rad_to_deg(absf(wrapf(float(p["yaw"]) - float(prev["yaw"]), -PI, PI)) + absf(wrapf(float(p["pitch"]) - float(prev["pitch"]), -PI, PI)))
		if dturn > 8.0:
			bad.append("f%d nose popped %.1f deg" % [ctx.frame, dturn])
		if float(s["cam"]["jump"]) > 3.0:
			bad.append("f%d camera jumped %.2f m" % [ctx.frame, float(s["cam"]["jump"])])


func _bot_done() -> bool:
	return done


## The tempo rows with their bounds (PROOF-G-plane.md, step 0 and 1).
func _bot_result() -> Dictionary:
	var fails: Array = []
	var m := {}
	for key: String in ["left", "right", "up", "down", "fire", "boost", "brake", "roll", "loop"]:
		var a: int = int(rows.get(key, {}).get("answer_f", -1))
		m["answer_" + key] = a
		if a < 1 or a > 3:
			fails.append("%s answered at %d frames (want 1..3)" % [key, a])
	var cr: Dictionary = rows.get("cruise", {})
	m["cruise_mps"] = float(cr.get("v_end", 0))
	m["boost_top_mps"] = float(rows.get("boost", {}).get("v_max", 0))
	m["boost_t90_s"] = float(rows.get("boost", {}).get("t90_f", -1)) / 60.0
	m["brake_low_mps"] = float(rows.get("brake", {}).get("v_min", 0))
	m["brake_t90_s"] = float(rows.get("brake", {}).get("t90_f", -1)) / 60.0
	m["turn360_s"] = float(rows.get("turn360", {}).get("turn360_f", -1)) / 60.0
	m["turn_end_mps"] = float(rows.get("turn360", {}).get("v_end", 0))
	m["stall_after_s"] = float(rows.get("stall", {}).get("stall_f", -1)) / 60.0
	m["stall_climb_m"] = float(rows.get("stall", {}).get("climb_m", 0))
	m["roll_side_m"] = float(rows.get("roll", {}).get("side_m", 0))
	m["loop_s"] = float(rows.get("loop", {}).get("loop_f", -1)) / 60.0
	m["loop_height_m"] = float(rows.get("loop", {}).get("loop_dy_max", 0))
	m["loop_heading_deg"] = float(rows.get("loop", {}).get("heading_after_deg", 0))
	m["buffer_rolls"] = int(rows.get("buffer", {}).get("rolls", 0))
	m["buffer_loops"] = int(rows.get("buffer", {}).get("loops", 0))
	m["empty_refused"] = String(rows.get("empty", {}).get("refused", ""))
	m["frames_checked"] = checked
	m["visual_faults"] = bad.size()
	var want := {"cruise_mps": [28.0, 32.0], "boost_top_mps": [42.0, 48.0], "boost_t90_s": [1.5, 6.0], "brake_low_mps": [19.0, 22.0], "brake_t90_s": [1.5, 6.0],
		"turn360_s": [3.5, 6.0], "stall_after_s": [2.0, 7.0], "stall_climb_m": [25.0, 90.0], "roll_side_m": [6.0, 12.0], "loop_s": [1.3, 2.0],
		"loop_height_m": [8.0, 30.0], "loop_heading_deg": [-3.0, 3.0]}
	for key: String in want:
		var b: Array = want[key]
		if float(m[key]) < float(b[0]) or float(m[key]) > float(b[1]):
			fails.append("%s = %.2f (want %.1f..%.1f)" % [key, float(m[key]), float(b[0]), float(b[1])])
	if m["buffer_rolls"] != 1 or m["buffer_loops"] != 1:
		fails.append("buffer: a loop pressed during a roll must fly after it (rolls %d loops %d)" % [m["buffer_rolls"], m["buffer_loops"]])
	if m["empty_refused"] != "loop":
		fails.append("a loop with an empty meter must be refused on screen (got '%s')" % m["empty_refused"])
	if bad.size() > 0:
		fails.append("%d visual faults, first: %s" % [bad.size(), bad[0]])
	var ok: bool = done and fails.is_empty()
	return {"ok": ok, "summary": ("gym: %d rows held, %d frames checked" % [want.size() + 9, checked]) if ok else "gym FAIL: " + "; ".join(fails.slice(0, 6)),
		"metrics": m, "rows": rows.keys(), "faults": bad.slice(0, 10), "frames": ctx.frame}
