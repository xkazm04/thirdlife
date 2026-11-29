extends "support/pilot.gd"
## The play camera as a player meets it: a one-minute round through a regular hand at pro, and on every live frame
## where the ball and the player's kart fall in the picture (16:9, the play view's own lens). Ball cam on: the ball is
## in the picture at least 90 % of the live frames, out of it at most 2 s at a time (a ball high over the kart leaves the
## top: the kart is kept in first); the kart in the picture 99 % of the time.

var cam: Camera3D = null
var live_frames: int = 0
var ball_in: int = 0
var kart_in: int = 0
var gap: int = 0
var worst_gap: int = 0
var ball_px_sum: float = 0.0
var misses: Array = []
var ball_misses: Array = []


func _init() -> void:
	rung = "pro"
	hand_profile = "regular"


func _hooks() -> void:
	super._hooks()
	ctx.input.tap(&"t_minute")


## In the picture: the point in the lens's own frame falls inside its vertical angle and the picture's 16:9 width.
func _inside(p: Vector3) -> bool:
	var l: Vector3 = cam.global_transform.affine_inverse() * p
	if l.z >= -0.1:
		return false
	var tv: float = tan(deg_to_rad(cam.fov) * 0.5)
	var th: float = tv * ctx.cameras.aspect()
	return absf(l.y / -l.z) <= tv and absf(l.x / -l.z) <= th


func _bot_tick(frame: int) -> void:
	super._bot_tick(frame)
	var s: Dictionary = ctx.pack_state()
	if s.is_empty() or s["phase"] != "live" or not started:
		return
	if cam == null:
		cam = ctx.cameras.view(&"play")
	if not bool(s["ball_cam"]):
		return
	live_frames += 1
	var b: Dictionary = s["ball"]
	var me: Dictionary = s["cars"][0]
	var bin: bool = _inside(Vector3(b["x"], b["y"], b["z"]))
	if bin:
		ball_in += 1
		gap = 0
	else:
		gap += 1
		worst_gap = maxi(worst_gap, gap)
		if gap % 20 == 1 and ball_misses.size() < 12:
			var l: Vector3 = cam.global_transform.affine_inverse() * Vector3(b["x"], b["y"], b["z"])
			ball_misses.append([frame, snappedf(l.x, 0.1), snappedf(l.y, 0.1), snappedf(l.z, 0.1), snappedf(float(b["y"]), 0.1)])
	var kp := Vector3(me["x"], float(me["y"]) + 0.6, me["z"])
	if int(me["demo_f"]) > 0 or _inside(kp):
		kart_in += 1
	elif misses.size() < 12:
		var l: Vector3 = cam.global_transform.affine_inverse() * kp
		misses.append([frame, snappedf(l.x, 0.1), snappedf(l.y, 0.1), snappedf(l.z, 0.1), snappedf(float(me["y"]), 0.1), bool(me["ground"])])


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var bs: float = float(ball_in) / maxf(live_frames, 1)
	var ks: float = float(kart_in) / maxf(live_frames, 1)
	r["ok"] = r["ok"] and live_frames > 3000 and bs >= 0.9 and worst_gap <= 120 and ks >= 0.99
	r["camera"] = {"live_frames": live_frames, "ball_in_picture": snappedf(bs, 0.001), "longest_ball_gap_f": worst_gap, "kart_in_picture": snappedf(ks, 0.001), "kart_misses": misses, "ball_misses": ball_misses}
	r["summary"] = "%s; ball in the picture %.1f %% (longest gap %d f), kart %.1f %%" % [r["summary"], bs * 100.0, worst_gap, ks * 100.0]
	return r
