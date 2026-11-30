extends Node
## Step 3, contact: every hit's impact and reaction, as frame timelines held by this test (README.md, "Contact").
##   hit       one round into Vesper 60 m ahead. Frame H (the round lands): hull -5, hit_f = H, wobble 12 frames; the
##             drawn plane leans by more than 3 degrees within 2 frames; she is flying again (wobble 0) at H + 12 and
##             still answers her stick (she never stops).
##   down      Vesper on 5 hull: frame H she is falling (smoke, flame); she meets the ground by H + 150 (crash); on the
##             ground she lies still (state down) at the ground's height.
##   ram       head on, nose to nose: frame R both lose 8 hull and wobble 24 frames; no frame closer than 7.5 m (no body
##             through a body); one ram only (no second within 60 frames); they fly on past each other (> 40 m apart
##             by R + 90).
##   skid      your plane dives into the ground (DOWN held 20 frames from 12 m): frame G hull -6, the nose up >= 12 degrees, held above the ground,
##             a wobble; no second skid within 30 frames; it climbs away.

var ctx
var i := 0
var t0 := 0
var rows := {}
var cur := {}
var done := false
var fired := false

const SCENES := [["hit", "drill_ahead", 60], ["down", "drill_down", 220], ["ram", "drill_ram", 200], ["skid", "drill_ground", 160]]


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
	var k := frame - t0
	if k >= 0:
		_watch(SCENES[i][0], k)
	if k >= int(SCENES[i][2]):
		rows[SCENES[i][0]] = cur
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
	cur = {"at": -1, "min_dist": 999.0, "rams": 0, "skids": 0, "lean_max_deg": 0.0, "timeline": []}


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _lean_deg() -> float:
	var n: Node3D = ctx.root.get_node_or_null("Plane_vesper")
	if n == null:
		return 0.0
	var b: Basis = n.global_transform.basis
	# the roll: the wing axis against the level line across the nose
	var fw: Vector3 = -b.z
	var level_right: Vector3 = fw.cross(Vector3.UP).normalized()
	return rad_to_deg(b.x.angle_to(level_right)) if level_right.length() > 0.1 else 0.0


