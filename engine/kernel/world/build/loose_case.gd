extends SceneTree
## Toybox A1 + B1 (14 Dec 2026): the headless case of selftest 805 (engine/tools/selftest.d/805-home-loose.sh): loose
## things (build/loose/loose.gd, loose_kinds.gd) in the toybox fixture (a floor, the Home's build, a real visitor walked
## by a person's wish, build mode and its rules). Prints `HOME loose.<case> ok|fail <detail>`, `HOME loose ok` (or
## fail) and `HOME DONE`. Frames, not wall clock.
##   kick      a ball put 6 m ahead, the walker runs through it: it leaves his boot, rolls on 3 m or more, knocks
##   goal      a rule `{"on":"enter","zone":1,"by":"toy","kind":"ball"}` counts the ball rolling into zone 1; a
##             `kind: cone` rule on the same zone does not fire; the walker's own entry fires neither
##   same      the goal again in a fresh world: the same frame, the ball at the same place to the bit
##   conserve  after 600 frames every thing is asleep or moving, none under the floor, at most 64 awake
##   reset     R puts every thing back at its saved pose, asleep; build mode coming on does too
##   cap       80 balls woken at once: at most 64 stay awake, the longest-still slept first
##   static    with the pool a loose piece is not drawn or collided as a static piece; without it (the build alone) it is
##   check     rules_check.gd refuses an unknown `by`, an unknown `kind`, a `kind` without `by: toy`; takes `reset`
##             with and without a zone; the saved form keeps `by`, `kind` and the zone in the contract's order

const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")
const HomeBuild := preload("res://kernel/world/build/home_build.gd")
const Check := preload("res://kernel/world/build/rules_check.gd")
const Loose := preload("res://kernel/world/build/loose/loose.gd")
const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const TMP := "user://tl_loose_case"

var ok_all := true
var _r := [false]


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME loose.%s %s %s" % [n, "ok" if ok else "fail", detail])


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func run() -> void:
	TLStyle.set_headless(false)
	CaseUtil.remove_dir(ProjectSettings.globalize_path(TMP))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP))
	check()
	await static_case()
	await kick()
	var g1: Dictionary = await goal(true)
	var g2: Dictionary = await goal(false)
	say("same", int(g1.get("frame", -1)) >= 0 and g1.get("frame") == g2.get("frame") and g1.get("xf") == g2.get("xf"),
		"goal on frame %s and %s; the ball at %s and %s" % [g1.get("frame"), g2.get("frame"), str(g1.get("xf", "")).left(60), str(g2.get("xf", "")).left(60)])
	await cap()
	CaseUtil.remove_dir(ProjectSettings.globalize_path(TMP))
	print("HOME loose %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func put(at: Vector3i, part: String, params := {}) -> Dictionary:
	var op := {"op": "put", "at": [at.x, at.y, at.z], "part": part, "rot": 0, "seed": 1}
	if not params.is_empty():
		op["params"] = params
	return op


func pool(f: RefCounted) -> RefCounted:
	return ((f.get("bm") as Node).get("toybox") as RefCounted).get("loose")


func centre(lp: RefCounted, a: Vector3i) -> Vector3:
	var t: Dictionary = lp.call("at", a)
	var xf: Transform3D = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
	return xf * (t.local as Transform3D).origin


# ------------------------------------------------------------------ cases
func kick() -> void:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0, 0, 12))
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", [put(Vector3i(0, 0, 6), "ball", {"radius": 0.25})])
	await f.call("frames", 3)
	var lp := pool(f)
	var a := Vector3i(0, 0, 6)
	var c0 := centre(lp, a) if not (lp.call("at", a) as Dictionary).is_empty() else Vector3.INF
	var voice: Node = f.get("voice")
	var knocks0: int = voice.call("count", "hit_rubber", "played")
	for i: int in 110:
		await f.call("frame", Vector3(0, 0, -5.0))
	await f.call("frames", 150)
	var c1 := centre(lp, a) if not (lp.call("at", a) as Dictionary).is_empty() else Vector3.INF
	var knocks: int = int(voice.call("count", "hit_rubber", "played")) - knocks0
	var st: Dictionary = lp.get("stats")
	say("kick", bool(r.ok) and c0 != Vector3.INF and c1 != Vector3.INF and c0.z - c1.z >= 3.0 and int(st.kicks) >= 1 and knocks >= 1,
		"put %s; the ball from %s to %s (%.1f m on), %d kicks, %d knocks heard" % [r.ok, str(c0), str(c1), c0.z - c1.z, int(st.kicks), knocks])
	f.call("free_all")
	await _wait(3)


