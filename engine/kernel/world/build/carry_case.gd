extends SceneTree
## Toybox A9 (14 Dec 2026): the headless case of selftest 806 (engine/tools/selftest.d/806-home-carry.sh): pick it up
## (loose/carry.gd: the walker's hands, E to pick up and set down, Q to throw) in the toybox fixture. Prints
## `HOME carry.<case> ok|fail <detail>`, `HOME carry ok` (or fail) and `HOME DONE`. Frames, not wall clock.
##   pick     walking up to a sign the prompt says "pick up sign"; E takes it (not drawn where it stood, his pace 0.8)
##   set      E two cells ahead sets it down as ONE batch of `lift` + `put`; one undo puts it back where it stood
##   refuse   a block in the cell ahead: E keeps it in his arms and says why (the blocks' reason); no batch
##   use      in a zone a rule fires `on: use`, E fires the rule and picks nothing up
##   throw    a ball thrown (Q) lands further than one let go (E), the walker standing still
##   same     the throw again in a fresh world: the ball at the same place to the bit

const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")

var ok_all := true
var _e := [false]
var _q := [false]


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME carry.%s %s %s" % [n, "ok" if ok else "fail", detail])


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func run() -> void:
	TLStyle.set_headless(false)
	await pick_set()
	await refuse()
	await use()
	var a: Vector3 = await throw(true)
	var b: Vector3 = await throw(false)
	say("same", a != Vector3.INF and a == b, "the thrown ball at %s and %s" % [str(a), str(b)])
	print("HOME carry %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func hands(f: RefCounted) -> RefCounted:
	var c: RefCounted = ((f.get("bm") as Node).get("toybox") as RefCounted).get("carry")
	c.set("use_at", func() -> bool: return _e[0])
	c.set("throw_at", func() -> bool: return _q[0])
	return c


func press(f: RefCounted, which: Array) -> void:
	which[0] = true
	await f.call("frame", Vector3.ZERO, which == _e)
	which[0] = false
	await f.call("frames", 3)


func walk_to(f: RefCounted, z: float, speed := 3.0) -> void:
	var v: Node3D = f.get("v")
	for i: int in 300:
		if v.feet.z <= z:
			break
		await f.call("frame", Vector3(0, 0, -speed))
	await f.call("frames", 12)


func pick_set() -> void:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 14.5))
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", [{"op": "put", "at": [0, 0, 8], "part": "sign", "rot": 0, "seed": 1}])
	await f.call("frames", 3)
	var c := hands(f)
	var v: Node3D = f.get("v")
	var pl: RefCounted = b.call("layer", "pieces")
	await walk_to(f, 10.2)
	var prompt := str(c.get("prompt"))
	await press(f, _e)
	var held: Dictionary = c.get("held")
	var hidden := (pl.get("hidden") as Dictionary).has(Vector3i(0, 0, 8))
	var pace := float(v.get_meta(&"tl_pace_k", 1.0))
	say("pick", bool(r.ok) and prompt == "pick up sign" and str(held.get("what", "")) == "piece" and hidden and is_equal_approx(pace, 0.8),
		"put %s; the prompt \"%s\"; E took a %s (not drawn where it stood: %s); his pace x%.2f" % [r.ok, prompt, str(held.get("what", "nothing")), hidden, pace])
	await walk_to(f, 7.2)
	var target: Dictionary = c.get("_target")
	var cell: Vector3i = target.get("cell", Vector3i(0, -99, 0))
	var hist0 := (b.get("edits").get("history") as Array).size()
	await press(f, _e)
	var hist: Array = b.get("edits").get("history")
	var last: Dictionary = hist[hist.size() - 1] if not hist.is_empty() else {}
	var kinds := []
	for op: Dictionary in last.get("ops", []):
		kinds.append(str(op.op))
	var moved: bool = (pl.get("pieces") as Dictionary).has(cell) and not (pl.get("pieces") as Dictionary).has(Vector3i(0, 0, 8))
	var hist_n := hist.size()
	b.call("undo")
	var back: bool = (pl.get("pieces") as Dictionary).has(Vector3i(0, 0, 8)) and not (pl.get("pieces") as Dictionary).has(cell)
	say("set", hist_n == hist0 + 1 and kinds == ["lift", "put"] and moved and back and (c.get("held") as Dictionary).is_empty(),
		"E set it down at %s as one batch %s (it moved: %s); one undo put it back at (0, 0, 8): %s" % [str(cell), str(kinds), moved, back])
	f.call("free_all")
	await _wait(3)


