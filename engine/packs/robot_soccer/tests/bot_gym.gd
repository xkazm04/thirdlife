extends Node
## Stair step 1, the gym (lane G-robot): one robot on the empty pitch under the game's camera (the base's gym mode: the
## other five parked and hidden), driven through the keys alone. It measures what the tempo map asks (PROOF-G-robot.md T1-T5,
## T11) and holds the step's exit:
##   - every key answers within 3 frames with a visible pose or motion (the drawn robot's root, body pitch / roll / tip
##     or foot moves; read from the robot_probe meta the pack sets each drawn frame);
##   - the speeds, the first step, the stop and the turn (the rows are printed; the bands are in data/gym_rows.json);
##   - visual checks on every frame: nothing under the grass, the leg's two bones never change length, no pose pops.
## Frames are counted from the bot's press to the first drawn frame that differs (one frame of the input read included).

const KEY: Dictionary = {"W": &"k_w", "S": &"k_s", "A": &"k_a", "D": &"k_d", "+": &"k_shift", "C": &"k_ctrl",
	" ": &"k_space", "L": &"m_left", "R": &"m_right", "E": &"k_e"}

var ctx
var rows: Dictionary
var plan: Array = []          # [name, kind, ...]
var step_i: int = 0
var phase: String = "start"
var t0: int = 0               # the frame the current phase began
var base_pose: Array = []
var answer: Dictionary = {}   # key -> frames
var rec: Dictionary = {}      # measured rows
var bad: Array = []           # visual defects: [frame, what]
var prev_probe: Dictionary = {}
var frames_checked: int = 0
var cam_min: float = 1e9       # the camera's least clearance from the robot (horizontal + height over 1.6 m)
var done: bool = false
var run: Array = []           # the current drill's trace: [frame, x, y, speed, yaw]
var trace: Array = []         # every 4th frame: [frame, drill, x, y, speed, phase, sprinting, stamina]


func _bot_setup(c) -> void:
	ctx = c
	ctx.root.set_meta(&"robot_probe_on", true)   # the pack exports the robots' points for this test
	rows = ctx.read_json("gym_rows.json")
	plan = [
		["run", "W", 230],            # the first step and the cruise from rest (40 % of the field)
		["stop", "S"],                # the reverse stop from cruise
		["turn", "W", 60, "WA", 60],  # a hard left at cruise (toward the middle): the turn rate
		["stop", "C"],                # the brake button from what is left
		["boostrun", "W", 110, "W+", 100],  # the boost added to a steady drive
		["stop", "C"],
		["coast", "S", 100, "", 90],  # back the way it came, then let go: the glide
		["stop", "C"],
		["brake", "S", 110, "C", 60],  # Ctrl at cruise: its answer and the brake's stop
	]
	for k: String in ["W", "S", "A", "D", " ", "L", "R", "E"]:
		plan.append(["key", k])
	plan.append(["wall", "W+", 240, "WD", 120])   # into the wall and along it: the camera must stay out of the robot


func _press(keys: String) -> void:
	for k: String in KEY:
		if keys.contains(k):
			ctx.input.press(KEY[k])
		else:
			ctx.input.release(KEY[k])


func _probe() -> Dictionary:
	if not ctx.root.has_meta(&"robot_probe"):
		return {}
	var all: Array = ctx.root.get_meta(&"robot_probe")
	var me: int = int(ctx.pack_state()["human"])
	return all[me] if me < all.size() else {}


static func _pose(p: Dictionary) -> Array:
	return [p["root"], float(p["yaw"]), float(p["pitch"]), float(p["roll"]), float(p["tip"]), p["foot"]]


static func _differs(a: Array, b: Array) -> bool:
	return (a[0] as Vector3).distance_to(b[0]) > 0.002 or absf(float(a[1]) - float(b[1])) > 0.002 or absf(float(a[2]) - float(b[2])) > 0.002 \
		or absf(float(a[3]) - float(b[3])) > 0.002 or absf(float(a[4]) - float(b[4])) > 0.002 or (a[5] as Vector3).distance_to(b[5]) > 0.01


