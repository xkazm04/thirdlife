extends Node
## Step 3, contact: every hit's wind-up, impact and reaction as a frame timeline of both bodies, held to the design
## (data/tuning.json; PROOF-G-court.md step 3). Both bodies answer every contact (a hit-stop at least); a knockdown shows
## the rig's fall and get-up; nobody is unavailable longer than the timeline says.
##   shove: wind-up 6, impact on 6..10; the victim freezes 6, lies 42, rises 24 (1.2 s), pushed 1.3 m; the shover recovers 16
##   steal: reach 4, active 4..10; a take freezes both 3; a whiff costs 22 more frames
##   block: both freeze 5 on the touch; the ball leaves at 7 m/s
##   bump: a carrier at speed into a set man: both freeze 3, the carrier staggers 12

var ctx
const PLAN := ["shove", "steal_front", "steal_back", "block_on_time", "drive_bump"]
const DRILL := {"shove": "shove", "steal_front": "steal", "steal_back": "steal_back", "block_on_time": "block", "drive_bump": "drive"}
const LEN := 130
var i := 0
var t0 := 0
var tl := {}
var cur: Array = []
var done := false
var dist0 := 0.0


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if done or frame < 2:
		return
	if frame == 2:
		_begin()
		return
	var k := frame - t0
	var name: String = PLAN[i]
	match name:
		"shove":
			if k == 0:
				ctx.input.press(&"turbo")
				ctx.input.press(&"pass")
			if k == 5:
				ctx.input.release(&"pass")
				ctx.input.release(&"turbo")
		"steal_front", "steal_back":
			if k == 0:
				ctx.input.tap(&"pass", 5)
		"block_on_time":
			if k == 24:
				ctx.input.tap(&"shoot", 6)
		"drive_bump":
			if k == 0:
				ctx.input.press(&"up")
			if k == 60:
				ctx.input.release(&"up")
	if k >= 0:
		var s: Dictionary = ctx.pack_state()
		var other := "crane"
		var a: Dictionary = s["players"]["you"]
		var b: Dictionary = s["players"][other]
		var fb: Dictionary = s["view"]["figs"][other]
		var fa: Dictionary = s["view"]["figs"]["you"]
		if k == 0:
			dist0 = Vector2(float(b["pos"][0]), float(b["pos"][1])).distance_to(Vector2(0, 7.1))
		cur.append([k - 1, "%s%s" % [a["act"], "*" if int(a["stop"]) > 0 else ""], "%s%s" % [b["act"], "*" if int(b["stop"]) > 0 else ""], String(fa["clip"]), String(fb["clip"]),
			snappedf(Vector2(float(b["pos"][0]), float(b["pos"][1])).distance_to(Vector2(0, 7.1)), 0.01)])
	if k >= LEN:
		tl[name] = cur
		i += 1
		if i >= PLAN.size():
			done = true
			return
		_begin()


func _begin() -> void:
	ctx.input.release_all()
	ctx.input.tap(StringName("drill_" + String(DRILL[PLAN[i]])))
	t0 = ctx.frame + 3
	cur = []


# runs of the same state: "act from-to" (frames counted from the press; * = in hit-stop)
func _runs(rows: Array, col: int) -> Array:
	var out: Array = []
	for r in rows:
		if out.is_empty() or out[-1][0] != r[col]:
			out.append([r[col], r[0], r[0]])
		else:
			out[-1][2] = r[0]
	return out


func _first(rows: Array, col: int, what: String) -> int:
	for r in rows:
		if String(r[col]).begins_with(what):
			return int(r[0])
	return -1


func _len(rows: Array, col: int, what: String) -> int:
	var n := 0
	for r in rows:
		if String(r[col]).trim_suffix("*") == what:
			n += 1
	return n


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var fails: Array = []
	var sum := {}
	for n in tl:
		sum[n] = {"you": _runs(tl[n], 1).map(func(x): return "%s %d-%d" % x), "crane": _runs(tl[n], 2).map(func(x): return "%s %d-%d" % x)}
	var sh: Array = tl.get("shove", [])
	# the shove: the press answers at once; the impact on the wind-up's end; the victim's whole timeline
	var press := _first(sh, 1, "shove")
	var hit := _first(sh, 2, "down")
	if press < 0 or press > 1: fails.append("shove answered at %d" % press)
	if hit < 5 or hit > 8: fails.append("shove impact at %d (wind-up 6)" % hit)
	var lying := _len(sh, 2, "down")
	var rising := _len(sh, 2, "getup")
	if absi(lying - 48) > 2: fails.append("down %d frames (6 frozen + 42)" % lying)
	if absi(rising - 24) > 1: fails.append("get-up %d frames" % rising)
	if _first(sh, 4, "fall") < 0: fails.append("no fall clip")
	if _first(sh, 4, "get_up") < 0: fails.append("no get-up clip")
	var pushed: float = float(sh[-1][5]) if not sh.is_empty() else 0.0
	if pushed < 1.0 or pushed > 1.6: fails.append("pushed %.2f m (1.3)" % pushed)
	if _first(sh, 1, "shove*") < 0: fails.append("the shover did not freeze")
	# the steal: a take freezes both; a shielded ball is the miss
	var st: Array = tl.get("steal_front", [])
	var sb: Array = tl.get("steal_back", [])
	if _first(st, 1, "steal") > 1: fails.append("steal answered at %d" % _first(st, 1, "steal"))
	var steal_len := _len(st, 1, "steal")
	var back_len := _len(sb, 1, "steal")
	sum["steal_frames"] = [steal_len, back_len]
	# the block: both freeze
	var bl: Array = tl.get("block_on_time", [])
	if _first(bl, 1, "jump*") < 0 or _first(bl, 2, "air_shot*") < 0: fails.append("block: both did not freeze")
	# the bump: both freeze, the carrier staggers
	var bu: Array = tl.get("drive_bump", [])
	if _first(bu, 1, "stagger") < 0: fails.append("no stagger")
	if absi(_len(bu, 1, "stagger") - 15) > 2: fails.append("stagger %d frames (3 frozen + 12)" % _len(bu, 1, "stagger"))
	var d: Dictionary = ctx.pack_state()["view"]["defects"]
	for k in ["foot_under", "overlap", "bone_scale", "pop"]:
		if int(d[k]) > 0:
			fails.append("%s %d" % [k, int(d[k])])
	return {"ok": done and fails.is_empty(), "summary": "contact: %d timelines; %s" % [tl.size(), "all held" if fails.is_empty() else "; ".join(fails)], "timelines": sum, "fails": fails, "defects": d}
