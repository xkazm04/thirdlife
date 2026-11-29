extends Node
## Stair step 3, contact (lane G-robot): the gym's robot against the parked opponents (standing bodies where the match left
## them), each hit staged through the keys with its frame timeline written and held (data/contact_rows.json):
##   bump    RMB at drive speed into a standing robot: Rocket League's bump (he is shoved, nobody falls)
##   demo    RMB with the boost on: Rocket League's demolition (he goes down for about 3 s, then gets up)
##   shove   LMB close in, no ball: the shove (a stumble, not a fall)
##   (the tackle, Space at a robot holding the ball, is read in a whole match: tests/bot_match_visual.gd; a parked robot
##   in the gym holds a loose ball for ever, and the gym's faceoff lays out his own mates round the ball)
## Each timeline: the press, the wind-up (the sim's CheckWindupLeft / LiftWindupLeft), the impact (the first frame the
## victim's sim answers: knocked, stumbling or shoved over 1 m/s), the reaction (the drawn fall reaching 1.3 rad, lying,
## the drawn rise back to standing) and when both answer their keys again.

const KEY: Dictionary = {"W": &"k_w", "S": &"k_s", "A": &"k_a", "D": &"k_d", "+": &"k_shift"}
const SCENES: Array = ["bump", "demo", "shove"]   # the tackle needs a carrier: read in a whole match (tests/bot_match_visual.gd)

var ctx
var rows: Dictionary
var scene: int = 0
var t0: int = 0
var done: bool = false
var decided: int = -100
var keys: String = ""
var rec: Dictionary = {}
var st: Dictionary = {}          # the scene's own notes
var victim: int = -1
var used: Array = []             # victims already hit (a fallen one is not hit twice)
var trace: Array = []


func _bot_setup(c) -> void:
	ctx = c
	ctx.root.set_meta(&"robot_probe_on", true)   # the pack exports the robots' points for this test
	rows = ctx.read_json("contact_rows.json")


func _keys_toward(s: Dictionary, to: Vector2) -> String:
	if to.length() < 0.3:
		return ""
	var want: Vector2 = to.normalized()
	var cy: float = deg_to_rad(float(s["cam_yaw"]))
	var a: float = atan2(want.dot(Vector2(-sin(cy), cos(cy))), want.dot(Vector2(cos(cy), sin(cy))))
	var a8: float = roundf(a / (PI / 4.0)) * (PI / 4.0)
	return ("W" if cos(a8) > 0.3 else "") + ("S" if cos(a8) < -0.3 else "") + ("D" if sin(a8) > 0.3 else "") + ("A" if sin(a8) < -0.3 else "")


func _drive(frame: int, s: Dictionary, to: Vector2, sprint: bool, every: int = 4) -> void:
	if frame - decided >= every:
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
	st = {}
	decided = -100
	ctx.input.release_all()


## The nearest standing opponent not yet hit, at least `min_d` metres away (a run-up).
func _pick(all: Array, me: int, min_d: float) -> int:
	var my: Vector2 = all[me]["sim"]["pos"]
	var best: int = -1
	var bd: float = 1e9
	for i: int in all.size():
		var sim: Dictionary = all[i]["sim"]
		if i == me or int(sim["team"]) == int(all[me]["sim"]["team"]) or used.has(i) or int(sim["knock"]) > 0:
			continue
		var d: float = my.distance_to(sim["pos"])
		if d >= min_d and d < bd:
			bd = d
			best = i
	return best