func _visual(frame: int, p: Dictionary) -> void:
	frames_checked += 1
	if ctx.root.has_meta(&"robot_cam"):
		var eye: Vector3 = ctx.root.get_meta(&"robot_cam")
		var r: Vector3 = p["root"]
		cam_min = minf(cam_min, Vector2(eye.x - r.x, eye.z - r.z).length() + maxf(0.0, eye.y - 1.6))
		if Vector2(eye.x - r.x, eye.z - r.z).length() < 0.9 and eye.y < 1.9:
			bad.append([frame, "the camera is inside the robot (%.2f m off, %.2f m up)" % [Vector2(eye.x - r.x, eye.z - r.z).length(), eye.y]])
	if float(p["low"]) < -0.02:
		bad.append([frame, "under the grass %.3f" % float(p["low"])])
	if absf(float(p["thigh"]) - 0.62) > 0.002 or absf(float(p["shin"]) - 0.62) > 0.002:
		bad.append([frame, "bone length %.4f / %.4f" % [float(p["thigh"]), float(p["shin"])]])
	if float(p["foot_y"]) < 0.0:
		bad.append([frame, "foot under the grass %.3f" % float(p["foot_y"])])
	if not prev_probe.is_empty():
		for k: String in ["pitch", "roll", "tip"]:
			if absf(float(p[k]) - float(prev_probe[k])) > 0.21:
				bad.append([frame, "%s pops %.3f rad in a frame" % [k, absf(float(p[k]) - float(prev_probe[k]))]])
		if (p["foot"] as Vector3).distance_to(prev_probe["foot"]) > 0.6:
			bad.append([frame, "foot jumps %.2f m in a frame" % (p["foot"] as Vector3).distance_to(prev_probe["foot"])])
	prev_probe = p


func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.press(&"gym")
		return
	var p: Dictionary = _probe()
	var s: Dictionary = ctx.pack_state()
	if p.is_empty():
		return
	_visual(frame, p)
	if int(s["phase"]) != 0 and frame > 30:
		bad.append([frame, "the gym left play (phase %d): a goal or a restart" % int(s["phase"])])
	if frame % 4 == 0:
		trace.append([frame, step_i, snappedf(float(s["x"]), 0.01), snappedf(float(s["y"]), 0.01), snappedf(float(s["speed"]), 0.01), int(s["phase"]), bool(s["sprinting"]), int(s["stamina"])])
	if step_i >= plan.size():
		_press("")
		done = true
		return
	var d: Array = plan[step_i]
	var age: int = frame - t0
	var speed: float = float(s["speed"])
	match String(d[0]):
		"run", "turn", "boostrun", "coast", "wall", "brake":
			if phase != "go":
				phase = "go"; t0 = frame; age = 0; run = []
			run.append([age, float(s["x"]), float(s["y"]), speed, float(s["yaw_deg"])])
			var a: int = int(d[2])
			var keys: String = String(d[1]) if age < a else String(d[3]) if d.size() > 3 else ""
			_press(keys)
			if age >= a + (int(d[4]) if d.size() > 4 else 0):
				_summarise(String(d[0]), a)
				_next(frame)
		"stop":
			if phase != "go":
				phase = "go"; t0 = frame; age = 0; run = []
			run.append([age, float(s["x"]), float(s["y"]), speed, float(s["yaw_deg"])])
			_press(String(d[1]))
			if speed < 0.05 or age > 240:
				if not rec.has("stop_" + String(d[1])):
					rec["stop_" + String(d[1])] = {"from_mps": run[0][3], "frames": age, "m": Vector2(run[0][1], run[0][2]).distance_to(Vector2(float(s["x"]), float(s["y"])))}
				_next(frame)
		"key":
			var k: String = String(d[1])
			if phase == "start":
				phase = "settle"; t0 = frame; age = 0
			if phase == "settle":
				_press("C" if speed > 0.05 else "")
				if speed < 0.05 and age > 40 and absf(float(p["pitch"])) < 0.002 and absf(float(p["roll"])) < 0.002 and float(p["tip"]) == 0.0:
					phase = "press"; t0 = frame; base_pose = _pose(p)
					_press(k)
				return
			if phase == "press":
				_press(k if age < 12 else "")
				if not answer.has(k) and _differs(_pose(p), base_pose):
					answer[k] = age
				if age >= 30 or (answer.has(k) and age >= 12):
					if not answer.has(k):
						answer[k] = -1
					_next(frame)


func _next(frame: int) -> void:
	step_i += 1
	phase = "start"
	t0 = frame