func goal(first: bool) -> Dictionary:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 12.5))              # straight behind the ball's centre
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", [put(Vector3i(0, 0, 6), "ball", {"radius": 0.25}), put(Vector3i(6, 0, 6), "cone"),
		{"op": "zone", "id": 1, "box": [[-3, 0, -6], [3, 3, -2]], "look": "none"},
		{"op": "rule", "id": 1, "when": {"on": "enter", "zone": 1, "by": "toy", "kind": "ball"}, "do": [{"do": "add", "counter": "goals", "by": 1}]},
		{"op": "rule", "id": 2, "when": {"on": "enter", "zone": 1, "by": "toy", "kind": "cone"}, "do": [{"do": "add", "counter": "cones", "by": 1}]},
		{"op": "rule", "id": 3, "when": {"on": "enter", "zone": 1}, "do": [{"do": "add", "counter": "walker", "by": 1}]}])
	await f.call("frames", 3)
	var lp := pool(f)
	var run_: RefCounted = (f.get("p") as RefCounted).get("run")
	var at_goal := -1
	var walker_in := -1
	for i: int in 420:
		var wish := Vector3(0, 0, -5.0) if i < 70 else Vector3.ZERO
		await f.call("frame", wish)
		var cs: Dictionary = run_.get("counters")
		if at_goal < 0 and int(cs.get("goals", 0)) > 0:
			at_goal = int((f.get("bm") as Node).get("frames"))
		if walker_in < 0 and int(cs.get("walker", 0)) > 0:
			walker_in = int((f.get("bm") as Node).get("frames"))
	var cs2: Dictionary = run_.get("counters")
	var t: Dictionary = lp.call("at", Vector3i(0, 0, 6))
	var xf: Transform3D = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM) if not t.is_empty() else Transform3D()
	var out := {"frame": at_goal, "xf": xf}
	if first:
		say("goal", bool(r.ok) and at_goal > 0 and int(cs2.get("goals", 0)) == 1 and int(cs2.get("cones", 0)) == 0,
			"ops %s %s; the ball entered zone 1 on frame %d: goals %d, cones %d (the cone stayed home), the walker's own rule %s" % [r.ok, r.get("reason", ""),
			at_goal, int(cs2.get("goals", 0)), int(cs2.get("cones", 0)), "fired on frame %d" % walker_in if walker_in >= 0 else "did not fire"])
		await f.call("frames", 180)
		await conserve(f)
		await reset(f)
	f.call("free_all")
	await _wait(3)
	return out


func conserve(f: RefCounted) -> void:
	var lp := pool(f)
	var bad := []
	var asleep := 0
	var moving := 0
	for a: Vector3i in (lp.get("things") as Dictionary):
		var t: Dictionary = lp.call("at", a)
		var c := centre(lp, a)
		var v: Vector3 = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
		var sl: bool = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING)
		if sl:
			asleep += 1
		elif v.length() > 0.0:
			moving += 1
		if c.y < -0.2 or is_nan(c.x):
			bad.append("%s at %s" % [str(a), str(c)])
	var n := (lp.get("things") as Dictionary).size()
	say("conserve", bad.is_empty() and asleep + moving == n and int(lp.get("awake")) <= Loose.AWAKE_MAX,
		"%d things after 600 frames: %d asleep, %d moving, %d lost %s; awake %d" % [n, asleep, moving, bad.size(), str(bad), int(lp.get("awake"))])


func reset(f: RefCounted) -> void:
	var lp := pool(f)
	lp.set("reset_at", func() -> bool: return _r[0])
	_r[0] = true
	await f.call("frame")
	_r[0] = false
	await f.call("frames", 2)
	var off := 0.0
	var awake := 0
	for a: Vector3i in (lp.get("things") as Dictionary):
		var t: Dictionary = lp.call("at", a)
		var xf: Transform3D = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
		off = maxf(off, xf.origin.distance_to((t.home as Transform3D).origin))
		if not bool(PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING)):
			awake += 1
	# build mode coming on puts things home too: kick the ball off first
	var t0: Dictionary = lp.call("at", Vector3i(0, 0, 6))
	PhysicsServer3D.body_set_state(t0.body, PhysicsServer3D.BODY_STATE_SLEEPING, false)
	PhysicsServer3D.body_set_state(t0.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3(3, 2, 0))
	await f.call("frames", 20)
	var moved := centre(lp, Vector3i(0, 0, 6)).distance_to((t0.home as Transform3D) * (t0.local as Transform3D).origin)
	(f.get("bm") as Node).call("enter")
	await f.call("frames", 2)
	var back := centre(lp, Vector3i(0, 0, 6)).distance_to((t0.home as Transform3D) * (t0.local as Transform3D).origin)
	(f.get("bm") as Node).call("leave", "case")
	await f.call("frames", 2)
	say("reset", off < 0.001 and awake == 0 and moved > 0.5 and back < 0.001,
		"after R every thing within %.4f m of its saved pose, %d awake; a ball sent %.1f m off is %.4f m from home once build mode comes on" % [off, awake, moved, back])