## A hit's timeline: press at `press`, wind-up while cw/lw > 0, the impact and the victim's reaction.
func _timeline(frame: int, all: Array, me: int, key: String) -> void:
	var mine: Dictionary = all[me]["sim"]
	var vs: Dictionary = all[victim]["sim"]
	var vp: Dictionary = all[victim]
	var age: int = frame - int(st["press"])
	if int(mine["cw"]) > 0 or int(mine["lw"]) > 0:
		st["windup"] = maxi(int(st.get("windup", 0)), age)
	var shoved: bool = (vs["vel"] as Vector2).length() > 1.0
	if not st.has("impact") and (int(vs["knock"]) > 0 or int(vs["stumble"]) > 0 or shoved):
		st["impact"] = age
		st["victim_knock_frames"] = int(vs["knock"])
		st["victim_stumble_frames"] = int(vs["stumble"])
		st["closing_mps"] = float(st.get("closing", 0.0))
	if st.has("impact"):
		if float(vp["tip"]) >= 1.3 and not st.has("fallen_drawn"):
			st["fallen_drawn"] = age - int(st["impact"])
		if st.has("fallen_drawn") and float(vp["tip"]) == 0.0 and not st.has("up_drawn"):
			st["up_drawn"] = age - int(st["impact"])
		if st.has("fallen_drawn") and int(vs["knock"]) == 0 and not st.has("knock_end"):
			st["knock_end"] = age - int(st["impact"])
		if int(mine["knock"]) > 0:
			st["self_down"] = true
	var wait: int = 260 if st.has("fallen_drawn") else 90
	if age >= wait or age > 300:
		var r: Dictionary = {"press_frame": int(st["press"]), "press_to_impact": int(st.get("impact", -1)), "windup": int(st.get("windup", 0)), "closing_mps": float(st.get("closing", 0.0)),
			"victim_down": int(st.get("victim_knock_frames", 0)) > 0 or st.has("fallen_drawn"), "victim_knock_frames": int(st.get("victim_knock_frames", 0)),
			"victim_stumble_frames": int(st.get("victim_stumble_frames", 0)), "fall_drawn_frames": int(st.get("fallen_drawn", -1)),
			"up_drawn_frames": int(st.get("up_drawn", -1)), "knock_end_frames": int(st.get("knock_end", -1)), "self_down": bool(st.get("self_down", false))}
		rec[key] = r
		used.append(victim)
		_next(frame)


