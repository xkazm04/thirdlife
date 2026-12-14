extends RefCounted
## Toybox A6 "Neighbours use your build" (14 Dec 2026, A/1 #6 with B/1's unpicked #10 "Villagers who try it";
## docs/plans/toybox-2026-12-14): when the Home's rules make a run (a zone whose `enter` rule starts it and a zone whose
## `enter` rule finishes it), residents come and try it, one setting off every SET_OFF frames, each through a person's
## hand (resident.gd: newcomer, regular, sharp in turn, TRIES_EACH tries a hand). A sign over the start reads what they
## made of it, "tried 6 · newcomer 0 of 2 · regular 1 of 2 · sharp 2 of 2 · best 9.4 s", for the builder to read.
## Residents never fire the rules (they are not the visitor), never enter a pack's space, never touch the saved Home.
## They go (and the tally is kept) when build mode comes on or a game takes the stage; a changed course starts a new
## tally. The tally lives for the visit (nothing is written).

const Resident := preload("res://kernel/world/build/resident.gd")
const Check := preload("res://kernel/world/build/rules_check.gd")
const HANDS := ["newcomer", "regular", "sharp"]
const TRIES_EACH := 2
const SET_OFF := 150                     # frames between two residents setting off
const AT_ONCE := 3

var host: Node = null                    # build_mode.gd
var on := true
var course := {}                         # {"route": [{"box", "at"}], "key": the course's identity} or {}
var walking: Array = []                  # resident.gd, setting-off order
var tally := {}                          # hand -> {"tried", "finished", "best"}
var tries := 0                           # residents set off on this course
var sign: Label3D = null
var stats := {"set_off": 0, "finished": 0, "fallen": 0, "timed_out": 0}
var _next := 0
var _rev := -1


func _init(h: Node) -> void:
	host = h


func tick(frame: int) -> void:
	if not on or host == null:
		return
	var stage := int(host.call("_stage")) if host.has_method("_stage") else -1
	if bool(host.get("active")) or stage >= 0:
		_send_home()
		return
	var rl: RefCounted = (host.get("build") as RefCounted).call("layer", "rules") if host.get("build") != null else null
	if rl == null:
		return
	if int(rl.get("revision")) != _rev:
		_rev = int(rl.get("revision"))
		var c := course_of(rl)
		if str(c.get("key", "")) != str(course.get("key", "")):
			_send_home()
			course = c
			tally.clear()
			tries = 0
			_next = frame + 60
	if course.is_empty():
		return
	if frame >= _next and tries < HANDS.size() * TRIES_EACH and walking.size() < AT_ONCE:
		var sp: Object = _space()
		var root: Node3D = (host.get("build") as RefCounted).get("root")
		if sp != null and root != null:
			var hand: String = HANDS[tries % HANDS.size()]
			walking.append(Resident.new(sp, root, hand, tries + 1, course.route))
			tries += 1
			stats.set_off += 1
			var t: Dictionary = tally.get(hand, {"tried": 0, "finished": 0, "best": 0})
			t.tried = int(t.tried) + 1
			tally[hand] = t
		_next = frame + SET_OFF
	for r: RefCounted in walking.duplicate():
		r.call("tick", frame)
		if bool(r.get("done")):
			_record(r)
			r.call("free_all")
			walking.erase(r)
	_sign()


## The run the rules make: {"route": [start, checkpoints in rule order, finish] as {"box", "at" (floor centre)},
## "key"} or {} when there is no zone whose `enter` starts a run and none whose `enter` finishes one.
static func course_of(rl: RefCounted) -> Dictionary:
	var zones: Dictionary = rl.get("zones")
	var rules: Dictionary = rl.get("rules")
	var ids: Array = rules.keys()
	ids.sort()
	var start := -1
	var finish := -1
	var checks := []
	for rid: int in ids:
		var w: Dictionary = rules[rid].when
		if str(w.on) != "enter" or w.has("by") or not zones.has(int(w.get("zone", 0))):
			continue
		for e: Dictionary in rules[rid].do:
			match str(e.do):
				"start":
					if start < 0:
						start = int(w.zone)
				"finish":
					if finish < 0:
						finish = int(w.zone)
				"checkpoint":
					if not checks.has(int(w.zone)):
						checks.append(int(w.zone))
	if start < 0 or finish < 0 or start == finish:
		return {}
	var route := []
	var key := ""
	var order: Array = [start]
	for z: int in checks:
		if z != start and z != finish:
			order.append(z)
	order.append(finish)
	for z: int in order:
		var box: Array = zones[z].box
		route.append({"box": box, "at": Check.floor_centre(box)})
		key += "%d:%s;" % [z, str(box)]
	return {"route": route, "key": key}


## The sign's line: "tried 6 · newcomer 0 of 2 · regular 1 of 2 · sharp 2 of 2 · best 9.4 s".
func line() -> String:
	if tries == 0:
		return ""
	var parts := ["tried %d" % tries]
	var best := 0
	for h: String in HANDS:
		if tally.has(h):
			parts.append("%s %d of %d" % [h, int(tally[h].finished), int(tally[h].tried)])
			if int(tally[h].best) > 0 and (best == 0 or int(tally[h].best) < best):
				best = int(tally[h].best)
	if best > 0:
		parts.append("best %.1f s" % (best / 60.0))
	return " · ".join(parts)


func free_all() -> void:
	_send_home()
	if sign != null and is_instance_valid(sign):
		sign.queue_free()
	sign = null


func _record(r: RefCounted) -> void:
	var hand := str(r.get("hand"))
	var t: Dictionary = tally.get(hand, {"tried": 1, "finished": 0, "best": 0})
	if bool(r.get("finished")):
		t.finished = int(t.finished) + 1
		var f := int(r.get("frames"))
		t.best = f if int(t.best) == 0 else mini(int(t.best), f)
		stats.finished += 1
	elif int(r.get("falls")) > Resident.FALLS_MAX:
		stats.fallen += 1
	else:
		stats.timed_out += 1
	tally[hand] = t


func _send_home() -> void:
	for r: RefCounted in walking:
		r.call("free_all")
	walking.clear()


func _sign() -> void:
	var text := line()
	if text == "" or course.is_empty():
		if sign != null and is_instance_valid(sign):
			sign.visible = false
		return
	if sign == null or not is_instance_valid(sign):
		var root: Node3D = (host.get("build") as RefCounted).get("root")
		if root == null:
			return
		sign = Label3D.new()
		sign.name = "ResidentsSign"
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.pixel_size = 0.006
		sign.outline_size = 10
		root.add_child(sign)
	sign.position = (course.route[0].at as Vector3) + Vector3(0.0, 3.2, 0.0)
	sign.text = text
	sign.visible = true


func _space() -> Object:
	var pl: RefCounted = (host.get("build") as RefCounted).call("layer", "pieces")
	var ctx: Variant = pl.get("ctx") if pl != null else null
	return (ctx as Dictionary).get("space") if ctx is Dictionary else null
