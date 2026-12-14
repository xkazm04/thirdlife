extends SceneTree
## Toybox A3 (14 Dec 2026): the headless case of selftest 809 (engine/tools/selftest.d/809-home-movers.sh): builds that
## move (play_movers.gd; the effects `move`, `turn`, `home` in rules_check.gd and rules_run.gd) in the toybox fixture
## (a floor, the Home's build, a real visitor walked by a person's wish, build mode and its rules). Prints
## `HOME movers.<case> ok|fail <detail>`, `HOME movers ok` (or fail) and `HOME DONE`. Frames, not wall clock.
##   check   rules_check.gd takes move, turn and home and refuses a move by nothing, an unknown axis, a turn of 0 degrees,
##           frames out of range; the saved form keeps `by` and `hinge` as integer lists in the contract's order
##   lift    the walker steps on a 3 x 3 slab flush with the floor (a lift zone), the rule `enter: move by [0, 6, 0] in
##           90 frames` carries him 6 m up with it, and he steps off onto a ledge at the top
##   same    the lift again in a fresh world: at the top as many frames after he stood on it, his feet at the same place
##           to the bit (a fresh world's frame counter may start a frame apart)
##   home    build mode coming on puts the lift home at once: no mover, no mask, the blocks' content hash as before
##   crush   a slab set off as he walks in under it holds over his head (no frame inside it), and goes on when he walks off
##   turn    a drawbridge 4 blocks high turns down 90 degrees round its hinge: its top block lies 3.5 m out (toward -z), its body
##           where it is drawn; a second `turn` sends it home

const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")
const Check := preload("res://kernel/world/build/rules_check.gd")
const Movers := preload("res://kernel/world/build/play_movers.gd")