func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.press(&"contact")
		return
	if not ctx.root.has_meta(&"robot_probe"):
		return
	var s: Dictionary = ctx.pack_state()
	var all: Array = ctx.root.get_meta(&"robot_probe")
	var me: int = int(s["human"])
	if not (all[me] as Dictionary).has("sim"):
		return
	var my := Vector2(float(s["x"]), float(s["y"]))
	if scene >= SCENES.size() or frame > 7000:
		done = true
		ctx.input.release_all()
		return
	var name: String = String(SCENES[scene])
	var age: int = frame - t0
	if frame % 3 == 0:
		trace.append([frame, scene, snappedf(my.x, 0.01), snappedf(my.y, 0.01), snappedf(float(s["speed"]), 0.01), victim, int(s["carrier"])])
	match name:
		"bump", "demo", "shove":
			if victim < 0 or not st.has("aimed"):
				victim = _pick(all, me, 18.0 if name == "demo" else (6.0 if name == "bump" else 0.0))   # the demo: a straight 18 m run-up with the boost
				st["aimed"] = true
				if victim < 0:
					rec[name] = {"failed": "no standing opponent to hit"}
					_next(frame)
					return
			var vpos: Vector2 = all[victim]["sim"]["pos"]
			var d: float = my.distance_to(vpos)
			_aim(vpos)
			if st.has("press"):
				ctx.input.release(&"m_right" if name != "shove" else &"m_left")
				if int(frame - int(st["press"])) == 1 and name != "shove":
					ctx.input.release(&"m_right")
				_drive(frame, s, vpos, name == "demo", 2)
				if frame - int(st["press"]) > 20:
					ctx.input.release_all()
				_timeline(frame, all, me, name)
				return
			if name == "shove":
				_drive(frame, s, vpos, false, 2)
				if d < 1.5:
					ctx.input.release_all()
					_aim(vpos)
					ctx.input.press(&"m_left")
					st["press"] = frame
					st["closing"] = float(s["speed"])
				return
			_drive(frame, s, vpos, name == "demo", 2)
			if d < (2.4 if name == "demo" else 1.9):
				ctx.input.press(&"m_right")
				st["press"] = frame
				st["closing"] = float(s["speed"])
			if age > 900:
				rec[name] = {"failed": "never reached him"}
				_next(frame)
		"fetch":
			var ball := Vector2(float(s["puck_x"]), float(s["puck_y"]))
			_aim(ball)
			_drive(frame, s, ball, false)
			if int(s["carrier"]) == me:
				_next(frame)
			elif int(s["carrier"]) >= 0 and int(all[int(s["carrier"])]["sim"]["team"]) != int(all[me]["sim"]["team"]):
				victim = int(s["carrier"])               # a parked opponent already holds it: tackle him
				scene += 1
				_next(frame)
			elif age > 900:
				rec["tackle"] = {"failed": "never got the ball to feed"}
				scene = SCENES.size()
		"feed":
			if victim < 0 or not st.has("aimed"):
				used.clear()                                  # any standing opponent will do: the hits are over
				victim = _pick(all, me, 0.0)
				st["aimed"] = true
			var vpos2: Vector2 = all[victim]["sim"]["pos"]
			_aim(vpos2)
			var dd: float = my.distance_to(vpos2)
			if dd > 7.0 and not st.has("kicked"):
				_drive(frame, s, vpos2, false)
			elif not st.has("kicked"):
				ctx.input.release_all()
				_aim(vpos2)
				ctx.input.press(&"m_left")
				st["kicked"] = frame
			elif frame == int(st["kicked"]) + 2:
				ctx.input.release(&"m_left")
			if bool(all[victim]["sim"]["has"]) or int(s["carrier"]) == victim:
				_next(frame)
			elif st.has("kicked") and frame - int(st["kicked"]) > 120:
				st.erase("kicked")                        # missed him: fetch and feed again
				scene -= 2
				_next(frame)
			elif age > 1200:
				rec["tackle"] = {"failed": "could not give him the ball"}
				scene = SCENES.size()
		"tackle":
			var vp3: Vector2 = all[victim]["sim"]["pos"]
			var ball3 := Vector2(float(s["puck_x"]), float(s["puck_y"]))
			_aim(ball3)
			if not st.has("press"):
				_drive(frame, s, ball3, false, 2)
				st["carrier_before"] = int(s["carrier"])
				if my.distance_to(ball3) < 1.6:
					ctx.input.press(&"k_space")
					st["press"] = frame
				elif age > 600:
					rec["tackle"] = {"failed": "never reached him"}
					_next(frame)
				return
			ctx.input.release(&"k_space")
			var ag: int = frame - int(st["press"])
			var pr: int = int(all[me]["sim"]["poke_res"])
			if pr != 0 and not st.has("result"):
				st["result"] = pr
				st["result_at"] = ag
			if int(s["carrier"]) == me and not st.has("won"):
				st["won"] = ag
			if ag >= 45:
				rec["tackle"] = {"poke_result": int(st.get("result", 0)), "result_frames": int(st.get("result_at", -1)), "ball_his_frames": int(st.get("won", -1)),
					"from_m": vp3.distance_to(my), "carrier_before": int(st.get("carrier_before", -9)),
					"held_by_opponent": int(st.get("carrier_before", -9)) >= 0 and int(all[int(st.get("carrier_before", 0))]["sim"]["team"]) != int(all[me]["sim"]["team"])}
				_next(frame)


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var out: Array = []
	for band: Array in rows["bands"]:
		var v: Variant = _dig(rec, String(band[0]))
		if v is bool:
			v = 1.0 if v else 0.0
		if v == null or float(v) < float(band[1]) or float(v) > float(band[2]):
			out.append("%s=%s not in [%s, %s]" % [band[0], str(v), str(band[1]), str(band[2])])
	return {"ok": done and out.is_empty(), "summary": "%s; out of band %s" % [JSON.stringify(rec), str(out)], "frames": ctx.frame,
		"metrics": {"rows": rec, "raw": {"trace": trace}}}


static func _dig(d: Dictionary, path: String) -> Variant:
	var v: Variant = d
	for k: String in path.split("."):
		if not (v is Dictionary) or not (v as Dictionary).has(k):
			return null
		v = (v as Dictionary)[k]
	return v
