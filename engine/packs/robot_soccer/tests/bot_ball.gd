extends Node
## Stair step 2, the ball (lane G-robot): staged scenes in the gym (one robot, the ball on the centre spot, the game's
## camera), played through the keys and the cursor, each with its expected result (data/ball_rows.json):
##   pickup   drive at the loose ball: it is his within a few frames of reaching it, and drawn on his foot
##   carry    drive it round two turns: never lost; the carry's top speed against the drive's
##   tap      a tap kick at the side wall: its speed against the drive's, its roll, the wall's bounce
##   chase    take it again
##   charge   a full kick at the goal (held 30 frames): its speed and its lift
##   spin     E with the ball: it stays his
## and through every carried frame, whether the camera sees the ball past the robot's own body (the occlusion row).

const KEY: Dictionary = {"W": &"k_w", "S": &"k_s", "A": &"k_a", "D": &"k_d", "+": &"k_shift"}

var ctx
var rows: Dictionary
var scene: int = 0
var t0: int = 0
var age: int = 0
var rec: Dictionary = {}
var done: bool = false
var decided: int = -100
var keys: String = ""
var prev_ball: Vector3 = Vector3.ZERO
var ball_v: Vector2 = Vector2.ZERO        # the ball's ground speed this frame (m/s), from its drawn path
var ball_vz: float = 0.0
var carried: int = 0
var occluded: int = 0
var carry_seen: int = 0
var local_sum: Vector2 = Vector2.ZERO      # the carried ball in the robot's frame (x ahead, z to its side), summed
var eye_sum: Vector3 = Vector3.ZERO        # the camera in the robot's frame, summed
var note: Dictionary = {}
var trace: Array = []
const SCENES: Array = ["pickup", "carry", "tap", "chase", "charge", "chase2", "spin"]


func _bot_setup(c) -> void:
	ctx = c
	ctx.root.set_meta(&"robot_probe_on", true)   # the pack exports the robots' points for this test
	rows = ctx.read_json("ball_rows.json")


func _keys_toward(s: Dictionary, to: Vector2) -> String:
	if to.length() < 0.5:
		return ""
	var want: Vector2 = to.normalized()
	var cy: float = deg_to_rad(float(s["cam_yaw"]))
	var a: float = atan2(want.dot(Vector2(-sin(cy), cos(cy))), want.dot(Vector2(cos(cy), sin(cy))))
	var a8: float = roundf(a / (PI / 4.0)) * (PI / 4.0)
	var kx: float = sin(a8)
	var ky: float = cos(a8)
	return ("W" if ky > 0.3 else "") + ("S" if ky < -0.3 else "") + ("D" if kx > 0.3 else "") + ("A" if kx < -0.3 else "")


func _drive(frame: int, s: Dictionary, to: Vector2, sprint: bool = false) -> void:
	if frame - decided >= 6:
		keys = _keys_toward(s, to - Vector2(float(s["x"]), float(s["y"])))
		decided = frame
	for k: String in ["W", "S", "A", "D"]:
		if keys.contains(k):
			ctx.input.press(KEY[k])
		else:
			ctx.input.release(KEY[k])
	if sprint:
		ctx.input.press(KEY["+"])
	else:
		ctx.input.release(KEY["+"])


func _aim(p: Vector2) -> void:
	ctx.input.set_aim(&"aim", Vector3(p.x, 0.0, p.y), Vector2(640.0 + p.x, 360.0 + p.y))


func _next(frame: int) -> void:
	scene += 1
	t0 = frame
	decided = -100
	ctx.input.release_all()


## Whether the camera's line to the ball passes through the human robot's own body (two boxes in its frame).
func _occluded(eye: Vector3, ball: Vector3, root: Vector3, yaw_rot: float) -> bool:
	var inv := Basis(Vector3.UP, yaw_rot).inverse()
	var a: Vector3 = inv * (eye - root)
	var blocked: int = 0
	for target: Vector3 in [ball, ball + Vector3(0, 0.22, 0)]:
		var b: Vector3 = inv * (target - root)
		for box: AABB in [AABB(Vector3(-0.42, 0.0, -0.4), Vector3(0.84, 0.46, 0.8)), AABB(Vector3(-0.33, 0.45, -0.25), Vector3(0.42, 0.36, 0.5))]:
			if box.intersects_segment(a, b) != null:
				blocked += 1
				break
	return blocked == 2