var ok_all := true


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME movers.%s %s %s" % [n, "ok" if ok else "fail", detail])


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func run() -> void:
	TLStyle.set_headless(false)
	check()
	var l1: Dictionary = await lift(true)
	var l2: Dictionary = await lift(false)
	say("same", int(l1.get("top", -1)) > 0 and l1.get("top") == l2.get("top") and l1.get("feet") == l2.get("feet"),
		"at the top %s and %s frames after he stood on it; his feet %s and %s" % [l1.get("top"), l2.get("top"), str(l1.get("feet")), str(l2.get("feet"))])
	await crush()
	await turn()
	print("HOME movers %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


static func fill(lo: Vector3i, hi: Vector3i, mat := "stone") -> Array:
	return Fixture.fill(lo, hi, mat)


static func hash_of(b: RefCounted) -> String:
	var h := ""
	for l: RefCounted in b.get("layers"):
		h += str(l.call("content_hash"))
	return h.sha256_text()


func movers(f: RefCounted) -> RefCounted:
	return (f.get("p") as RefCounted).get("movers")


# ------------------------------------------------------------------ cases
func check() -> void:
	var base := {"op": "rule", "id": 1, "when": {"on": "use", "zone": 1}}
	var good := [{"do": "move", "zone": 1, "by": [0, 6, 0], "frames": 90},
		{"do": "turn", "zone": 1, "hinge": [10, 0, 0], "axis": "x", "deg": -90, "frames": 60}, {"do": "home", "zone": 1, "frames": 60}]
	var bad := [{"do": "move", "zone": 1, "by": [0, 0, 0], "frames": 90}, {"do": "move", "zone": 1, "by": [0, 40, 0], "frames": 90},
		{"do": "turn", "zone": 1, "hinge": [0, 0, 0], "axis": "w", "deg": 90, "frames": 60},
		{"do": "turn", "zone": 1, "hinge": [0, 0, 0], "axis": "x", "deg": 0, "frames": 60},
		{"do": "home", "zone": 1, "frames": 5}, {"do": "move", "zone": 1, "by": [0, 1], "frames": 90},
		{"do": "move", "zone": 1, "by": [0, 1, 0], "frames": 90, "ease": "in"}]
	var took := 0
	var refused := []
	for e: Dictionary in good:
		var op := base.duplicate(true)
		op["do"] = [e]
		took += 1 if Check.malformed(op) == "" else 0
	for e: Dictionary in bad:
		var op := base.duplicate(true)
		op["do"] = [e]
		var why := Check.malformed(op)
		if why != "":
			refused.append(why)
	var op2 := base.duplicate(true)
	op2["do"] = [{"frames": 60.0, "hinge": [10.0, 0, 0], "deg": -90, "axis": "x", "zone": 1, "do": "turn"}]
	var saved := JSON.stringify(Check.rule_of(op2), "", false)
	var want := '{"id":1,"when":{"on":"use","zone":1},"do":[{"do":"turn","zone":1,"hinge":[10,0,0],"axis":"x","deg":-90,"frames":60}]}'
	say("check", took == good.size() and refused.size() == bad.size() and saved == want,
		"took %d of %d; refused %d of %d (%s); saved %s" % [took, good.size(), refused.size(), bad.size(), " | ".join(refused), saved])


func lift(first: bool) -> Dictionary:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 5.5))
	await f.call("frames", 2)                            # his body stands where he does before the lift is built under the path
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", Fixture.flat([fill(Vector3i(-1, -1, -1), Vector3i(1, -1, 1)), fill(Vector3i(-1, 5, -5), Vector3i(1, 5, -2), "wood"),
		{"op": "zone", "id": 1, "box": [[-1, -1, -1], [1, -1, 1]], "look": "none", "name": "Lift"},
		{"op": "zone", "id": 2, "box": [[-1, 0, -1], [1, 1, 1]], "look": "pad", "name": "Lift call"},
		{"op": "rule", "id": 1, "when": {"on": "enter", "zone": 2}, "do": [{"do": "move", "zone": 1, "by": [0, 6, 0], "frames": 90}]}]))
	var hash0 := hash_of(b)
	await f.call("frames", 3)
	var v: Node3D = f.get("v")
	var mv := movers(f)
	var bm: Node = f.get("bm")
	var top := -1
	var on_frame := -1
	var max_y := -INF
	for i: int in 400:
		var wish := Vector3.ZERO
		if on_frame < 0:
			if v.feet.z < 0.6:
				on_frame = int(bm.get("frames"))
			else:
				wish = Vector3(0, 0, -2.0)
		elif top >= 0 and v.feet.z > -3.0:
			wish = Vector3(0, 0, -2.0)
		await f.call("frame", wish)
		max_y = maxf(max_y, v.feet.y)
		var m: Dictionary = (mv.get("movers") as Dictionary).get(1, {})
		if top < 0 and not m.is_empty() and float(m.s) >= 1.0:
			top = int(bm.get("frames"))
	await f.call("frames", 30)
	var feet: Vector3 = v.feet
	var st: Dictionary = mv.get("stats")
	var out := {"top": top - on_frame if top >= 0 else -1, "feet": feet}
	if first:
		say("lift", bool(r.ok) and top > 0 and absf(feet.y - 6.0) < 0.15 and feet.z < -1.5 and int(st.rides) >= 80,
			"ops %s %s; on the slab at frame %d, the lift at the top on %d; %d frames ridden (%.2f m); he stepped off at %s (highest %.2f)" % [
			r.ok, r.get("reason", ""), on_frame, top, int(st.rides), float(st.carried_m), str(feet), max_y])
		bm.call("enter")
		await f.call("frames", 4)
		var masks: Dictionary = (b.call("layer", "blocks") as RefCounted).get("masks")
		var hash1 := hash_of(b)
		say("home", (mv.get("movers") as Dictionary).is_empty() and masks.is_empty() and hash0 == hash1,
			"build mode on: %d movers, %d masks; content hash %s -> %s" % [(mv.get("movers") as Dictionary).size(), masks.size(), hash0.left(12), hash1.left(12)])
	f.call("free_all")
	await _wait(3)
	return out