func refuse() -> void:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 12.5))
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", Fixture.flat([{"op": "put", "at": [0, 0, 11], "part": "sign", "rot": 0, "seed": 1},
		Fixture.fill(Vector3i(0, 0, 10), Vector3i(0, 0, 10))]))
	await f.call("frames", 3)
	var c := hands(f)
	await press(f, _e)
	var picked := not (c.get("held") as Dictionary).is_empty()
	var t: Dictionary = c.get("_target")
	var hist1 := (b.get("edits").get("history") as Array).size()
	await press(f, _e)
	var still: bool = not (c.get("held") as Dictionary).is_empty()
	var said := str(c.get("said"))
	say("refuse", bool(r.ok) and picked and str(t.get("cell")) == str(Vector3i(0, 0, 10)) and str(t.get("why", "")) != "" and still \
		and said.begins_with("cannot set it down: ") and (b.get("edits").get("history") as Array).size() == hist1,
		"picked up: %s; the cell ahead %s holds a block: the ghost says \"%s\"; E: still held %s, said \"%s\", no batch" % [picked, str(t.get("cell")),
		str(t.get("why", "")), still, said])
	f.call("free_all")
	await _wait(3)


func use() -> void:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 10.5))
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", [{"op": "put", "at": [0, 0, 9], "part": "sign", "rot": 0, "seed": 1},
		{"op": "zone", "id": 1, "box": [[-1, 0, 10], [1, 1, 11]], "look": "pad", "name": "Lever"},
		{"op": "rule", "id": 1, "when": {"on": "use", "zone": 1}, "do": [{"do": "add", "counter": "pulls", "by": 1}]}])
	await f.call("frames", 3)
	var c := hands(f)
	var p: RefCounted = f.get("p")
	f.get("e_now")[0] = false
	_e[0] = true
	await f.call("frame", Vector3.ZERO, true)
	_e[0] = false
	await f.call("frames", 3)
	var pulls := int((p.get("run").get("counters") as Dictionary).get("pulls", 0))
	say("use", bool(r.ok) and pulls == 1 and (c.get("held") as Dictionary).is_empty(),
		"in the Lever zone with a sign in reach, E fired the rule (pulls %d) and picked nothing up (%s)" % [pulls, str(c.get("held"))])
	f.call("free_all")
	await _wait(3)


## The thrown ball's place 150 frames after a throw (`first`: also lets one go and compares).
func throw(first: bool) -> Vector3:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 14.5))
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", [{"op": "put", "at": [0, 0, 12], "part": "ball", "rot": 0, "seed": 1, "params": {"radius": 0.2}},
		{"op": "put", "at": [6, 0, 6], "part": "cone", "rot": 0, "seed": 1}])
	await f.call("frames", 3)
	var c := hands(f)
	var lp: RefCounted = ((f.get("bm") as Node).get("toybox") as RefCounted).get("loose")
	var v: Node3D = f.get("v")
	await press(f, _e)
	var a1: Variant = (c.get("held") as Dictionary).get("at")
	var from1: Vector3 = v.feet
	await press(f, _q)
	await f.call("frames", 150)
	var thrown: Vector3 = lp.call("centre_of", a1) if a1 is Vector3i else Vector3.INF
	if first:
		b.call("apply", [{"op": "put", "at": [0, 0, 13], "part": "ball", "rot": 0, "seed": 1, "params": {"radius": 0.2}}])
		await f.call("frames", 3)
		await press(f, _e)
		var a2: Variant = (c.get("held") as Dictionary).get("at")
		var from2: Vector3 = v.feet
		await press(f, _e)
		await f.call("frames", 150)
		var dropped: Vector3 = lp.call("centre_of", a2) if a2 is Vector3i else Vector3.INF
		var d1 := Vector2(thrown.x - from1.x, thrown.z - from1.z).length()
		var d2 := Vector2(dropped.x - from2.x, dropped.z - from2.z).length()
		say("throw", bool(r.ok) and a1 is Vector3i and a2 is Vector3i and a1 != a2 and d1 > d2 + 3.0,
			"Q threw ball %s %.1f m from where he stood; E let ball %s go %.1f m from him; thrown %d, let go %d" % [str(a1), d1, str(a2), d2,
			int(c.get("stats").thrown), int(c.get("stats").let_go)])
	f.call("free_all")
	await _wait(3)
	return thrown
