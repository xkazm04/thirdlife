extends Node
## Step 2, the object: the shot. Staged scenes with expected results, through the real keys:
##   ahead         Vesper 60 m ahead, straight and level; SPACE held 1 s: the first hit lands after the flight time
##                 (60 m at 150 m/s closing = 24 frames +- 4) and nearly every round hits.
##   far           Vesper 210 m ahead: the rounds die at 1 s (180 m) and never reach her.
##   cross_nolead  she crosses 80 m ahead at 90 degrees; one round fired when she is ON the cross: it misses
##                 (she has flown on 13 m by the time it gets there).
##   cross_lead    the same crossing; one round fired when the LEAD RING sits on the cross: it hits.
##   dodge         she sits 50 m on your tail with her trigger held: rounds hit you; a barrel roll (Q): no round hits
##                 you from its 3rd to its 26th frame, and the screen counts the dodged ones.

var ctx
var i := 0
var t0 := 0
var rows := {}
var cur := {}
var done := false
var fired := false

const SCENES := [["ahead", "drill_ahead", 90], ["far", "drill_far", 120], ["cross_nolead", "drill_cross", 150], ["cross_lead", "drill_cross", 150], ["dodge", "drill_behind", 140]]


var dmg := 5.0


func _bot_setup(c) -> void:
	ctx = c
	dmg = float(ctx.read_json("tune.json")["guns"]["damage"])


func _bot_tick(frame: int) -> void:
	if done:
		return
	if frame == 2:
		_begin()
		return
	if frame < 3:
		return
	var sc: Array = SCENES[i]
	var k := frame - t0
	if k >= 0:
		_play(sc[0], k)
	if k >= int(sc[2]):
		rows[sc[0]] = cur
		i += 1
		if i >= SCENES.size():
			done = true
			return
		_begin()


func _begin() -> void:
	ctx.input.release_all()
	ctx.input.tap(StringName(SCENES[i][1]))
	t0 = ctx.frame + 3
	fired = false
	cur = {"first_hit_k": -1, "hits": 0, "shots": 0, "fired_k": -1, "fire_off_deg": -1.0, "lead_off_deg": -1.0, "taken": 0, "taken_in_roll": 0, "dodged": 0, "roll_k": -1}


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _lead(me: Dictionary, rv: Dictionary) -> Vector3:
	var mp := _v3(me["pos"])
	var rp := _v3(rv["pos"])
	var rvel: Vector3 = _v3(rv["fwd"]) * float(rv["speed"])
	var t: float = (rp - mp).length() / (150.0 + float(me["speed"]))
	var p: Vector3 = rp + rvel * t
	t = (p - mp).length() / (150.0 + float(me["speed"]))
	return rp + rvel * t