func crush() -> void:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 4.5))
	await f.call("frames", 2)
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", Fixture.flat([fill(Vector3i(-1, 3, -1), Vector3i(1, 3, 1)),
		{"op": "zone", "id": 1, "box": [[-1, 3, -1], [1, 3, 1]], "look": "none", "name": "Press"},
		{"op": "zone", "id": 2, "box": [[-1, 0, -1], [1, 1, 1]], "look": "none", "name": "Under"},
		{"op": "rule", "id": 1, "when": {"on": "enter", "zone": 2}, "do": [{"do": "move", "zone": 1, "by": [0, -3, 0], "frames": 60}]}]))
	await f.call("frames", 3)
	var v: Node3D = f.get("v")
	var mv := movers(f)
	# he walks in under the press (the rule fires as he enters) and stops under its middle
	for i: int in 240:
		if v.feet.z < 0.7:
			break
		await f.call("frame", Vector3(0, 0, -3.0))
	await f.call("frames", 10)
	var inside := 0
	var lowest := INF
	for i: int in 120:
		await f.call("frame")
		var m: Dictionary = (mv.get("movers") as Dictionary).get(1, {})
		if not m.is_empty():
			var bottom := 3.0 + (m.pose as Transform3D).origin.y
			lowest = minf(lowest, bottom)
			if bottom < v.feet.y + 1.8 - 0.05 and absf(v.feet.x - 0.5) < 1.8 and absf(v.feet.z - 0.5) < 1.8:
				inside += 1
	var holds: int = int((mv.get("stats") as Dictionary).holds)
	var m1: Dictionary = (mv.get("movers") as Dictionary).get(1, {})
	var s_held := float(m1.get("s", -1.0))
	for i: int in 60:
		await f.call("frame", Vector3(0, 0, 4.0) if i < 40 else Vector3.ZERO)
	await f.call("frames", 90)
	var m2: Dictionary = (mv.get("movers") as Dictionary).get(1, {})
	say("crush", bool(r.ok) and holds > 30 and inside == 0 and s_held < 1.0 and float(m2.get("s", -1.0)) >= 1.0,
		"ops %s; the press held %d frames over him at share %.2f (its bottom at %.2f m, never through his %.2f m head); after he walked off it came down (share %.2f)" % [
		r.ok, holds, s_held, lowest, v.feet.y + 1.8, float(m2.get("s", -1.0))])
	f.call("free_all")
	await _wait(3)


func turn() -> void:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 12.5))
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", Fixture.flat([fill(Vector3i(10, 0, 0), Vector3i(10, 3, 0), "wood"),
		{"op": "zone", "id": 1, "box": [[10, 0, 0], [10, 3, 0]], "look": "none", "name": "Bridge"},
		{"op": "zone", "id": 2, "box": [[0, 0, 12], [1, 1, 13]], "look": "pad", "name": "Lever"},
		{"op": "rule", "id": 1, "when": {"on": "use", "zone": 2}, "do": [{"do": "turn", "zone": 1, "hinge": [10, 0, 0], "axis": "x", "deg": -90, "frames": 60}]}]))
	await f.call("frames", 3)
	var mv := movers(f)
	await f.call("frame", Vector3.ZERO, true)
	await f.call("frames", 120)
	var m: Dictionary = (mv.get("movers") as Dictionary).get(1, {})
	var xf: Transform3D = m.get("pose", Transform3D.IDENTITY)
	var top := xf * Vector3(10.5, 3.5, 0.5)
	var body_xf: Transform3D = PhysicsServer3D.body_get_state(m.body, PhysicsServer3D.BODY_STATE_TRANSFORM) if not m.is_empty() else Transform3D()
	var drawn_ok := not m.is_empty() and (m.node as Node3D).transform.is_equal_approx(xf) and body_xf.is_equal_approx(xf)
	await f.call("frame", Vector3.ZERO, true)
	await f.call("frames", 120)
	var gone := (mv.get("movers") as Dictionary).is_empty()
	var want := Vector3(10.5, 0.5, -3.5)
	say("turn", bool(r.ok) and top.distance_to(want) < 0.02 and drawn_ok and gone,
		"ops %s; the top block's centre turned to %s (want %s), drawn and collided there %s; a second E sent it home (mover gone %s)" % [
		r.ok, str(top), str(want), drawn_ok, gone])
	f.call("free_all")
	await _wait(3)
