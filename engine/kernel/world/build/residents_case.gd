extends SceneTree
## Toybox A6 (14 Dec 2026): the headless case of selftest 810 (engine/tools/selftest.d/810-home-residents.sh):
## neighbours use your build (residents.gd, resident.gd) in the toybox fixture: a course of a Start pad, a low wall to hop,
## a Checkpoint, a second wall and a Finish flag, the visitor standing off to the side. Prints
## `HOME residents.<case> ok|fail <detail>`, `HOME residents ok` (or fail) and `HOME DONE`. Frames, not wall clock.
##   course   the rules' run is read as a route: start, checkpoint, finish
##   try      six residents (newcomer, regular, sharp, twice each) try it; finishes order newcomer <= regular <= sharp,
##            the best times sharp <= regular <= newcomer among those who finished; the sign reads the tally; the
##            visitor's own rules never fired (no run started)
##   same     the course again in a fresh world: the same tally and times
##   home     build mode coming on sends every resident home (no body, no figure left)

const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")
const Residents := preload("res://kernel/world/build/residents.gd")

var ok_all := true


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME residents.%s %s %s" % [n, "ok" if ok else "fail", detail])


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func run() -> void:
	TLStyle.set_headless(false)
	var a: Dictionary = await course(true)
	var b: Dictionary = await course(false)
	say("same", str(a.get("tally")) != "" and str(a.get("tally")) == str(b.get("tally")),
		"%s | %s" % [str(a.get("tally")), str(b.get("tally"))])
	print("HOME residents %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


static func fill(lo: Vector3i, hi: Vector3i) -> Array:
	return Fixture.fill(lo, hi)


func course(first: bool) -> Dictionary:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(20.5, 0, 20.5))
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", Fixture.flat([fill(Vector3i(-4, 0, 4), Vector3i(4, 0, 4)), fill(Vector3i(-4, 0, -5), Vector3i(4, 0, -5)),
		{"op": "zone", "id": 1, "box": [[-1, 0, 9], [1, 1, 11]], "look": "pad", "name": "Start"},
		{"op": "zone", "id": 2, "box": [[-2, 0, -1], [2, 1, 1]], "look": "pad", "name": "Checkpoint"},
		{"op": "zone", "id": 3, "box": [[-1, 0, -12], [1, 1, -10]], "look": "flag", "name": "Finish"},
		{"op": "rule", "id": 1, "when": {"on": "enter", "zone": 1}, "do": [{"do": "start", "run": "Course"}]},
		{"op": "rule", "id": 2, "when": {"on": "enter", "zone": 2}, "if": [{"running": true}], "do": [{"do": "checkpoint", "zone": 2}]},
		{"op": "rule", "id": 3, "when": {"on": "enter", "zone": 3}, "if": [{"running": true}], "do": [{"do": "finish"}]}]))
	await f.call("frames", 3)
	var bm: Node = f.get("bm")
	var res: RefCounted = (bm.get("toybox") as RefCounted).get("residents")
	var route: Array = (res.get("course") as Dictionary).get("route", [])
	if first:
		var ats := []
		for w: Dictionary in route:
			ats.append(str(w.at))
		say("course", bool(r.ok) and route.size() == 3, "ops %s %s; the route %s" % [r.ok, r.get("reason", ""), ", ".join(ats)])
	var seen := 0
	for i: int in 6000:
		await f.call("frame")
		seen = maxi(seen, (res.get("walking") as Array).size())
		if int(res.get("tries")) >= 6 and (res.get("walking") as Array).is_empty():
			break
	var tally: Dictionary = res.get("tally")
	var fin := func(h: String) -> int: return int((tally.get(h, {}) as Dictionary).get("finished", 0))
	var best := func(h: String) -> int: return int((tally.get(h, {}) as Dictionary).get("best", 0))
	var order_ok: bool = fin.call("newcomer") <= fin.call("regular") and fin.call("regular") <= fin.call("sharp")
	var times := []
	for h: String in ["sharp", "regular", "newcomer"]:
		if int(best.call(h)) > 0:
			times.append(int(best.call(h)))
	var times_ok := true
	for i: int in range(1, times.size()):
		times_ok = times_ok and times[i - 1] <= times[i]
	var line: String = res.call("line")
	var sign: Label3D = res.get("sign")
	var runs := int((f.get("p") as RefCounted).get("run").get("running"))
	var out := {"tally": "%s %s" % [line, str(tally)]}
	if first:
		say("try", int(res.get("tries")) == 6 and order_ok and times_ok and fin.call("sharp") >= 1 and sign != null and sign.text == line and runs == 0,
			"\"%s\"; %d at once at most; set off %s; the visitor's run going: %s" % [line, seen, str(res.get("stats")), runs == 1])
		await f.call("frame")
		res.set("_next", 0)
		res.set("tries", 0)
		await f.call("frames", 3)
		var walking := (res.get("walking") as Array).size()
		bm.call("enter")
		await f.call("frames", 3)
		var left := 0
		for n: Node in (b.get("root") as Node3D).get_children():
			if str(n.name).begins_with("Resident_") and not n.is_queued_for_deletion():
				left += 1
		say("home", walking >= 1 and (res.get("walking") as Array).is_empty() and left == 0,
			"%d walking when build mode came on; after: %d walking, %d figures left" % [walking, (res.get("walking") as Array).size(), left])
	f.call("free_all")
	await _wait(3)
	return out
