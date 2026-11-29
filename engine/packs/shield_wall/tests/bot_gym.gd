extends Node
## Stair step 1, the gym: you alone in the ring under the play camera (the keyless action `gym`), every key pressed
## through ctx.input as a person presses it, one row a frame. Passes when:
##   - every key answers with a visible pose or motion of your figure within 3 frames (scripts/probe.gd `answers`);
##   - walking meets its rows (data/tuning.json player.walk 2.6 m/s, within 10 %; 90 % of it within 12 frames; a stop
##     to under 0.05 m/s within 8 frames of the release);
##   - the eye's tests stayed green every frame: no sole under the floor (> -0.03 m), no bone that changed length
##     (< 2 %), no socket that jumped more than tuning.probe.pop_m between two frames, the shield never through its owner.
## The result carries the per-frame speed trace (`rows`) and the probe.
var ctx
var t0: int = 6
var done: bool = false
var rows: Array = []
var last: Vector2 = Vector2.INF
## [frame after t0, action, frames held]
var plan: Array = [
	[10, "up", 80], [140, "down", 60], [240, "left", 60], [340, "right", 60],
	[440, "light", 5], [520, "heavy", 5], [620, "bash", 5], [700, "block", 5], [760, "block", 50],
	[860, "roll", 5], [940, "up", 30], [944, "light", 5], [1040, "heavy", 40]]
var end_at: int = 1160


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if frame == 1:
		ctx.input.tap(&"probe")
	if frame == 2:
		ctx.input.tap(&"gym")
	var k: int = frame - t0
	for p: Array in plan:
		if k == int(p[0]):
			ctx.input.press(StringName(p[1]))
		elif k == int(p[0]) + int(p[2]):
			ctx.input.release(StringName(p[1]))
	var s: Dictionary = ctx.pack_state()
	var at := Vector2(float(s["you"]["x"]), float(s["you"]["z"]))
	if k >= 0:
		var v: float = 0.0 if last == Vector2.INF else (at - last).length() * 60.0
		rows.append([k, snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(v, 0.01), str(s["you"]["st"])])
	last = at
	done = k >= end_at


func _bot_done() -> bool:
	return done


## Speed rows from the trace: top speed while the key is held, frames to 90 % of the walk, frames to stop after release.
func _walk_rows(from: int, held: int, walk: float) -> Dictionary:
	var top: float = 0.0
	var to90: int = -1
	var stop: int = -1
	for r: Array in rows:
		var f: int = int(r[0]) - from
		if f < 0 or f > held + 40:
			continue
		var v: float = float(r[3])
		if f <= held:
			top = maxf(top, v)
			if to90 < 0 and v >= walk * 0.9:
				to90 = f
		elif stop < 0 and v < 0.05:
			stop = f - held
	return {"top": snappedf(top, 0.01), "to90": to90, "stop": stop}


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var pr: Dictionary = s["probe"]
	var walk: float = 2.6
	var fails: Array = []
	var moves: Dictionary = {}
	for p: Array in [[10, "up", 80], [140, "down", 60], [240, "left", 60], [340, "right", 60]]:
		var w: Dictionary = _walk_rows(int(p[0]), int(p[2]), walk)
		moves[str(p[1])] = w
		var want: float = walk
		if absf(float(w["top"]) - want) > want * 0.1:
			fails.append("%s top %.2f m/s, want %.2f" % [p[1], w["top"], want])
		if int(w["to90"]) < 0 or int(w["to90"]) > 12:
			fails.append("%s reaches 90 %% in %d frames (at most 12)" % [p[1], w["to90"]])
		if int(w["stop"]) < 0 or int(w["stop"]) > 8:
			fails.append("%s stops in %d frames (at most 8)" % [p[1], w["stop"]])
	var ans: Dictionary = pr.get("answers", {})
	for a: String in ["up", "down", "left", "right", "light", "heavy", "bash", "block", "roll"]:
		if not ans.has(a):
			fails.append("%s: no press measured" % a)
			continue
		for n in ans[a]:
			if int(n) > 3:
				fails.append("%s answered in %d frames (at most 3)" % [a, int(n)])
	if float(pr["foot_min"]) < -0.03:
		fails.append("a sole under the floor: %.3f m (%s)" % [pr["foot_min"], pr["foot_where"]])
	if float(pr["limb_dev"]) > 0.02:
		fails.append("a bone changed length by %.1f %% (%s)" % [float(pr["limb_dev"]) * 100.0, pr["limb_where"]])
	if int(pr["pops"]) > 0:
		fails.append("%d pops, the largest %.3f m (%s)" % [pr["pops"], pr["pop_max"], pr["pop_where"]])
	if int(pr["shield_in"]) > 0:
		fails.append("the shield went through its owner %d frames, nearest %.3f m (%s)" % [pr["shield_in"], pr["shield_min"], pr["shield_where"]])
	var ok: bool = fails.is_empty() and bool(s["gym"]) and int(pr["frames"]) >= end_at
	return {"ok": ok, "summary": "gym: %s; answers %s; walk %s; foot_min %.3f, limb_dev %.4f, pop_max %.3f over %d frames" % [
		"PASS" if fails.is_empty() else "; ".join(fails), JSON.stringify(ans), JSON.stringify(moves), float(pr["foot_min"]),
		float(pr["limb_dev"]), float(pr["pop_max"]), int(pr["frames"])], "fails": fails, "probe": pr, "rows": rows}