func _play(name: String, k: int) -> void:
	var s: Dictionary = ctx.pack_state()
	var me: Dictionary = s["you"]
	var rv: Dictionary = s["rival"]
	var mp := _v3(me["pos"])
	var fw := _v3(me["fwd"])
	if k == 0:
		cur["c0"] = (me["counts"] as Dictionary).duplicate()
		cur["h0"] = float(me["hull"])
	var c0: Dictionary = cur["c0"]
	cur["hits"] = int(me["counts"]["hits"]) - int(c0["hits"])
	cur["shots"] = int(me["counts"]["shots"]) - int(c0["shots"])
	cur["dodged"] = int(me["counts"]["dodged"]) - int(c0["dodged"])
	if int(cur["hits"]) > 0 and int(cur["first_hit_k"]) < 0:
		cur["first_hit_k"] = k
	var on_cross: float = rad_to_deg(fw.angle_to(_v3(rv["pos"]) - mp))
	var lead_off: float = rad_to_deg(fw.angle_to(_lead(me, rv) - mp))
	match name:
		"ahead", "far":
			if k == 0:
				ctx.input.press(&"fire")
			if k == 60:
				ctx.input.release(&"fire")
		"cross_nolead":
			if not fired and _v3(rv["pos"]).x >= -0.25:
				ctx.input.tap(&"fire")
				fired = true
				cur["fired_k"] = k
				cur["fire_off_deg"] = on_cross
				cur["lead_off_deg"] = lead_off
		"cross_lead":
			if not fired and lead_off < 1.0 and k > 2:
				ctx.input.tap(&"fire")
				fired = true
				cur["fired_k"] = k
				cur["fire_off_deg"] = on_cross
				cur["lead_off_deg"] = lead_off
		"dodge":
			var hull: float = float(me["hull"])
			var taken: int = int(round((float(cur["h0"]) - hull) / dmg))
			if me["state"] == "roll" and int(me["state_f"]) >= 3 and int(me["state_f"]) <= 26:
				cur["taken_in_roll"] = int(cur["taken_in_roll"]) + maxi(0, taken - int(cur["taken"]))
			cur["taken"] = taken
			if k == 60:
				ctx.input.tap(&"roll")
				cur["roll_k"] = k
			if k == 59:
				cur["taken_before_roll"] = taken


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var fails: Array = []
	var a: Dictionary = rows.get("ahead", {})
	var m := {"ahead_first_hit_f": a.get("first_hit_k", -1), "ahead_hits": a.get("hits", 0), "ahead_shots": a.get("shots", 0),
		"far_hits": rows.get("far", {}).get("hits", -1), "far_shots": rows.get("far", {}).get("shots", 0),
		"nolead_hits": rows.get("cross_nolead", {}).get("hits", -1), "nolead_lead_off_deg": rows.get("cross_nolead", {}).get("lead_off_deg", -1),
		"lead_hits": rows.get("cross_lead", {}).get("hits", -1), "lead_on_cross_off_deg": rows.get("cross_lead", {}).get("fire_off_deg", -1),
		"dodge_taken_before_roll": rows.get("dodge", {}).get("taken_before_roll", -1), "dodge_taken_in_roll": rows.get("dodge", {}).get("taken_in_roll", -1),
		"dodged": rows.get("dodge", {}).get("dodged", 0)}
	if int(m["ahead_first_hit_f"]) < 20 or int(m["ahead_first_hit_f"]) > 28:
		fails.append("ahead: first hit at %d frames (want 20..28)" % int(m["ahead_first_hit_f"]))
	if int(m["ahead_shots"]) < 10 or float(m["ahead_hits"]) < 0.9 * float(m["ahead_shots"]):
		fails.append("ahead: %d of %d hit (want >= 90 %%)" % [int(m["ahead_hits"]), int(m["ahead_shots"])])
	if int(m["far_shots"]) < 10 or int(m["far_hits"]) != 0:
		fails.append("far: %d hits of %d (want 0: out of range)" % [int(m["far_hits"]), int(m["far_shots"])])
	if int(m["nolead_hits"]) != 0:
		fails.append("cross without lead hit (want a miss)")
	if int(m["lead_hits"]) != 1:
		fails.append("cross with the lead ring on the cross: %d hits (want 1)" % int(m["lead_hits"]))
	if int(m["dodge_taken_before_roll"]) < 3:
		fails.append("dodge: only %d rounds hit before the roll (the scene is not live)" % int(m["dodge_taken_before_roll"]))
	if int(m["dodge_taken_in_roll"]) != 0 or int(m["dodged"]) < 1:
		fails.append("dodge: %d rounds hit inside the roll's window, %d dodged (want 0, >= 1)" % [int(m["dodge_taken_in_roll"]), int(m["dodged"])])
	var ok: bool = done and fails.is_empty()
	return {"ok": ok, "summary": ("shot: 5 scenes held (first hit f%d, %d/%d ahead, lead hits, no-lead misses, %d dodged)" % [int(m["ahead_first_hit_f"]), int(m["ahead_hits"]), int(m["ahead_shots"]), int(m["dodged"])]) if ok else "shot FAIL: " + "; ".join(fails),
		"metrics": m, "rows": rows, "frames": ctx.frame}
