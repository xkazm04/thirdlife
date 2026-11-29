extends Node
## Step 1, the gym: you alone on the court under the game's camera, no ball. Every key through ctx.input, frame by frame,
## and what answered: frames from the press to the first visible motion or pose, the speeds, the stop, the reverse, the turn,
## the taps, the jump, the reach and the shove. Each row is held to the tempo map (PROOF-G-court.md, step 1) and every
## frame to the visual checks (view.gd: no foot under the court, no bone scale, no pose that pops).

var ctx
var scenes: Array = []
var i := 0
var t0 := 0
var rows := {}
var done := false
var cur := {}
var prev := {}

# [name, frames, [[at, action, down?]...]]
const SCRIPT := [
	["start_run", 110, [[0, "right", true], [80, "right", false]]],
	["turbo", 100, [[0, "right", true], [0, "turbo", true], [70, "right", false], [70, "turbo", false]]],
	["turbo_late", 100, [[0, "right", true], [50, "turbo", true], [80, "right", false], [80, "turbo", false]]],
	["reverse", 110, [[0, "right", true], [50, "right", false], [50, "left", true], [95, "left", false]]],
	["turn", 100, [[0, "right", true], [50, "right", false], [50, "up", true], [90, "up", false]]],
	["tap3", 50, [[0, "right", true], [3, "right", false]]],
	["tap6", 50, [[0, "right", true], [6, "right", false]]],
	["tap12", 60, [[0, "right", true], [12, "right", false]]],
	["jump", 80, [[0, "shoot", true], [6, "shoot", false]]],
	["steal", 60, [[0, "pass", true], [5, "pass", false]]],
	["shove", 70, [[0, "turbo", true], [0, "pass", true], [5, "pass", false], [5, "turbo", false]]],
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
	if k >= 1:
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
	t0 = ctx.frame + 4
	cur = {"first_move": -1, "first_pose": -1, "vmax": 0.0, "t90": -1, "stop_f": -1, "stop_d": 0.0, "dist": 0.0, "ymax": 0.0,
		"air_f": 0, "turn_f": -1, "rev_f": -1, "turbo_f": -1, "x0": -1.0}
	prev = {}


func _measure(name: String, k: int) -> void:
	var s: Dictionary = ctx.pack_state()
	var p: Dictionary = s["players"]["you"]
	var fig: Dictionary = s["view"]["figs"]["you"]
	var x := float(p["pos"][0])
	var z := float(p["pos"][1])
	var v := Vector2(float(p["vel"][0]), float(p["vel"][1])).length()
	if cur["x0"] < -0.5 and k == 1:
		cur["x0"] = x
		cur["z0"] = z
	var moved := Vector2(x - float(cur["x0"]), z - float(cur.get("z0", z))).length()
	# the press is at k = 0 (pack tick of frame t0); this state is after frame t0 + k - 1
	var f := k - 1
	if cur["first_move"] < 0 and moved > 0.005:
		cur["first_move"] = f
	if cur["first_pose"] < 0 and (String(fig["clip"]) != "" or float(p["y"]) > 0.0 or String(p["act"]) != "free"):
		cur["first_pose"] = f
	cur["vmax"] = maxf(float(cur["vmax"]), v)
	cur["dist"] = moved
	if cur["t90"] < 0 and v >= 0.9 * 5.0 and name in ["start_run", "turbo"]:
		cur["t90"] = f
	if name == "start_run" and f >= 80 and cur["stop_f"] < 0 and v < 0.1:
		cur["stop_f"] = f - 80
		cur["stop_d"] = snappedf(x - float(cur.get("x80", x)), 0.001)
	if name == "start_run" and f == 79:
		cur["x80"] = x
	if name == "turbo_late" and f >= 50 and cur["turbo_f"] < 0 and v > 5.05:
		cur["turbo_f"] = f - 50
	if name == "reverse" and f >= 50 and cur["rev_f"] < 0 and float(p["vel"][0]) < -4.5:
		cur["rev_f"] = f - 50
	if name == "turn" and f >= 50 and cur["turn_f"] < 0 and absf(wrapf(float(p["face"]) - 0.0, -PI, PI)) < deg_to_rad(10.0):
		cur["turn_f"] = f - 50
	cur["ymax"] = maxf(float(cur["ymax"]), float(p["y"]))
	if float(p["y"]) > 0.0:
		cur["air_f"] = int(cur["air_f"]) + 1
	cur["vmax"] = snappedf(float(cur["vmax"]), 0.01)
	cur["dist"] = snappedf(float(cur["dist"]), 0.001)
	cur["ymax"] = snappedf(float(cur["ymax"]), 0.001)


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var d: Dictionary = s["view"]["defects"]
	var fails: Array = []
	# every key answers within 3 frames
	for n in ["start_run", "turbo", "reverse", "tap3", "jump", "steal", "shove"]:
		var r: Dictionary = rows.get(n, {})
		var first := mini(int(r.get("first_move", 99)) if int(r.get("first_move", -1)) >= 0 else 99, int(r.get("first_pose", 99)) if int(r.get("first_pose", -1)) >= 0 else 99)
		if first > 3:
			fails.append("%s answers at %d" % [n, first])
	# the tempo rows (PROOF step 1): run 5.0, sprint 7.1 (ref 7.15 m/s), 90 % of the run within 15 frames, stop within 15 frames,
	# a reverse within 20 frames, a quarter turn within 10, turbo felt within 3 frames
	var r1: Dictionary = rows.get("start_run", {})
	if absf(float(r1.get("vmax", 0)) - 5.0) > 0.25: fails.append("run %.2f" % float(r1.get("vmax", 0)))
	if int(r1.get("t90", 99)) > 15 or int(r1.get("t90", -1)) < 0: fails.append("t90 %d" % int(r1.get("t90", -1)))
	if int(r1.get("stop_f", 99)) > 15 or int(r1.get("stop_f", -1)) < 0: fails.append("stop %d" % int(r1.get("stop_f", -1)))
	var r2: Dictionary = rows.get("turbo", {})
	if absf(float(r2.get("vmax", 0)) - 7.15) > 0.3: fails.append("sprint %.2f" % float(r2.get("vmax", 0)))
	if int(rows.get("turbo_late", {}).get("turbo_f", 99)) > 3: fails.append("turbo felt at %d" % int(rows.get("turbo_late", {}).get("turbo_f", -1)))
	if int(rows.get("reverse", {}).get("rev_f", 99)) > 20: fails.append("reverse %d" % int(rows.get("reverse", {}).get("rev_f", -1)))
	if int(rows.get("turn", {}).get("turn_f", 99)) > 10: fails.append("turn %d" % int(rows.get("turn", {}).get("turn_f", -1)))
	if float(rows.get("jump", {}).get("ymax", 0)) < 0.6: fails.append("jump %.2f" % float(rows.get("jump", {}).get("ymax", 0)))
	for k in ["foot_under", "overlap", "bone_scale", "pop"]:
		if int(d[k]) > 0:
			fails.append("%s %d" % [k, int(d[k])])
	return {"ok": done and fails.is_empty(), "summary": "gym: %d scenes, %s; defects %s" % [rows.size(), "all rows held" if fails.is_empty() else ", ".join(fails), str(d)],
		"rows": rows, "defects": d, "fails": fails}
