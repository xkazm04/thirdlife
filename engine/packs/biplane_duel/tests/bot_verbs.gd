extends Node
## Step 5, the defensive verbs pay: the ACE sits 25 m on your tail (drill_tail, her mind on) and you answer with one verb.
##   none    fly straight: she hits you, and she stays behind you.
##   roll    Q each time her guns are hot and the bar allows: fewer of her rounds hit than with no answer.
##   brake   CTRL held 3 s: fewer of her rounds hit than with no answer.
##   loop    E at once: fewer of her rounds hit than with no answer.
## Also measured (not held): a reversal = the tail is broken and the places swapped: she is ahead of you (within 80 m and 45 degrees of your nose)
## and her nose is off you (more than 60 degrees), at some frame of the scene.

var ctx
var i := 0
var t0 := 0
var rows := {}
var cur := {}
var done := false

const SCENES := ["none", "roll", "brake", "loop"]
const LEN := 300


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if done:
		return
	if frame == 1:
		ctx.input.tap(&"level_3")
		return
	if frame == 4:
		_begin()
		return
	if frame < 5:
		return
	var k := frame - t0
	if k >= 0:
		_play(SCENES[i], k)
	if k >= LEN:
		rows[SCENES[i]] = cur
		i += 1
		if i >= SCENES.size():
			done = true
			return
		_begin()


func _begin() -> void:
	ctx.input.release_all()
	ctx.input.tap(&"drill_tail")
	t0 = ctx.frame + 3
	cur = {"taken": 0, "reversed_k": -1, "rolls": 0, "loops": 0}


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _play(name: String, k: int) -> void:
	var s: Dictionary = ctx.pack_state()
	var me: Dictionary = s["you"]
	var rv: Dictionary = s["rival"]
	if k == 0:
		cur["c0"] = (rv["counts"] as Dictionary).duplicate()
		cur["m0"] = (me["counts"] as Dictionary).duplicate()
	cur["taken"] = int(rv["counts"]["hits"]) - int(cur["c0"]["hits"])
	cur["rolls"] = int(me["counts"]["rolls"]) - int(cur["m0"]["rolls"])
	cur["loops"] = int(me["counts"]["loops"]) - int(cur["m0"]["loops"])
	var rel: Vector3 = _v3(rv["pos"]) - _v3(me["pos"])
	var on_me: float = rad_to_deg(_v3(rv["fwd"]).angle_to(-rel))
	if int(cur["reversed_k"]) < 0 and rel.length() < 80.0 and rad_to_deg(_v3(me["fwd"]).angle_to(rel)) < 45.0 and on_me > 60.0 and me["state"] == "fly":
		cur["reversed_k"] = k
	if k % 20 == 0:
		var along: float = rel.dot(_v3(me["fwd"]))
		cur["trace"] = cur.get("trace", []) + [[k, snappedf(rel.length(), 0.1), snappedf(along, 0.1), int(on_me), snappedf(float(me["speed"]), 0.1), snappedf(float(rv["speed"]), 0.1), String(s["brain"])]]
	match name:
		"roll":
			if int(rv["gun_cool"]) > 0 and me["state"] == "fly" and float(me["energy"]) >= 25.0:
				ctx.input.tap(&"roll")
		"brake":
			if k == 0:
				ctx.input.press(&"brake")
			if k == 180:
				ctx.input.release(&"brake")
		"loop":
			if k == 10:
				ctx.input.tap(&"loop")


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var f: Array = []
	var n: Dictionary = rows.get("none", {})
	var r: Dictionary = rows.get("roll", {})
	var b: Dictionary = rows.get("brake", {})
	var l: Dictionary = rows.get("loop", {})
	if int(n.get("taken", 0)) < 5:
		f.append("none: she hit only %d (the scene is not live)" % int(n.get("taken", 0)))
	if int(n.get("reversed_k", -1)) >= 0:
		f.append("none: she ended in front with no answer (k %d)" % int(n.get("reversed_k", -1)))
	if int(r.get("taken", 99)) >= int(n.get("taken", 0)):
		f.append("roll: %d hits taken, not fewer than %d with no answer" % [int(r.get("taken", 99)), int(n.get("taken", 0))])
	# measured, not required: the ACE does not fly into a braking or looping plane (she breaks away inside 15 m), so the
	# places rarely swap; what the verb must buy is fewer of her rounds in you
	if int(b.get("taken", 99)) >= int(n.get("taken", 0)):
		f.append("brake: %d hits taken, not fewer than %d with no answer" % [int(b.get("taken", 99)), int(n.get("taken", 0))])
	if int(l.get("taken", 99)) >= int(n.get("taken", 0)):
		f.append("loop: %d hits taken, not fewer than %d with no answer" % [int(l.get("taken", 99)), int(n.get("taken", 0))])
	var m := {"none_taken": n.get("taken", -1), "roll_taken": r.get("taken", -1), "rolls": r.get("rolls", 0), "brake_taken": b.get("taken", -1),
		"brake_reversed_s": snappedf(float(b.get("reversed_k", -1)) / 60.0, 0.01), "loop_taken": l.get("taken", -1), "loop_reversed_s": snappedf(float(l.get("reversed_k", -1)) / 60.0, 0.01)}
	var ok: bool = done and f.is_empty()
	return {"ok": ok, "summary": ("verbs pay against the ACE: her hits in 5 s: no answer %d, roll %d (%d rolls), brake %d, loop %d; places swapped: brake %.2f s, loop %.2f s (-0.02 = never)" % [int(m["none_taken"]), int(m["roll_taken"]), int(m["rolls"]), int(m["brake_taken"]), int(m["loop_taken"]), float(m["brake_reversed_s"]), float(m["loop_reversed_s"])]) if ok else "verbs FAIL: " + "; ".join(f) + " " + str(m),
		"metrics": m, "trace_brake": b.get("trace", []), "trace_loop": l.get("trace", []), "frames": ctx.frame}