func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.press(&"gym")
		return
	if not ctx.root.has_meta(&"robot_ball"):
		return
	var s: Dictionary = ctx.pack_state()
	var me := Vector2(float(s["x"]), float(s["y"]))
	var human: int = int(s["human"])
	var ball3: Vector3 = ctx.root.get_meta(&"robot_ball")
	var ball := Vector2(float(s["puck_x"]), float(s["puck_y"]))
	var bz: float = float(s["puck_z"])
	var simb := Vector3(ball.x, bz, ball.y)
	ball_v = (Vector2(simb.x, simb.z) - Vector2(prev_ball.x, prev_ball.z)) * 60.0   # the sim's ball (its drawn place blends near a foot)
	ball_vz = (simb.y - prev_ball.y) * 60.0
	prev_ball = simb
	var mine: bool = int(s["carrier"]) == human
	if mine:
		carried += 1
		var all: Array = ctx.root.get_meta(&"robot_probe")
		var p: Dictionary = all[human]
		if ctx.root.has_meta(&"robot_cam"):
			carry_seen += 1
			if _occluded(ctx.root.get_meta(&"robot_cam"), ball3, p["root"], float(p["yaw"])):
				occluded += 1
			var lb: Vector3 = Basis(Vector3.UP, float(p["yaw"])).inverse() * (ball3 - (p["root"] as Vector3))
			local_sum += Vector2(lb.x, lb.z)
			var le: Vector3 = Basis(Vector3.UP, float(p["yaw"])).inverse() * ((ctx.root.get_meta(&"robot_cam") as Vector3) - (p["root"] as Vector3))
			eye_sum += le
	if frame % 3 == 0:
		trace.append([frame, scene, snappedf(me.x, 0.01), snappedf(me.y, 0.01), snappedf(ball.x, 0.01), snappedf(ball.y, 0.01), snappedf(bz, 0.01), int(s["carrier"]), snappedf(ball_v.length(), 0.01)])
	if scene >= SCENES.size():
		done = true
		ctx.input.release_all()
		return
	age = frame - t0
	match String(SCENES[scene]):
		"pickup", "chase", "chase2":
			_aim(ball)
			_drive(frame, s, ball)
			var key: String = String(SCENES[scene])
			if me.distance_to(ball) < 2.0 and not note.has(key + "_near"):
				note[key + "_near"] = frame
			if mine:
				var r: Dictionary = {"frames_from_2m": frame - int(note.get(key + "_near", frame)), "speed_mps": float(s["speed"])}
				var all2: Array = ctx.root.get_meta(&"robot_probe")
				r["foot_to_ball_m"] = Vector2((all2[human]["foot"] as Vector3).x, (all2[human]["foot"] as Vector3).z).distance_to(Vector2(ball3.x, ball3.z))
				rec[key] = r
				_next(frame)
			elif age > 900:
				rec[key] = {"failed": "not his after %d frames" % age}
				_next(frame)
		"carry":
			var path: Array = [Vector2(12, -8), Vector2(12, 8), Vector2(-8, 8)]
			var leg: int = mini(int(note.get("leg", 0)), 2)
			if me.distance_to(path[leg]) < 3.0:
				note["leg"] = leg + 1
			var go: Vector2 = path[mini(int(note.get("leg", 0)), 2)]
			_aim(me + (go - me).normalized() * 1.2)
			_drive(frame, s, go)
			note["carry_top"] = maxf(float(note.get("carry_top", 0.0)), float(s["speed"]))
			if not mine:
				note["carry_lost"] = int(note.get("carry_lost", 0)) + 1
			if age >= 480 or int(note.get("leg", 0)) >= 3:
				rec["carry"] = {"frames": age, "lost_frames": int(note.get("carry_lost", 0)), "top_mps": float(note["carry_top"]), "legs": int(note.get("leg", 0))}
				_next(frame)
		"tap":
			var wall := Vector2(me.x, 23.0)
			_aim(wall)
			if age < 40:
				_drive(frame, s, me + Vector2(0, 5))        # turn to face the wall first
				return
			ctx.input.release_all()
			_aim(wall)
			if age == 40:
				ctx.input.press(&"m_left")
			elif age == 42:
				ctx.input.release(&"m_left")
			if not mine and not note.has("tap_release"):
				note["tap_release"] = frame
			if note.has("tap_release"):
				var since: int = frame - int(note["tap_release"])
				if since == 3:
					note["tap_mps"] = ball_v.length()
				var v: float = ball_v.length()
				if ball.y > 21.5 and not note.has("tap_wall_in"):
					note["tap_wall_in"] = float(note.get("tap_last_v", v))
					note["tap_wall_f"] = frame
				if note.has("tap_wall_f") and frame - int(note["tap_wall_f"]) == 4:
					note["tap_wall_out"] = v
				note["tap_last_v"] = v
				if since > 360 or (since > 30 and v < 0.3):
					rec["tap"] = {"release_mps": float(note.get("tap_mps", 0.0)), "wall_in_mps": float(note.get("tap_wall_in", -1.0)), "wall_out_mps": float(note.get("tap_wall_out", -1.0)),
						"bounce": float(note.get("tap_wall_out", 0.0)) / maxf(0.01, float(note.get("tap_wall_in", 0.0))), "rolled_frames": since, "end_mps": v}
					_next(frame)
			elif age > 200:
				rec["tap"] = {"failed": "never left the foot"}
				_next(frame)
		"charge":
			var goal := Vector2(28.0, 0.0)
			_aim(goal)
			if not note.has("ch_start") and me.distance_to(goal) > 20.0 and age < 400:
				_drive(frame, s, goal)
				return
			if not mine and not note.has("ch_release") and not (note.has("ch_start") and frame - int(note["ch_start"]) >= 30):
				note.erase("ch_start")                       # lost it on the way: take it back first
				ctx.input.release(&"m_left")
				_aim(ball)
				_drive(frame, s, ball)
				return
			if not note.has("ch_start"):
				note["ch_start"] = frame
				ctx.input.release_all()
				_aim(goal)
				ctx.input.press(&"m_left")
			var held: int = frame - int(note["ch_start"])
			if held == 30:
				ctx.input.release(&"m_left")
			if held > 30 and not mine and not note.has("ch_release"):
				note["ch_release"] = frame
			if note.has("ch_release"):
				var since2: int = frame - int(note["ch_release"])
				if since2 == 3:
					note["ch_mps"] = ball_v.length()
				note["ch_z"] = maxf(float(note.get("ch_z", 0.0)), bz)
				if since2 > 150:
					rec["charge"] = {"release_mps": float(note.get("ch_mps", 0.0)), "max_lift_m": float(note["ch_z"]), "from_goal_m": me.distance_to(goal), "score": s["rink"]["score"]}
					_next(frame)
			elif held > 200:
				rec["charge"] = {"failed": "never left the foot"}
				_next(frame)
		"spin":
			_aim(me + Vector2(1, 0))
			if age == 2:
				ctx.input.press(&"k_e")
			elif age == 4:
				ctx.input.release(&"k_e")
			if age > 4 and not mine:
				note["spin_lost"] = int(note.get("spin_lost", 0)) + 1
			if age >= 70:
				rec["spin"] = {"lost_frames": int(note.get("spin_lost", 0))}
				_next(frame)


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var drive: float = float(rows["drive_top_mps"])
	rec["occlusion"] = {"carried_frames": carry_seen, "ball_hidden_frames": occluded, "share": float(occluded) / maxf(1.0, float(carry_seen)),
		"ball_local_mean": local_sum / maxf(1.0, float(carry_seen)), "eye_local_mean": eye_sum / maxf(1.0, float(carry_seen))}
	if rec.has("tap") and rec["tap"].has("release_mps"):
		rec["tap"]["vs_drive"] = float(rec["tap"]["release_mps"]) / drive
	if rec.has("charge") and rec["charge"].has("release_mps"):
		rec["charge"]["vs_drive"] = float(rec["charge"]["release_mps"]) / drive
	if rec.has("carry"):
		rec["carry"]["vs_drive"] = float(rec["carry"]["top_mps"]) / drive
	var out: Array = []
	for band: Array in rows["bands"]:
		var v: Variant = _dig(rec, String(band[0]))
		if v == null or float(v) < float(band[1]) or float(v) > float(band[2]):
			out.append("%s=%s not in [%s, %s]" % [band[0], str(v), str(band[1]), str(band[2])])
	var ok: bool = done and out.is_empty()
	return {"ok": ok, "summary": "%s; out of band %s" % [JSON.stringify(rec), str(out)], "frames": ctx.frame, "metrics": {"rows": rec, "raw": {"trace": trace}}}


static func _dig(d: Dictionary, path: String) -> Variant:
	var v: Variant = d
	for k: String in path.split("."):
		if not (v is Dictionary) or not (v as Dictionary).has(k):
			return null
		v = (v as Dictionary)[k]
	return v
