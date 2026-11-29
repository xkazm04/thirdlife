extends "bot_match_hand.gd"
## The visual checks on a whole match (lane G-robot, stair steps 1 and 3): bot_match_hand.gd's hand plays the match through
## the keys while every drawn frame of every robot is checked as the eye would: no wheel, chassis or head under the grass,
## the kicking leg's two bones never change length, no pose pops (pitch, roll or tip over 0.21 rad in a frame, the foot over
## 0.6 m), no two standing robots drawn into each other (centres under 0.7 m), the ball never under the grass, and the
## camera never inside the human's robot. Passes when the match ends with no defect.

var vis_bad: Array = []
var vis_frames: int = 0
var prev: Array = []
var cam_min: float = 1e9
var ball_r: float = 0.3
var knocks_seen: int = 0


func _bot_setup(c) -> void:
	super._bot_setup(c)
	var m: Dictionary = ctx.read_json("match.json")
	ball_r = float((ctx.read_json(String(m["cartridge"])) as Dictionary)["game"]["puck"]["radius_m"])


func _bot_tick(frame: int) -> void:
	super._bot_tick(frame)
	if not ctx.root.has_meta(&"robot_probe"):
		return
	var all: Array = ctx.root.get_meta(&"robot_probe")
	vis_frames += 1
	for i: int in all.size():
		var p: Dictionary = all[i]
		if float(p["low"]) < -0.02:
			vis_bad.append([frame, i, "under the grass %.3f" % float(p["low"])])
		if absf(float(p["thigh"]) - 0.62) > 0.002 or absf(float(p["shin"]) - 0.62) > 0.002:
			vis_bad.append([frame, i, "bone length %.4f / %.4f" % [float(p["thigh"]), float(p["shin"])]])
		if float(p["foot_y"]) < 0.0:
			vis_bad.append([frame, i, "foot under the grass %.3f" % float(p["foot_y"])])
		if float(p["tip"]) > 1.0 and (prev.size() <= i or float((prev[i] as Dictionary)["tip"]) <= 1.0):
			knocks_seen += 1
		if prev.size() > i:
			var q: Dictionary = prev[i]
			var moved: bool = (p["root"] as Vector3).distance_to(q["root"]) > 2.0     # a restart's teleport: no pop to judge
			if not moved:
				for k: String in ["pitch", "roll", "tip"]:
					if absf(float(p[k]) - float(q[k])) > 0.21:
						vis_bad.append([frame, i, "%s pops %.3f rad" % [k, absf(float(p[k]) - float(q[k]))]])
				if (p["foot"] as Vector3).distance_to(q["foot"]) > 0.6:
					vis_bad.append([frame, i, "foot jumps %.2f m" % (p["foot"] as Vector3).distance_to(q["foot"])])
		for j: int in range(i + 1, all.size()):
			var o: Dictionary = all[j]
			if float(p["tip"]) == 0.0 and float(o["tip"]) == 0.0 and (p["pos"] as Vector2).distance_to(o["pos"]) < 0.7:
				vis_bad.append([frame, i, "drawn into robot %d (%.2f m)" % [j, (p["pos"] as Vector2).distance_to(o["pos"])]])
	var me: int = int(ctx.pack_state()["human"])
	if ctx.root.has_meta(&"robot_cam") and me < all.size():
		var eye: Vector3 = ctx.root.get_meta(&"robot_cam")
		var r: Vector3 = (all[me] as Dictionary)["root"]
		var h: float = Vector2(eye.x - r.x, eye.z - r.z).length()
		cam_min = minf(cam_min, h + maxf(0.0, eye.y - 1.6))
		if h < 0.9 and eye.y < 1.9:
			vis_bad.append([frame, me, "the camera is inside the robot (%.2f m off, %.2f m up)" % [h, eye.y]])
	if ctx.root.has_meta(&"robot_ball"):
		var b: Vector3 = ctx.root.get_meta(&"robot_ball")
		if b.y < ball_r - 0.02:
			vis_bad.append([frame, -1, "the ball under the grass (centre %.3f m)" % b.y])
	prev = all


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var ok: bool = bool(r["ok"]) and vis_bad.is_empty() and vis_frames > 600
	(r["metrics"] as Dictionary).erase("raw")
	r["metrics"]["visual"] = {"frames": vis_frames, "defects": vis_bad.size(), "first": vis_bad.slice(0, 12), "camera_clearance_min_m": cam_min, "knocks_seen": knocks_seen}
	return {"ok": ok, "summary": "%s; visual: %d defects in %d frames x %d robots, knocks drawn %d, camera clearance min %.2f m%s" % [String(r["summary"]), vis_bad.size(), vis_frames, prev.size(), knocks_seen, cam_min, (" first " + str(vis_bad[0])) if not vis_bad.is_empty() else ""],
		"frames": r["frames"], "metrics": r["metrics"]}
