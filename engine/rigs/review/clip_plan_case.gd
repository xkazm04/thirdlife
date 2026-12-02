extends SceneTree
## The clip plan (challenge-2026-12-01 rigs-B, selftest block 665-clip-sheet.sh), headless. One `CLIPSHEET <case> ok|failed
## <figures>` line per case; a case that prints nothing is a FAIL in the block. Frames are counted, never a clock.
##   all         ClipPlan.rows(biped): one row per name of rig.clips(), each once, in clips() order (45 today)
##   marks       strike: 3, 5, 12, 16 (TIMING anticipation, hit, control, end); block_stun: key 3 and end 14; walk: 6
##               evenly spaced tiles over one cycle
##   hold        every hold clip has one tile HOLD frames after its end; returning one-shots and loops none
##   setup       get_up_front: fall_front first, tiles after the lie; skate, skate_stop, shoot, pass: mode skate with the
##               stick; bot plan 5 clips, vehicle 1
##   fight_kept  GUARD: the fight set is the move lab's 8 rows in TIMING order with its tiles of 1 Dec (literal below)
## Also prints `CLIPSHEET clips <names>` (rig.clips() of the biped): block 665 compares the kit lab's sheet rows to it.

const ClipPlan := preload("res://rigs/review/clip_plan.gd")
const FIGHT_TILES: Array = [["strike", [1, 3, 5, 6, 11, 16]], ["strike_heavy", [1, 10, 12, 14, 22, 30]], ["block", [1, 2, 4, 25]],
	["roll", [1, 4, 12, 20, 22, 24]], ["dodge", [1, 2, 6, 9, 11, 14]], ["body_check", [1, 7, 11, 15, 22, 30]],
	["cross_check", [1, 6, 9, 11, 12, 34]], ["taunt", [9, 25, 36, 50, 60, 70]]]
const HOLDS: Array = ["skate_stop", "fall", "slide", "mantle", "block", "cross_check", "fall_front", "fall_back", "fall_left",
	"fall_right", "block_stun"]

