extends Node
## Stair step 1, the gym (G-arsenal, night of 29-30 Nov 2026): one skater on empty ice under the game's own camera (the
## pack's gym: the `gym` action, the other nine parked), played through the pack's keys only. Three things are held:
##   tempo    the start from rest, the top speed, the sprint, the reverse stop and the stop button, read off the core's own
##            snapshot each frame, against thirdjam's rows (docs/research/hockey-teardown/PLAY.md section 1, measured by
##            the lab gym on the same core: `rinklab gym -cartridge=arsenal` prints the same 43 probe lines as hockey.regular)
##   answers  every key a person has in the gym (W A S D, Shift, Ctrl, the left and right button, Space, E) pressed from a
##            glide or a stand: the frames from the press to the first visible answer, either the body's motion (the
##            core's velocity turns or changes by more than ANSWER_MPS a frame) or the figure's pose (its bones move more
##            than ANSWER_POSE_M in total against the frame before, and more than twice what they moved in the six frames
##            before the press). Held: every key within 3 frames.
##   defects  every frame, thirdjam's figure as the eye sees it (rigs/skater/review/skater_defects.gd): no bone that
##            changes length, the skates and the blade against the ice, no pose that pops, the shaft clear of the legs;
##            held against the same counts of the house game hokej run through this same script (DEFECTS_PARITY: hokej's
##            own figure, same core, measured 29 Nov) with thirdjam's 5 % and one frame of slack.
## Boosts: the gym's ice is the cartridge's, so the mid-ice boosts lie there; a boost the skater crossed is named in the
## result and the rows it touched are not counted as tempo.

const DEFECTS := preload("res://rigs/skater/review/skater_defects.gd")
const ANSWER_MPS: float = 0.05
const ANSWER_POSE_M: float = 0.02
const KEYMAP: Dictionary = {"W": &"k_w", "A": &"k_a", "S": &"k_s", "D": &"k_d", "Shift": &"k_shift", "Ctrl": &"k_ctrl",
	"LMB": &"m_left", "RMB": &"m_right", "Space": &"k_space", "E": &"k_e"}
## First the skater is walked out of the boost lane (goto legs on the eight keys in the camera's frame, as hokej's gym hand
## steers) to a stop at about (-30, -15) facing +x, the lens behind him. Then the drill, in frames from that stop (t0):
## [from, to, keys held] (a "+" joins keys); each key-answer probe is a press on its own after a still or a glide.
const LEGS: Array = [Vector2(-20.0, -15.0), Vector2(-38.0, -15.0), Vector2(-30.0, -15.0)]
const DRILL: Array = [
	[30, 230, "W"],                  # the start from rest, then the top speed (to about x +7, z -15: off the lane)
	[230, 300, "S"],                 # the reverse stop
	[330, 332, "Space"], [370, 372, "E"], [410, 412, "LMB"], [450, 452, "RMB"], [490, 492, "Ctrl"],
	[530, 545, "A"], [575, 590, "D"],
	[620, 830, "S+Shift"],           # the sprint (S keeps the direction of the moment it was pressed: towards -x)
	[830, 960, "Ctrl"],              # the stop button from a sprint's glide
	[990, 994, "W"], [1030, 1033, "Shift"],
]
const END: int = 1070   # frames after t0
## hokej through this script (seed 1, 29 Nov 2026, the same drill from the same stop, hash 82f243e1adf997c7): what
## thirdjam's ported figure breaks on it ([frames, worst]). Not the eye's ideal: the house game's figure as it stands, the bar.
## The worst blade (16 cm under the ice) and the pops (100 degrees at the stick socket) come when the sprint's bar runs out
## and in the reverse stop: a defect of the shared figure (rigs/skater, cores/rink/view), reported, not this game's.
const DEFECTS_PARITY: Dictionary = {"blade": [206, -0.1643], "skates": [209, -0.09], "pop": [33, 100.59], "stick": [9, 0.0341], "puck": [65, 0.2517], "lengths": [0, 0.0]}