## The rows a drill gives (the trace's ages are frames from its first press; the answer frame is the first that moved).
func _summarise(kind: String, a: int) -> void:
	var top: float = 0.0
	var f_to: Dictionary = {}
	var x0 := Vector2(float(run[0][1]), float(run[0][2]))
	var first: int = -1
	for r: Array in run:
		top = maxf(top, float(r[3]))
		if first < 0 and float(r[3]) > 0.05:
			first = int(r[0])
		var dist: float = Vector2(float(r[1]), float(r[2])).distance_to(x0)
		for mm: Array in [["m1", 1.0], ["field10", 6.4], ["m10", 10.0], ["m20", 20.0], ["field40", 25.6]]:
			var key: String = String(mm[0])
			var m: float = float(mm[1])
			if not f_to.has(key) and dist >= m:
				f_to[key] = int(r[0])
	match kind:
		"run":
			var f95: int = -1
			for r: Array in run:
				if float(r[3]) >= 0.95 * top:
					f95 = int(r[0]); break
			rec["run"] = {"top_mps": top, "f_first_motion": first, "f_to_95pct_top": f95, "f_to_m": f_to}
		"turn":
			var yr: float = 0.0
			for i: int in range(1, run.size()):
				if int(run[i][0]) >= a:
					yr = maxf(yr, absf(wrapf(float(run[i][4]) - float(run[i - 1][4]), -180.0, 180.0)) * 60.0)
			rec["turn"] = {"max_yaw_rate_rad_s": deg_to_rad(yr), "speed_in": float(run[mini(a, run.size() - 1)][3])}
		"boostrun":
			var before: float = float(run[mini(a - 1, run.size() - 1)][3])
			var f_gain: int = -1
			for r: Array in run:
				if int(r[0]) > a and f_gain < 0 and float(r[3]) > before + 0.05:
					f_gain = int(r[0]) - a
			rec["boost"] = {"drive_mps": before, "boost_top_mps": top, "ratio": top / maxf(0.01, before), "f_to_first_gain": f_gain}
			answer["+"] = f_gain
		"brake":
			var vb: float = float(run[mini(a - 1, run.size() - 1)][3])
			var f_slow: int = -1
			var f_stop: int = -1
			for r: Array in run:
				if int(r[0]) >= a and f_slow < 0 and float(r[3]) < vb - 0.05:
					f_slow = int(r[0]) - a + 1
				if int(r[0]) >= a and f_stop < 0 and float(r[3]) < 0.05:
					f_stop = int(r[0]) - a + 1
			rec["brake"] = {"from_mps": vb, "f_to_first_slow": f_slow, "f_to_stop": f_stop}
			answer["C"] = f_slow
		"coast":
			var v0: float = float(run[mini(a, run.size() - 1)][3])
			var v1: float = float(run[run.size() - 1][3])
			rec["coast"] = {"from_mps": v0, "after_frames": run.size() - 1 - a, "to_mps": v1, "decel_mps2": (v0 - v1) / (float(run.size() - 1 - a) / 60.0)}


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var late: Array = []
	for k: String in answer:
		if int(answer[k]) < 0 or int(answer[k]) > int(rows["answer_frames_max"]):
			late.append("%s:%d" % [k if k != " " else "Space", int(answer[k])])
	var out_of_band: Array = []
	for band: Array in rows["bands"]:
		var v: Variant = _dig(rec, String(band[0]))
		if v == null or float(v) < float(band[1]) or float(v) > float(band[2]):
			out_of_band.append("%s=%s not in [%s, %s]" % [band[0], str(v), str(band[1]), str(band[2])])
	var ok: bool = done and late.is_empty() and bad.is_empty() and out_of_band.is_empty() and answer.size() == 10 and frames_checked > 600
	var named: Dictionary = {}
	for k: String in answer:
		named["Space" if k == " " else ("LMB" if k == "L" else ("RMB" if k == "R" else ("Shift" if k == "+" else ("Ctrl" if k == "C" else k))))] = answer[k]
	return {"ok": ok, "summary": "answers %s; late %s; out of band %s; visual defects %d in %d frames%s" % [JSON.stringify(named), str(late), str(out_of_band), bad.size(), frames_checked, (" first " + str(bad[0])) if not bad.is_empty() else ""],
		"frames": ctx.frame, "metrics": {"answers": named, "rows": rec, "visual_defects": bad.slice(0, 20), "frames_checked": frames_checked, "camera_clearance_min_m": cam_min, "raw": {"trace": trace}}}


static func _dig(d: Dictionary, path: String) -> Variant:
	var v: Variant = d
	for k: String in path.split("."):
		if not (v is Dictionary) or not (v as Dictionary).has(k):
			return null
		v = (v as Dictionary)[k]
	return v