var _rigs: GDScript = load("res://rigs/tl_rigs.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var biped: Node3D = _rigs.build("biped", {})
	root.add_child(biped)
	var clips: PackedStringArray = biped.call("clips")
	print("CLIPSHEET clips " + ",".join(clips))
	var all_rows: Array = ClipPlan.rows(biped)
	var by: Dictionary = {}
	for r: Dictionary in all_rows:
		by[String(r["name"])] = r
	var bad: int = 0
	bad += _say("all", _all(all_rows, clips), "%d rows for %d clips" % [all_rows.size(), clips.size()])
	bad += _say("marks", _marks(by), "strike %s block_stun %s walk %s" % [str(by.get("strike", {}).get("tiles")), str(by.get("block_stun", {}).get("tiles")), str(by.get("walk", {}).get("tiles"))])
	bad += _say("hold", _hold(all_rows), "%d hold rows" % HOLDS.size())
	bad += _say("setup", _setup(by), "get_up_front lead %s for %s frames" % [str(by.get("get_up_front", {}).get("lead")), str(by.get("get_up_front", {}).get("lead_frames"))])
	bad += _say("fight_kept", _fight(biped), "8 rows, tiles as on 1 Dec")
	biped.free()
	quit(1 if bad > 0 else 0)


func _say(c: String, errs: PackedStringArray, figures: String) -> int:
	print("CLIPSHEET %s %s %s" % [c, "ok" if errs.is_empty() else "failed", figures if errs.is_empty() else "; ".join(errs).left(600)])
	return 0 if errs.is_empty() else 1


func _all(all_rows: Array, clips: PackedStringArray) -> PackedStringArray:
	var e: PackedStringArray = []
	var seen: Dictionary = {}
	for i: int in all_rows.size():
		var n: String = String(all_rows[i]["name"])
		if seen.has(n):
			e.append("%s twice" % n)
		seen[n] = true
		if i >= clips.size() or clips[i] != n:
			e.append("row %d is %s, clips() has %s" % [i, n, clips[i] if i < clips.size() else "nothing"])
		if (all_rows[i]["tiles"] as Array).is_empty():
			e.append("%s has no tile" % n)
	if all_rows.size() != clips.size():
		e.append("%d rows for %d clips" % [all_rows.size(), clips.size()])
	if clips.size() != 45:
		e.append("the biped has %d clips, the card counted 45" % clips.size())
	return e


func _marks(by: Dictionary) -> PackedStringArray:
	var e: PackedStringArray = []
	if by.get("strike", {}).get("tiles", []) != [3, 5, 12, 16]:
		e.append("strike tiles %s, want [3, 5, 12, 16]" % str(by.get("strike", {}).get("tiles")))
	if by.get("block_stun", {}).get("tiles", []) != [3, 14, 14 + ClipPlan.HOLD]:
		e.append("block_stun tiles %s, want key 3, end 14 and the held %d" % [str(by.get("block_stun", {}).get("tiles")), 14 + ClipPlan.HOLD])
	var w: Dictionary = by.get("walk", {})
	var t: Array = w.get("tiles", [])
	if t.size() != 6:
		e.append("walk has %d tiles, want 6" % t.size())
	else:
		var n: int = int(w["frames"])
		for i: int in 6:
			if absi(int(t[i]) - (int(t[0]) + n * i / 6)) > 1:
				e.append("walk tiles %s are not evenly spaced over %d frames" % [str(t), n])
				break
		if int(t[5]) - int(t[0]) >= n or int(t[0]) < 1:
			e.append("walk tiles %s span more than one cycle of %d" % [str(t), n])
	return e


func _hold(all_rows: Array) -> PackedStringArray:
	var e: PackedStringArray = []
	var held: Array = []
	for r: Dictionary in all_rows:
		var n: String = String(r["name"])
		var past: Array = []
		for f: int in r["tiles"]:
			if f > int(r["frames"]):
				past.append(f)
		if bool(r["hold"]):
			held.append(n)
			if past != [int(r["frames"]) + ClipPlan.HOLD]:
				e.append("%s (hold, %d frames) tiles past the end %s" % [n, int(r["frames"]), str(past)])
		elif not past.is_empty():
			e.append("%s (not held) shows %s past its end %d" % [n, str(past), int(r["frames"])])
	held.sort()
	var want: Array = HOLDS.duplicate()
	want.sort()
	if held != want:
		e.append("hold rows %s, want %s" % [str(held), str(want)])
	return e


func _setup(by: Dictionary) -> PackedStringArray:
	var e: PackedStringArray = []
	var g: Dictionary = by.get("get_up_front", {})
	var fall_n: int = int(by.get("fall_front", {}).get("frames", 0))
	if String(g.get("lead", "")) != "fall_front" or int(g.get("lead_frames", 0)) <= fall_n:
		e.append("get_up_front lead %s for %s frames (fall_front is %d)" % [str(g.get("lead")), str(g.get("lead_frames")), fall_n])
	else:
		# the plan's pose: the fall is still held when the rise is played, and the tiles count from that play
		var rig: Node3D = _rigs.build("biped", g.get("params", {}))
		root.add_child(rig)
		var spy: Array = []
		var k: int = ClipPlan.pose(rig, g, 0)
		spy.append(String(rig.get("clip")))
		k = ClipPlan.pose(rig, g, 5)
		if spy[0] != "get_up_front" or String(rig.get("clip")) != "get_up_front" or k != int(g["lead_frames"]) + 5:
			e.append("pose(get_up_front, 5) clip %s at tick %d" % [String(rig.get("clip")), k])
		rig.free()
	for n: String in ["skate", "skate_stop", "shoot", "pass"]:
		if by.get(n, {}).get("params", {}) != {"mode": "skate", "stick": true}:
			e.append("%s params %s" % [n, str(by.get(n, {}).get("params"))])
	if by.get("walk", {}).get("params", {}) != {"mode": "walk"}:
		e.append("walk params %s" % str(by.get("walk", {}).get("params")))
	for fam: Array in [["bot", 5], ["vehicle", 1]]:
		var r: Node3D = _rigs.build(String(fam[0]), {})
		var n: int = ClipPlan.rows(r).size()
		if n != int(fam[1]):
			e.append("%s plan %d rows, want %d" % [fam[0], n, fam[1]])
		r.free()
	return e


func _fight(biped: Node3D) -> PackedStringArray:
	var e: PackedStringArray = []
	var rows: Array = ClipPlan.rows(biped, "fight")
	if rows.size() != FIGHT_TILES.size():
		e.append("%d fight rows" % rows.size())
	for i: int in mini(rows.size(), FIGHT_TILES.size()):
		if String(rows[i]["name"]) != String(FIGHT_TILES[i][0]) or rows[i]["tiles"] != FIGHT_TILES[i][1]:
			e.append("row %d %s %s, want %s %s" % [i, rows[i]["name"], str(rows[i]["tiles"]), FIGHT_TILES[i][0], str(FIGHT_TILES[i][1])])
	return e