func _watch(name: String, k: int) -> void:
	var s: Dictionary = ctx.pack_state()
	var me: Dictionary = s["you"]
	var rv: Dictionary = s["rival"]
	if k == 0:
		cur["h0"] = float(rv["hull"]) if name != "skid" else float(me["hull"])
		cur["mh0"] = float(me["hull"])
	match name:
		"hit", "down":
			if k == 0:
				ctx.input.tap(&"fire")
			if int(cur["at"]) < 0 and int(rv["hit_f"]) >= t0:
				cur["at"] = k
				cur["hull_at"] = float(rv["hull"])
				cur["state_at"] = rv["state"]
				cur["wobble_at"] = int(rv["wobble_f"])
			if int(cur["at"]) >= 0:
				var dk: int = k - int(cur["at"])
				if dk <= 2:
					cur["lean_max_deg"] = maxf(float(cur["lean_max_deg"]), _lean_deg())
				if dk == 12:
					cur["wobble_12"] = int(rv["wobble_f"])
					cur["state_12"] = rv["state"]
				if name == "down" and rv["state"] == "down" and not cur.has("down_k"):
					cur["down_k"] = dk
					cur["down_y"] = _v3(rv["pos"]).y
				if name == "down" and cur.has("down_k") and dk == int(cur["down_k"]) + 30:
					cur["still_y"] = _v3(rv["pos"]).y
		"ram":
			var d: float = (_v3(rv["pos"]) - _v3(me["pos"])).length()
			cur["min_dist"] = minf(float(cur["min_dist"]), d)
			if k == 0:
				cur["r0"] = int(me["counts"]["rams"])
			var rams: int = int(me["counts"]["rams"]) - int(cur["r0"])
			if rams > int(cur["rams"]):
				cur["rams"] = rams
				if int(cur["at"]) < 0:
					cur["at"] = k
					cur["hull_me"] = float(me["hull"])
					cur["hull_rv"] = float(rv["hull"])
					cur["wobble_at"] = int(me["wobble_f"])
			if int(cur["at"]) >= 0 and k == int(cur["at"]) + 90:
				cur["apart_90"] = d
		"skid":
			if k == 0:
				ctx.input.press(&"down")
			if k == 20:
				ctx.input.release(&"down")
			if k == 0:
				cur["s0"] = int(me["counts"]["skids"])
			var skids: int = int(me["counts"]["skids"]) - int(cur["s0"])
			if skids > int(cur["skids"]):
				cur["skids"] = skids
				if int(cur["at"]) < 0:
					cur["at"] = k
					cur["hull_at"] = float(me["hull"])
					cur["pitch_at_deg"] = rad_to_deg(float(me["pitch"]))
					cur["y_at"] = _v3(me["pos"]).y
					cur["wobble_at"] = int(me["wobble_f"])
					cur["skids_at"] = 1
			if int(cur["at"]) >= 0 and k <= int(cur["at"]) + 30:
				cur["skids_30"] = int(cur["skids"])
			if int(cur["at"]) >= 0 and k == int(cur["at"]) + 120:
				cur["y_120"] = _v3(me["pos"]).y
			cur["y_min"] = minf(float(cur.get("y_min", 999.0)), _v3(me["pos"]).y)


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var f: Array = []
	var h: Dictionary = rows.get("hit", {})
	if int(h.get("at", -1)) < 0:
		f.append("hit: the round never landed")
	else:
		if absf(float(h["hull_at"]) - (float(h["h0"]) - 5.0)) > 0.01:
			f.append("hit: hull %.1f at the impact (want %.1f)" % [float(h["hull_at"]), float(h["h0"]) - 5.0])
		if int(h["wobble_at"]) != 12:
			f.append("hit: wobble %d at the impact (want 12)" % int(h["wobble_at"]))
		if float(h["lean_max_deg"]) < 3.0:
			f.append("hit: the drawn plane leaned %.1f deg in 2 frames (want > 3)" % float(h["lean_max_deg"]))
		if int(h.get("wobble_12", -1)) != 0 or h.get("state_12", "") != "fly":
			f.append("hit: at H+12 wobble %d state %s (want 0, fly)" % [int(h.get("wobble_12", -1)), h.get("state_12", "")])
	var d: Dictionary = rows.get("down", {})
	if d.get("state_at", "") != "falling":
		f.append("down: state %s at the impact (want falling)" % d.get("state_at", "?"))
	if int(d.get("down_k", 999)) > 150:
		f.append("down: on the ground %d frames after (want <= 150)" % int(d.get("down_k", 999)))
	if float(d.get("down_y", 99)) > 13.0:
		f.append("down: the wreck stopped at %.1f m (want on the ground; the valley's tops are <= 12 m)" % float(d.get("down_y", 99)))
	if absf(float(d.get("still_y", -1)) - float(d.get("down_y", -2))) > 0.01:
		f.append("down: the wreck moved on the ground")
	var r: Dictionary = rows.get("ram", {})
	if int(r.get("at", -1)) < 0:
		f.append("ram: no ram")
	else:
		if absf(float(r["hull_me"]) - 92.0) > 0.01 or absf(float(r["hull_rv"]) - 92.0) > 0.01:
			f.append("ram: hulls %.1f / %.1f (want 92 / 92)" % [float(r["hull_me"]), float(r["hull_rv"])])
		if int(r["wobble_at"]) != 24:
			f.append("ram: wobble %d (want 24)" % int(r["wobble_at"]))
		if float(r["min_dist"]) < 7.49:
			f.append("ram: %.2f m apart at the closest (body through body; want >= 7.5)" % float(r["min_dist"]))
		if int(r["rams"]) != 1:
			f.append("ram: %d rams (want 1)" % int(r["rams"]))
		if float(r.get("apart_90", 0)) < 40.0:
			f.append("ram: %.1f m apart 90 frames later (want > 40: they fly on)" % float(r.get("apart_90", 0)))
	var g: Dictionary = rows.get("skid", {})
	if int(g.get("at", -1)) < 0:
		f.append("skid: no skid")
	else:
		if absf(float(g["hull_at"]) - 94.0) > 0.01:
			f.append("skid: hull %.1f (want 94)" % float(g["hull_at"]))
		if float(g["pitch_at_deg"]) < 11.9 or int(g["wobble_at"]) != 24:
			f.append("skid: nose %.1f deg wobble %d (want >= 12, 24)" % [float(g["pitch_at_deg"]), int(g["wobble_at"])])
		if int(g.get("skids_30", 0)) != 1:
			f.append("skid: %d skids in 30 frames (want 1)" % int(g.get("skids_30", 0)))
		if float(g.get("y_min", 0)) < 2.0:
			f.append("skid: the plane went to %.2f m (under the floor)" % float(g.get("y_min", 0)))
	var ok: bool = done and f.is_empty()
	var m := {"hit_lean_deg": h.get("lean_max_deg", 0), "down_after_f": d.get("down_k", -1), "ram_min_dist": r.get("min_dist", -1), "ram_apart_90": r.get("apart_90", -1),
		"skid_pitch_deg": g.get("pitch_at_deg", -1), "skid_y_120": g.get("y_120", -1)}
	return {"ok": ok, "summary": "contact: 4 timelines held (hit, down, ram, skid)" if ok else "contact FAIL: " + "; ".join(f), "metrics": m, "rows": rows, "frames": ctx.frame}