var ctx
var defects = DEFECTS.new()
var rows: Array = []
var trace: Array = []           # [frame, x, y, speed, sprinting, stamina, boost]
var pose_prev: Array = []
var pose_delta: Array = []      # per frame: the bones' total movement against the frame before (m)
var vel_prev := Vector2.ZERO
var vel_delta: Array = []       # per frame: |velocity change| (m/s)
var presses: Array = []         # [key, frame]
var held: String = ""
var boost_frames: Array = []
var done: bool = false
var fig_ok: bool = false
var leg: int = 0
var frame_end: int = -1
var shoot_left: int = 0
var t0: int = -1
var stopped_for: int = 0
var decided: int = -100
var steer_keys: String = ""


func _bot_setup(c) -> void:
	ctx = c


func _keys_at(f: int) -> String:
	var t: int = f - t0
	for d: Array in DRILL:
		if t >= int(d[0]) and t < int(d[1]):
			return String(d[2])
	return ""


## The walk out of the lane: goto legs, then the stop button until he stands; "" once t0 is set.
func _walk(frame: int, me: Dictionary, sn: Dictionary) -> String:
	var p: Vector2 = me["Pos"]
	var v: Vector2 = me["Vel"]
	if bool(me["bHasPuck"]) or shoot_left > 0:     # the puck goes first: a shot at the far net, so the drill is a free skater's
		ctx.input.set_aim(&"aim", Vector3(41.0, 0.0, 0.0), Vector2(1200.0, 360.0))
		shoot_left = 3 if shoot_left == 0 else shoot_left - 1
		return "LMB" if shoot_left > 1 else ""
	if leg < LEGS.size():
		var to: Vector2 = LEGS[leg] - p
		if to.length() < 1.5:
			leg += 1
			return steer_keys
		if frame - decided >= 6:
			var cy: float = deg_to_rad(float(ctx.pack_state()["cam_yaw"]))
			var w: Vector2 = to.normalized()
			var a: float = atan2(w.dot(Vector2(-sin(cy), cos(cy))), w.dot(Vector2(cos(cy), sin(cy))))
			var a8: float = roundf(a / (PI / 4.0)) * (PI / 4.0)
			steer_keys = "+".join(PackedStringArray(([] if cos(a8) <= 0.3 else ["W"]) + ([] if cos(a8) >= -0.3 else ["S"]) + ([] if sin(a8) <= 0.3 else ["D"]) + ([] if sin(a8) >= -0.3 else ["A"])))
			decided = frame
		return steer_keys
	if v.length() > 0.02:
		stopped_for = 0
		return "Ctrl"
	stopped_for += 1
	if stopped_for >= 30:
		t0 = frame
	return ""


func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.press(&"gym")
		return
	if frame == 1:
		ctx.input.release(&"gym")
	var sn: Variant = ctx.root.get_meta(&"rink_snap", {})
	if not (sn is Dictionary) or not (sn as Dictionary).has("Skaters"):
		return
	var hi: int = int(sn["HumanIndex"])
	var me: Dictionary = sn["Skaters"][hi]
	var v: Vector2 = me["Vel"]
	var boost: String = String((sn.get("Boosts", []) as Array)[hi]) if hi < (sn.get("Boosts", []) as Array).size() else ""
	if boost != "" and t0 >= 0:
		boost_frames.append(frame)
	trace.append([frame, snappedf((me["Pos"] as Vector2).x, 0.001), snappedf((me["Pos"] as Vector2).y, 0.001), snappedf(v.length(), 0.001),
		1 if bool(me["bSprinting"]) else 0, int(me["Stamina"]), boost])
	vel_delta.append((v - vel_prev).length())
	vel_prev = v
	# the figure
	var view = ctx.root.get_meta(&"rink_view", null)
	var fig = null
	if view != null and (view.figs as Array).size() > hi:
		fig = view.figs[hi]
	if fig != null:
		fig_ok = true
		var p: Array = []
		for b: int in range(TLRigSkaterPose.N):
			p.append(fig.bone_xf(b).origin)
		var d: float = 0.0
		if pose_prev.size() == p.size():
			for b: int in range(p.size()):
				d += ((p[b] as Vector3) - (pose_prev[b] as Vector3)).length()
		pose_delta.append(d)
		pose_prev = p
		var stick_busy: bool = false
		for pr: Array in presses:
			if String(pr[0]) in ["LMB", "RMB", "Space", "E"] and frame - int(pr[1]) < 45:
				stick_busy = true
		var r: Dictionary = defects.measure(fig, not stick_busy and not bool(me["IsDown"]), not bool(me["IsDown"]))
		r["f"] = frame
		if t0 >= 0:
			rows.append(r)                         # the drill's frames only (the walk out of the lane differs by spawn)
	else:
		pose_delta.append(0.0)
	if t0 < 0:
		var wk: String = _walk(frame, me, sn)
		for k: String in KEYMAP:
			if wk.split("+").has(k):
				ctx.input.press(KEYMAP[k])
			else:
				ctx.input.release(KEYMAP[k])
		held = ""
		return
	if frame - t0 >= END:
		for k: String in KEYMAP:
			ctx.input.release(KEYMAP[k])
		done = true
		return
	var want: String = _keys_at(frame)
	for k: String in KEYMAP:
		var on: bool = want.split("+").has(k)
		var was: bool = held.split("+").has(k)
		if on and not was:
			presses.append([k, frame])
		if on:
			ctx.input.press(KEYMAP[k])
		else:
			ctx.input.release(KEYMAP[k])
	held = want


