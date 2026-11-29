extends Node
## Step 3, contact: staged kart-against-kart scenes (data/scenes.json), each hit's frame timeline written and held.
##   bump:   frame 0 the contact (sparks, clang, squash); the victim thrown at least 0.8x the closing speed and lifted
##           off the deck within 3 frames, its keys dead for the stun (30 frames), back when it is down again; the
##           attacker keeps 75 % of its speed and its keys.
##   demo:   frame 0 the contact at supersonic speed (2200 uu/s, RL's): the victim gone (drawn nowhere from frame 1),
##           back at its own end at frame 180 (RL: 3 s) with 33 boost; the attacker keeps its speed.
##   soft and mate: no bump under 400 uu/s of closing speed, none between mates; the bodies never pass through.
## The eye (support/eye.gd) on every frame.

const Eye := preload("support/eye.gd")
var ctx
var eye
var plan: Array = [
	["bump_side", 90, [[0, 90, "forward"]]],
	["demo", 240, [[0, 240, "forward"], [0, 240, "boost"]]],
	["soft", 90, []],
	["mate", 90, [[0, 90, "forward"]]],
	["bumped", 160, [[50, 160, "forward"], [50, 160, "right"]]],
]
var at: int = 0
var start: int = -1
var log: Array = []
var rows: Array = []
var timelines: Dictionary = {}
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
	var by: Dictionary = {}
	for c: Dictionary in s["cars"]:
		by[c["id"]] = c
	var shown: Dictionary = {}
	for id: String in ["p1", "mint_1", "red_2"]:
		var v: Node3D = ctx.root.find_child("Kart_" + id, true, false)
		shown[id] = v != null and v.visible
	log.append({"t": t, "cars": by, "events": s["events"], "shown": shown})
	if t >= int(d[1]):
		_score(str(d[0]))
		ctx.input.release_all()
		at += 1
		start = -1
		if at >= plan.size():
			done = true


func _row(name: String, ok: bool, detail: String) -> void:
	rows.append({"name": name, "ok": ok, "detail": detail})


func _event(kind: String) -> Array:
	for i: int in log.size():
		if int(log[i]["t"]) < 0:
			continue
		for e: Dictionary in log[i]["events"]:
			if e["type"] == kind:
				return [i, e]
	return [-1, {}]


func _speed(c: Dictionary) -> float:
	return Vector3(c["vx"], c["vy"], c["vz"]).length()


func _score(sc: String) -> void:
	match sc:
		"bump_side", "bumped":
			var hit: Array = _event("bump")
			var i: int = hit[0]
			if i < 1:
				_row(sc + ": a bump", false, "no bump event")
				return
			var e: Dictionary = hit[1]
			var att: String = e["attacker"]
			var vic: String = e["victim"]
			var closing: float = float(e["closing"])
			var vb: float = _speed(log[i]["cars"][vic])
			var ab: float = _speed(log[i - 1]["cars"][att])
			var aa: float = _speed(log[i]["cars"][att])
			var up_f: int = 99
			var down_f: int = 99
			var stun_end: int = 99
			var keys_back: int = 99
			for j: int in range(i, log.size()):
				var c: Dictionary = log[j]["cars"][vic]
				if up_f == 99 and float(c["y"]) > 0.02:
					up_f = j - i
				if up_f != 99 and down_f == 99 and bool(c["ground"]):
					down_f = j - i
				if stun_end == 99 and int(c["stun_f"]) == 0:
					stun_end = j - i
				if keys_back == 99 and j > i and ((c["did"] as Array).has("throttle") or (c["did"] as Array).has("steer")):
					keys_back = j - i
			timelines[sc] = {"contact_f": 0, "victim_lifted_f": up_f, "victim_down_f": down_f, "stun_over_f": stun_end,
				"victim_keys_back_f": keys_back if vic == "p1" else -1, "closing_uu_s": snappedf(closing / 0.016, 1),
				"victim_speed_x_closing": snappedf(vb / closing, 0.01), "attacker_kept": snappedf(aa / maxf(ab, 0.01), 0.01)}
			_row(sc + ": the victim thrown", vb >= 0.8 * closing, "%.2f x the closing speed" % (vb / closing))
			_row(sc + ": lifted within 3 frames", up_f <= 3, "frame %d" % up_f)
			_row(sc + ": the stun is 30 frames", stun_end == 30, "over at frame %d" % stun_end)
			_row(sc + ": the attacker keeps 75 %", absf(aa / maxf(ab, 0.01) - 0.75) < 0.08, "%.2f" % (aa / maxf(ab, 0.01)))
			if vic == "p1":
				_row(sc + ": p1's keys dead in the stun, back when down", keys_back >= 30 and keys_back <= maxi(down_f, 30) + 2,
					"keys answer again at frame %d (down at %d)" % [keys_back, down_f])
		"demo":
			var hit2: Array = _event("demo")
			var i2: int = hit2[0]
			if i2 < 1:
				_row("demo: a demolition", false, "no demo event")
				return
			var e2: Dictionary = hit2[1]
			var vic2: String = e2["victim"]
			var gone: int = 99
			for j: int in range(i2, log.size()):
				if not bool(log[j]["shown"][vic2]):
					gone = j - i2
					break
			var back: Array = _event("respawn")
			var back_f: int = int(back[0]) - i2 if int(back[0]) >= 0 else 99
			var a0: float = _speed(log[i2 - 1]["cars"]["p1"])
			var a1: float = _speed(log[i2]["cars"]["p1"])
			timelines["demo"] = {"contact_f": 0, "victim_gone_f": gone, "respawn_f": back_f, "attacker_kept": snappedf(a1 / a0, 0.01),
				"attacker_speed_uu_s": snappedf(a0 / 0.016, 1)}
			_row("demo: the victim gone by frame 1", gone <= 1, "frame %d" % gone)
			_row("demo: back at frame 180 (RL 3 s)", back_f == 180, "frame %d" % back_f)
			_row("demo: the attacker keeps its speed", a1 / a0 > 0.95, "%.2f" % (a1 / a0))
			if int(back[0]) >= 0:
				var rc: Dictionary = log[int(back[0])]["cars"][vic2]
				_row("demo: respawned at its own end with 33 boost", absf(float(rc["z"])) > 60.0 and absf(float(rc["boost"]) - 33.3) < 1.0,
					"z %.1f boost %.1f" % [rc["z"], rc["boost"]])
		"soft", "mate":
			var b: Array = _event("bump")
			var dm: Array = _event("demo")
			_row(sc + ": no bump", int(b[0]) < 0 and int(dm[0]) < 0, "bump at %d" % int(b[0]))


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var bad: Array = []
	for r: Dictionary in rows:
		if not r["ok"]:
			bad.append("%s (%s)" % [r["name"], r["detail"]])
	var e: Dictionary = eye.result()
	return {"ok": bad.is_empty() and bool(e["ok"]) and rows.size() >= 15, "summary": "rows %d (off: %s), eye %s" % [rows.size(), "; ".join(bad),
		"ok" if e["ok"] else ", ".join(e["fails"])], "rows": rows, "timelines": timelines, "eye": e}