func cap() -> void:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0, 0, 28))
	var b: RefCounted = f.get("b")
	var ops := []
	for i: int in 80:
		ops.append(put(Vector3i(-18 + (i % 10) * 4, 0, -18 + (i / 10) * 4), "ball", {"radius": 0.3}))
	var r: Dictionary = b.call("apply", ops)
	await f.call("frames", 3)
	var lp := pool(f)
	var n := (lp.get("things") as Dictionary).size()
	var i := 0
	var keys: Array = (lp.get("things") as Dictionary).keys()
	keys.sort()
	for a: Vector3i in keys:
		var t: Dictionary = lp.call("at", a)
		t.still = i                                # the later in anchor order, the longer it was still
		PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING, false)
		i += 1                                     # awake, at rest: its stillness counts on
	await f.call("frames", 2)
	var awake := 0
	var first_kept := 0
	for k: int in keys.size():
		var t: Dictionary = lp.call("at", keys[k])
		if not bool(PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING)):
			awake += 1
			if k < 16:
				first_kept += 1
	var st: Dictionary = lp.get("stats")
	say("cap", bool(r.ok) and n == 80 and awake <= Loose.AWAKE_MAX and int(st.slept) >= 16 and first_kept == 16,
		"%d balls woken: %d awake, %d put to sleep by the cap; the 16 stillest first: %s" % [n, awake, int(st.slept), first_kept == 16])
	f.call("free_all")
	await _wait(3)


func static_case() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var hb: RefCounted = HomeBuild.new(holder, null, {})
	hb.call("apply", [put(Vector3i(-4, 0, 0), "ball"), put(Vector3i(4, 0, 0), "cone")])
	hb.call("flush")
	var alone: Dictionary = (hb.call("layer", "pieces") as RefCounted).call("figures")
	hb.call("free_all")
	holder.free()
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0, 0, 12))
	var b: RefCounted = f.get("b")
	b.call("apply", [put(Vector3i(-4, 0, 0), "ball"), put(Vector3i(4, 0, 0), "cone"), put(Vector3i(8, 0, 0), "bench")])
	await f.call("frames", 4)
	var drawn := []
	for h: Node in (f.get("land") as Node).find_children("HomePieces", "", true, false):
		for sec: Node in h.get_children():
			for mm: Node in sec.get_children():
				drawn.append(str(mm.name).get_slice("_", 0))
	var lp := pool(f)
	var n := (lp.get("things") as Dictionary).size()
	var loose_drawn := drawn.filter(func(x: String) -> bool: return x == "ball" or x == "cone")
	var parts := []
	for a: Vector3i in (b.call("layer", "pieces").get("pieces") as Dictionary):
		parts.append(str(b.call("layer", "pieces").get("pieces")[a].part))
	say("static", int(alone.multimeshes) >= 2 and n == 2 and loose_drawn.is_empty() and drawn.has("bench"),
		"the build alone draws the ball and cone as pieces (%d multimeshes); with the pool %d loose things %s of pieces %s, the static draws %s" % [
		int(alone.multimeshes), n, str((lp.get("things") as Dictionary).keys()), str(parts), str(drawn)])
	f.call("free_all")
	await _wait(3)


func check() -> void:
	var base := {"op": "rule", "id": 1, "do": [{"do": "add", "counter": "goals", "by": 1}]}
	var rows := [
		[{"on": "enter", "zone": 1, "by": "cat"}, "by"], [{"on": "enter", "zone": 1, "by": "toy", "kind": "dragon"}, "kind"],
		[{"on": "enter", "zone": 1, "kind": "ball"}, "kind"], [{"on": "use", "zone": 1, "by": "toy"}, "unknown key"],
		[{"on": "enter", "zone": 1, "by": "toy", "kind": "ball"}, ""], [{"on": "leave", "zone": 1, "by": "toy"}, ""]]
	var bad := []
	for row: Array in rows:
		var op := base.duplicate(true)
		op["when"] = row[0]
		var why: String = Check.rule_malformed(op)
		if (row[1] == "" and why != "") or (row[1] != "" and not why.contains(str(row[1]))):
			bad.append("%s -> '%s'" % [str(row[0]), why])
	for d: Array in [[[{"do": "reset"}], ""], [[{"do": "reset", "zone": 2}], ""], [[{"do": "reset", "zone": 0}], "zone"]]:
		var op := base.duplicate(true)
		op["when"] = {"on": "every", "frames": 60}
		op["do"] = d[0]
		var why: String = Check.rule_malformed(op)
		if (d[1] == "" and why != "") or (d[1] != "" and not why.contains(str(d[1]))):
			bad.append("%s -> '%s'" % [str(d[0]), why])
	var saved: Dictionary = Check.rule_of({"id": 3, "when": {"kind": "ball", "by": "toy", "zone": 2.0, "on": "enter"},
		"do": [{"zone": 2.0, "do": "reset"}, {"do": "reset"}]})
	var text := JSON.stringify(saved, "", false)
	var want := "{\"id\":3,\"when\":{\"on\":\"enter\",\"zone\":2,\"by\":\"toy\",\"kind\":\"ball\"},\"do\":[{\"do\":\"reset\",\"zone\":2},{\"do\":\"reset\"}]}"
	say("check", bad.is_empty() and text == want, "%d refusals as meant%s; saved %s" % [rows.size() + 3 - bad.size(),
		"" if bad.is_empty() else ", BAD " + "; ".join(bad), text])