## The frames from a press (sent on frame f, seen by the core on its next step) to its first visible answer.
func _answer(f: int) -> int:
	var i0: int = f - 1   # trace index of frame f (trace starts at frame 1)
	if i0 < 7 or i0 >= pose_delta.size():
		return -1
	var base_pose: float = 0.0
	var base_vel: float = 0.0
	for j: int in range(i0 - 6, i0):
		base_pose = maxf(base_pose, float(pose_delta[j]))
		base_vel = maxf(base_vel, float(vel_delta[j]))
	for dt: int in range(0, 12):
		var j: int = i0 + dt
		if j >= pose_delta.size():
			break
		if float(vel_delta[j]) > maxf(ANSWER_MPS, base_vel * 2.0):
			return dt
		if float(pose_delta[j]) > maxf(ANSWER_POSE_M, base_pose * 2.0):
			return dt
	return 99


func _bot_done() -> bool:
	if done and frame_end < 0:
		frame_end = int(ctx.frame)
	return done


func _row(f0: int, f1: int) -> Array:
	return trace.filter(func(t: Array) -> bool: return int(t[0]) - t0 >= f0 and int(t[0]) - t0 < f1)


func _bot_result() -> Dictionary:
	# tempo
	var start: Array = _row(30, 230)
	var top: float = 0.0
	for t: Array in start:
		top = maxf(top, float(t[3]))
	var f95: int = -1
	var dist: float = 0.0
	var f10: int = -1
	var f30: int = -1
	for i: int in range(1, start.size()):
		dist += Vector2(float(start[i][1]) - float(start[i - 1][1]), float(start[i][2]) - float(start[i - 1][2])).length()
		if f95 < 0 and float(start[i][3]) >= 0.95 * 12.65:
			f95 = int(start[i][0]) - t0 - 30
		if f10 < 0 and dist >= 10.0:
			f10 = int(start[i][0]) - t0 - 30
		if f30 < 0 and dist >= 30.0:
			f30 = int(start[i][0]) - t0 - 30
	var rev: Array = _row(230, 300)
	var v0: float = float(rev[0][3]) if rev.size() > 0 else 0.0
	var f_stop: int = -1
	var stop_m: float = 0.0
	for i: int in range(1, rev.size()):
		if f_stop >= 0:
			break
		stop_m += Vector2(float(rev[i][1]) - float(rev[i - 1][1]), float(rev[i][2]) - float(rev[i - 1][2])).length()
		if float(rev[i][3]) < 0.3:
			f_stop = int(rev[i][0]) - t0 - 230
	var spr: Array = _row(620, 830)
	var spr_top: float = 0.0
	var spr_frames: int = 0
	for t: Array in spr:
		spr_top = maxf(spr_top, float(t[3]))
		if spr_frames == 0 and int(t[5]) <= 0:
			spr_frames = int(t[0]) - t0 - 620
	# spr_frames: the frames of the sprint segment until the bar is empty (Stamina 0)
	var brk: Array = _row(830, 960)
	var bv0: float = float(brk[0][3]) if brk.size() > 0 else 0.0
	var bv1s: float = float(brk[60][3]) if brk.size() > 60 else -1.0
	var tempo: Dictionary = {
		"top_mps": [snappedf(top, 0.01), 12.65], "f_to_95pct_top": [f95, 36], "f_to_10m": [f10, 64], "f_to_30m": [f30, 159],
		"reverse_stop_f": [f_stop, 29], "reverse_stop_m": [snappedf(stop_m, 0.01), 2.97], "reverse_v0_mps": [snappedf(v0, 0.01), 12.65],
		"sprint_top_mps": [snappedf(spr_top, 0.01), 14.55], "sprint_frames_of_bar": [spr_frames, 180],
		"brake_v0_mps": [snappedf(bv0, 0.01), -1], "brake_v_after_1s": [snappedf(bv1s, 0.01), -1]}
	var bad_tempo: Array = []
	for k: String in ["top_mps", "f_to_95pct_top", "f_to_10m", "f_to_30m", "reverse_stop_f", "reverse_stop_m", "sprint_top_mps", "sprint_frames_of_bar"]:
		var got: float = float(tempo[k][0])
		var ref: float = float(tempo[k][1])
		var frames_row: bool = k.begins_with("f_") or k.ends_with("_f") or k.contains("frames")
		if got < 0.0 or (absf(got - ref) > 2.0 if frames_row else absf(got - ref) > 0.1 * ref):
			bad_tempo.append("%s %s (thirdjam %s)" % [k, str(tempo[k][0]), str(tempo[k][1])])
	# answers
	var ans: Dictionary = {}
	var late: Array = []
	for pr: Array in presses:
		var k: String = String(pr[0])
		if ans.has(k):
			continue
		var a: int = _answer(int(pr[1]))
		ans[k] = a
		if a < 0 or a > 3:
			late.append("%s %d f" % [k, a])
	# defects
	var verdict: Dictionary = DEFECTS.judge(rows)
	var bad_defects: String = ""
	var lengths_frames: int = int(verdict["broken"]["lengths"]["frames"])
	if not DEFECTS_PARITY.is_empty():
		bad_defects = DEFECTS.gate(verdict, DEFECTS_PARITY)
	elif lengths_frames > 0:
		bad_defects = "a bone changes length on %d frames" % lengths_frames
	var counts: Dictionary = {}
	for c: String in verdict["broken"]:
		counts[c] = [int(verdict["broken"][c]["frames"]), verdict["broken"][c]["worst"]]
	var boost_note: String = "no boost crossed" if boost_frames.is_empty() else "a boost on frames %d..%d" % [int(boost_frames[0]), int(boost_frames[-1])]
	var ok: bool = done and fig_ok and bad_tempo.is_empty() and late.is_empty() and bad_defects == "" and t0 > 0 and frame_end - t0 >= END
	return {"ok": ok, "summary": "tempo %s; answers %s; defects %s; %s" % ["ok" if bad_tempo.is_empty() else "OFF: " + ", ".join(bad_tempo),
		JSON.stringify(ans) + ("" if late.is_empty() else " LATE: " + ", ".join(late)), JSON.stringify(counts) + ("" if bad_defects == "" else " BROKEN: " + bad_defects), boost_note],
		"tempo": tempo, "answers": ans, "defects": verdict, "boost_frames": boost_frames.size(), "t0": t0, "deep": rows.filter(func(r: Dictionary) -> bool: return bool(r["on_ice"]) and float(r["blade"]) < -0.05).map(func(r: Dictionary) -> Array: return [int(r["f"]) - t0, r["blade"], _keys_at(int(r["f"]))]), "frames": int(ctx.frame), "start_at": trace[t0 - 1].slice(1, 3) if t0 > 0 and t0 - 1 < trace.size() else []}
