extends SceneTree
## Toybox A5 (14 Dec 2026): the headless case of selftest 793 (engine/tools/selftest.d/793-home-voice.sh): the Home's
## voice (home/home_voice.gd) and its sound map (home/home_sound_map.gd) over a scripted walk in the landscape of
## res://boot/village.json, at dusk: 80 m at a walk from the meadow to the village river and two metres into it, six
## seconds standing in the water, 40 m back at a run; then build mode on (the beds duck), a game on stage (they fade, no
## steps), noon and midnight (birds, crickets). The feet are put where the walk is each frame (no body: the map reads
## a case's `feet_at`). Prints `HOME voice.<case> ok|fail <detail>`, `HOME voice ok` (or fail) and `HOME DONE`.
##   walk     at least 6 distinct cues over the walk (one-shots played and beds looped), never 4 s without a one-shot
##   steps    a footfall a stride: at a walk every 60 * stride / speed frames within 2, at a run too; grass or dirt on
##            land, `water` in the river
##   beds     the water bed rises as the river nears (never falls on the way in), -12 dB or more at its edge, silent
##            or under -35 dB 40 m out; the wind bed sounds
##   life     at dusk birds and crickets both; crickets in trains (three chirps within 15 frames)
##   duck     build mode lowers the water bed by 8 dB; a game on stage fades every bed out and stops the steps
##   clock    noon: birds and no crickets; midnight: crickets and no birds
##   counts   the voice's played and culled counts are its log's, apart

const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const Map := preload("res://kernel/world/home/home_sound_map.gd")

var ok_all := true
var node: Node3D
var voice: Node
var map: RefCounted
var day: Node
var feet := [Vector3.ZERO]
var stage := [-1]
var building := [false]
var valley: Object


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME voice.%s %s %s" % [n, "ok" if ok else "fail", detail])


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func run() -> void:
	TLStyle.set_headless(false)                      # a headless style grows no Home (day_case.gd "off_headless")
	node = CaseUtil.landscape(root, CaseUtil.walk())
	voice = node.get_meta(&"tl_home_voice") if node.has_meta(&"tl_home_voice") else null
	day = node.get_meta(&"tl_home_day") if node.has_meta(&"tl_home_day") else null
	if voice == null or day == null:
		say("walk", false, "no voice (%s) or day cycle (%s) under the landscape" % [voice, day])
		return finish()
	map = voice.get("map")
	map.set("feet_at", func() -> Vector3: return feet[0])
	map.set("grounded_at", func() -> bool: return true)
	voice.set("stage_at", func() -> int: return stage[0])
	voice.set("building_at", func() -> bool: return building[0])
	day.set("running", false)
	day.set("frame_of_day", 66600)                   # 18:30, dusk
	var b: RefCounted = node.get_meta(&"tl_build")
	valley = (b.call("layer", "land") as RefCounted).call("ground").get("valley")
	var vt: Object = valley.get("village")
	var rv: Dictionary = vt.get("river")
	var pts: PackedVector2Array = rv.pts
	var i := pts.size() / 2
	var tan := (pts[i + 1] - pts[i - 1]).normalized()
	var n := Vector2(-tan.y, tan.x)
	var edge := pts[i] + n * float(rv.half)
	if float(vt.call("river_dist", (edge + n * 70.0).x, (edge + n * 70.0).y)) < float(rv.half) + 60.0:
		n = -n
		edge = pts[i] + n * float(rv.half)
	var start := edge + n * 78.0
	var wet := edge - n * 2.0
	await _wait(3)
	var e0 := (voice.get("events") as Array).size()
	var walk_from: int = voice.get("frames")
	await go(start, wet, 2.3)                      # the walk in
	var walk_steps := (map.get("steps") as Array).duplicate()
	await stand(360)
	var run_from: int = voice.get("frames")
	await go(wet, wet + n * 42.0, 6.0)               # the run back
	var events: Array = (voice.get("events") as Array).slice(e0)
	walk_case(events, walk_from)
	steps_case(walk_steps, run_from)
	beds_case(walk_from)
	life_case(events)
	await duck_case(wet + n * 12.0)
	await clock_case()
	counts_case()
	finish()


func finish() -> void:
	print("HOME voice %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


## The feet from `a` to `b` at `speed` m/s on the ground, one frame at a time.
func go(a: Vector2, b: Vector2, speed: float) -> void:
	var d := a.distance_to(b)
	var frames := ceili(d / speed * 60.0)
	for f: int in frames + 1:
		var p := a.lerp(b, float(f) / frames)
		feet[0] = Vector3(p.x, float(valley.call("height", p.x, p.y)), p.y)
		await physics_frame


func stand(frames: int) -> void:
	await _wait(frames)


func walk_case(events: Array, from: int) -> void:
	var cues := {}
	var last := from
	var gap := 0
	for e: Array in events:
		if str(e[2]) == "played" or str(e[2]) == "loop":
			cues[str(e[1])] = true
		if str(e[2]) == "played":
			gap = maxi(gap, int(e[0]) - last)
			last = int(e[0])
	var names := cues.keys()
	names.sort()
	say("walk", names.size() >= 6 and gap <= 240, "%d distinct cues %s; the longest stretch without a one-shot %d frames (at most 240)" % [names.size(), str(names), gap])


func steps_case(walk_steps: Array, run_from: int) -> void:
	var all: Array = map.get("steps")
	var walk_f := []
	var run_f := []
	var grounds := {}
	for s: Array in all:
		grounds[str(s[1])] = true
	for s: Array in walk_steps:
		walk_f.append(int(s[0]))
	for s: Array in all:
		if int(s[0]) > run_from + 20:
			run_f.append(int(s[0]))
	var mean := func(fs: Array) -> float:
		if fs.size() < 3:
			return -1.0
		return float(int(fs[-1]) - int(fs[1])) / float(fs.size() - 2)
	var mw: float = mean.call(walk_f)
	var mr: float = mean.call(run_f)
	var ew := 60.0 * Map.stride_m(2.3) / 2.3
	var er := 60.0 * Map.stride_m(6.0) / 6.0
	var land_ok := grounds.has("grass") or grounds.has("dirt")
	say("steps", absf(mw - ew) <= 2.0 and absf(mr - er) <= 2.0 and land_ok and grounds.has("water"),
		"walk: %d steps every %.1f frames (stride %.2f m: %.1f); run: %d every %.1f (%.1f); grounds %s" % [walk_f.size(), mw, Map.stride_m(2.3), ew,
		run_f.size(), mr, er, str(grounds.keys())])


func beds_case(from: int) -> void:
	var rows: Array = map.get("rows")
	var inward := []
	for r: Array in rows:
		if int(r[0]) >= from and float(r[1]) < 1e6:
			inward.append(r)
	var falls := 0
	var at_edge := -100.0
	var far := 100.0
	var wind := -100.0
	var prev := -1000.0
	var prev_d := 1e9
	for r: Array in inward:
		var d := float(r[1])
		var db := float(r[2])
		if d < prev_d - 0.01:            # walking in
			if db < prev - 0.05:
				falls += 1
			prev = db
			prev_d = d
		if d <= 0.5:
			at_edge = maxf(at_edge, db)
		if d >= 40.0:
			far = minf(far, db) if far < 100.0 else db
		wind = maxf(wind, float(r[3]))
	say("beds", falls == 0 and at_edge >= -12.0 and far <= -35.0 and wind > -40.0 and not inward.is_empty(),
		"%d rows on the way: the water bed fell %d times, %.1f dB at the edge, %.1f dB 40 m out; wind up to %.1f dB" % [inward.size(), falls, at_edge, far, wind])


func life_case(events: Array) -> void:
	var birds := 0
	var chirps := []
	for e: Array in events:
		if str(e[2]) != "played":
			continue
		if str(e[1]) == "amb_day":
			birds += 1
		elif str(e[1]) == "amb_night":
			chirps.append(int(e[0]))
	var trains := 0
	for k: int in range(2, chirps.size()):
		if int(chirps[k]) - int(chirps[k - 2]) <= 15:
			trains += 1
	say("life", birds > 0 and chirps.size() >= 3 and trains > 0, "at dusk: %d birds, %d cricket chirps, %d in trains of three" % [birds, chirps.size(), trains])


func duck_case(at: Vector2) -> void:
	var levels: Dictionary = map.get("levels")
	var p := at + Vector2(0, 0)
	feet[0] = Vector3(p.x, float(valley.call("height", p.x, p.y)), p.y)
	await _wait(25)
	var open_db := float(levels.get(&"home_water", Map.SILENT))
	building[0] = true
	await _wait(25)
	var duck_db := float(levels.get(&"home_water", Map.SILENT))
	building[0] = false
	await _wait(25)
	stage[0] = 0
	var steps0 := (map.get("steps") as Array).size()
	var q := at + Vector2(8, 0)
	for f: int in 60:
		var r := at.lerp(q, f / 60.0)
		feet[0] = Vector3(r.x, float(valley.call("height", r.x, r.y)), r.y)
		await physics_frame
	await _wait(10)
	var silent := true
	for bed: StringName in levels:
		silent = silent and float(levels[bed]) <= Map.SILENT
	var stepped := (map.get("steps") as Array).size() - steps0
	stage[0] = -1
	say("duck", absf(duck_db - (open_db + Map.DUCK_DB)) < 0.6 and open_db > Map.SILENT and silent and stepped == 0,
		"water bed %.1f dB, %.1f in build mode; on stage every bed silent %s (%s), %d steps while the feet moved 8 m" % [open_db, duck_db, silent, str(levels), stepped])


func clock_case() -> void:
	var got := {}
	for at: int in [43200, 0]:
		day.set("frame_of_day", at)
		var e0 := (voice.get("events") as Array).size()
		await _wait(480)
		var ev: Array = (voice.get("events") as Array).slice(e0)
		got[at] = [ev.filter(func(e: Array) -> bool: return str(e[1]) == "amb_day" and str(e[2]) == "played").size(),
			ev.filter(func(e: Array) -> bool: return str(e[1]) == "amb_night" and str(e[2]) == "played").size()]
	say("clock", int(got[43200][0]) > 0 and int(got[43200][1]) == 0 and int(got[0][0]) == 0 and int(got[0][1]) > 0,
		"noon 8 s: %d birds, %d crickets; midnight 8 s: %d birds, %d crickets" % [got[43200][0], got[43200][1], got[0][0], got[0][1]])


func counts_case() -> void:
	var ev: Array = voice.get("events")
	var p := 0
	var c := 0
	for e: Array in ev:
		if str(e[2]) == "played":
			p += 1
		elif str(e[2]).begins_with("culled"):
			c += 1
	say("counts", ev.size() < 4096 and int(voice.get("played")) > 0 and p == int(voice.get("played")) and c == int(voice.get("culled")),
		"played %d, culled %d; the log's %d events: %d played, %d culled" % [voice.get("played"), voice.get("culled"), ev.size(), p, c])
