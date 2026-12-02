extends SceneTree
## WP-08-04 (night of 2 Dec 2026): arrive where you left, on your feet (engine/tools/selftest.d/772-home-place.sh).
## In the landscape of res://boot/village.json (CaseUtil.landscape: the Home grown, build mode and its nodes mounted),
## a real visitor body (visitor.gd) set up where the walk starts, build mode opened on a scratch folder as a person's
## walk opens it. A visit's walk is made as boot makes it for a person (boot/arrive.gd `apply`); leaving frees the
## landscape (build mode and home/home_place.gd save as they do when the Home goes). Prints
## `HOME place.<case> ok|fail <detail>`, `HOME place ok` when all pass, and `HOME DONE`. Frames, not wall clock.
##   keeps   moved 40 m and turned: the next visit starts within 0.5 m of where he stood, facing within 5 degrees
##   floor   on a 5 x 5 plank floor three cells up under a roof: the next visit's feet are on the floor (within 0.1 m),
##           not on the ground under it, not on the roof
##   lump    the playtest's lump (a 4 x 4 x 4 stone cube round the road start) and no place file: his capsule overlaps
##           no block, and 60 frames of W move him more than 1 m
##   replay  arrive.gd `apply` leaves the walk untouched when the start is not a person's (a recorded or replayed walk)
##           and home_place.gd stays off; with TL_EXE_START set the environment wins as before and it stays off; a
##           person's walk starts at the saved place, one metre of facing ahead, and turns it on

const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const Visitor := preload("res://kernel/world/visitor.gd")
const Blocks := preload("res://kernel/world/build/blocks.gd")
const TMP := "user://tl_place_case"
const WALK := 4.5

var ok_all := true
var walk0: Dictionary
var land: Node3D = null
var v: Node3D = null
var bm: Node = null
var t := 0
var far := false                        # while true, build mode's protection hears he is far away (blocks may go where he stands)


func _initialize() -> void:
	call_deferred("run")


func say(case_name: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME place.%s %s %s" % [case_name, "ok" if ok else "fail", detail])


func run() -> void:
	TLStyle.set_headless(false)                 # the Home grows only where it is drawn (as command_case.gd)
	walk0 = CaseUtil.walk()
	var place: GDScript = load("res://kernel/world/home/home_place.gd") if ResourceLoader.exists("res://kernel/world/home/home_place.gd") else null
	if place != null:
		place.call("enable", true)              # a person's visits (each visit's arrive.gd `apply` says so again)
	var tmp := ProjectSettings.globalize_path(TMP)
	CaseUtil.remove_dir(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	await keeps_case(tmp.path_join("keeps"))
	await floor_case(tmp.path_join("floor"))
	await lump_case(tmp.path_join("lump"))
	replay_case(tmp.path_join("replay"))
	CaseUtil.remove_dir(tmp)
	print("HOME place %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func arrive_script() -> GDScript:
	return load("res://boot/arrive.gd") if ResourceLoader.exists("res://boot/arrive.gd") else null


func a3(a: Variant) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## One visit: the walk as boot makes it for a person, the village, a visitor at the walk's start, build mode opened on `d`.
func visit(d: String) -> void:
	DirAccess.make_dir_recursive_absolute(d)
	var walk: Dictionary = walk0.duplicate(true)
	var a := arrive_script()
	if a != null:
		a.call("apply", walk, true, d)
	var script: Array = walk.get("player", [])
	var at := a3(script[0][1])
	var facing := Vector3.FORWARD
	for k: int in range(1, script.size()):
		var dd := a3(script[k][1]) - at
		if dd.length() > 0.5:
			facing = dd
			break
	land = CaseUtil.landscape(root, walk)
	v = Visitor.new()
	land.add_child(v)
	v.setup(at, facing)
	v.steer_on()
	bm = land.get_meta(&"tl_build_mode")
	bm.set("feet_at", func() -> Vector3: return Vector3(5000, 0, 5000) if far or not is_instance_valid(v) else v.feet)
	if land.has_meta(&"tl_home_place"):
		(land.get_meta(&"tl_home_place") as Node).set("visitor", v)
	bm.open(d)
	await frames(12)


func leave() -> void:
	land.free()
	land = null
	v = null
	bm = null
	await process_frame
	await process_frame


func frames(n: int, wish := Vector3.ZERO) -> void:
	for i: int in n:
		await physics_frame
		t += 1
		v.call("wish", wish, false, false)
		v.call("step", v.feet, t)


func fwd() -> Vector3:
	var y: float = v.get("look_yaw")
	return Vector3(-sin(y), 0.0, -cos(y))


func f3(p: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]


## The cells the standing capsule (0.35 m round, 1.75 m tall) overlaps that hold a block.
func overlaps(b: RefCounted, f: Vector3) -> Array:
	var out := []
	for x: int in range(floori(f.x - 0.35), floori(f.x + 0.35) + 1):
		for z: int in range(floori(f.z - 0.35), floori(f.z + 0.35) + 1):
			for y: int in range(floori(f.y + 0.01), floori(f.y + 1.75) + 1):
				if int(b.call("code_at", Vector3i(x, y, z))) != 0:
					out.append(Vector3i(x, y, z))
	return out


func keeps_case(d: String) -> void:
	await visit(d)
	var start: Vector3 = v.feet
	v.call("put", Vector3(start.x - 40.0, 0.0, start.z + 3.0), 1.0)
	await frames(30)
	var was: Vector3 = v.feet
	var was_yaw: float = v.get("look_yaw")
	await leave()
	await visit(d)
	var gap: float = v.feet.distance_to(was)
	var turn := absf(rad_to_deg(angle_difference(float(v.get("look_yaw")), was_yaw)))
	say("keeps", gap <= 0.5 and turn <= 5.0, "road start %s; left at %s yaw %.1f deg; came back at %s (%.2f m), yaw off by %.1f deg" % [
		f3(start), f3(was), rad_to_deg(was_yaw), f3(v.feet), gap, turn])
	await leave()


func floor_case(d: String) -> void:
	await visit(d)
	var s: Vector3 = v.feet
	var c := Vector3i(floori(s.x) - 12, 0, floori(s.z))
	v.call("put", Vector3(c.x + 0.5, 0.0, c.z + 0.5), 0.5)
	await frames(2)
	var fy := floori(v.feet.y) + 3                           # the floor's cells; feet stand at fy + 1; the roof at fy + 4
	var b: RefCounted = bm.get("build")
	far = true
	b.call("begin_batch", "hand")
	for x: int in range(-2, 3):
		for z: int in range(-2, 3):
			b.call("place", Vector3i(c.x + x, fy, c.z + z), Blocks.code(Blocks.CUBE, 3))
			b.call("place", Vector3i(c.x + x, fy + 4, c.z + z), Blocks.code(Blocks.CUBE, 5))
	b.call("end_batch")
	# block_mesh.gd step_near (WP-08-04): the dirty sections round the floor's cell are built now, no others
	var mesh: RefCounted = b.get("mesh")
	var pend0 := int(mesh.call("pending"))
	var near := int(mesh.call("step_near", Vector3i(c.x, fy, c.z), 0)) if mesh.has_method("step_near") else -1
	var pend1 := int(mesh.call("pending"))
	b.call("flush")
	far = false
	var placed := int(b.get("blocks").get("total"))
	v.call("put", Vector3(c.x + 0.5, fy + 1.0, c.z + 0.5), 0.5, false)
	await frames(30)
	var first: Vector3 = v.feet
	await leave()
	await visit(d)
	var second: Vector3 = v.feet
	var on := absf(second.y - (fy + 1.0)) <= 0.1 and Vector2(second.x - first.x, second.z - first.z).length() <= 0.5
	say("floor", placed == 50 and absf(first.y - (fy + 1.0)) <= 0.1 and on and near >= 1 and pend1 == pend0 - near,
		"%d blocks; step_near built %d of %d pending sections; floor top y %d; first visit feet %s; second %s" % [
		placed, near, pend0, fy + 1, f3(first), f3(second)])
	await leave()


func lump_case(d: String) -> void:
	await visit(d)
	var s: Vector3 = v.feet
	var lo := Vector3i(floori(s.x) - 2, floori(s.y), floori(s.z) - 2)
	var b: RefCounted = bm.get("build")
	far = true
	b.call("begin_batch", "hand")
	for x: int in 4:
		for y: int in 4:
			for z: int in 4:
				b.call("place", lo + Vector3i(x, y, z), Blocks.code(Blocks.CUBE, 1))
	b.call("end_batch")
	far = false
	var placed := int(b.get("blocks").get("total"))
	var se: String = bm.call("save_now", "case")
	await leave()
	DirAccess.remove_absolute(d.path_join("place.json"))      # no place file: the road start, as a first visit
	await visit(d)
	var at: Vector3 = v.feet
	var over := overlaps(bm.get("build"), at)
	await frames(60, fwd() * WALK)
	var moved := Vector2(v.feet.x - at.x, v.feet.z - at.z).length()
	say("lump", placed == 64 and se == "" and over.is_empty() and moved > 1.0,
		"%d blocks at cells %s..%s (save '%s'); road start feet %s; arrived at %s, %d cells overlapped; 60 frames of W moved %.2f m" % [
		placed, str(lo), str(lo + Vector3i(3, 3, 3)), se, f3(s), f3(at), over.size(), moved])
	await leave()


func replay_case(d: String) -> void:
	var a := arrive_script()
	if a == null:
		say("replay", false, "no res://boot/arrive.gd")
		return
	DirAccess.make_dir_recursive_absolute(d)
	var f := FileAccess.open(d.path_join("place.json"), FileAccess.WRITE)
	f.store_string('{"schema":"tl.home-place/1","at":[-12000,150,3400],"yaw_cdeg":9000}\n')
	f.close()
	var place: GDScript = load("res://kernel/world/home/home_place.gd")
	var w1: Dictionary = walk0.duplicate(true)
	var r1: Variant = a.call("apply", w1, false, d)
	var untouched := JSON.stringify(w1) == JSON.stringify(walk0) and bool(place.call("is_enabled")) == false
	OS.set_environment("TL_EXE_START", "10,20,30,40")
	var w2: Dictionary = walk0.duplicate(true)
	var r2: Variant = a.call("apply", w2, true, d)
	OS.unset_environment("TL_EXE_START")
	var env_off: bool = bool(place.call("is_enabled")) == false
	var env := env_off and JSON.stringify(w2.player) == JSON.stringify([[0, [10.0, 0, 20.0]], [60, [10.0, 0, 20.0]], [61, [30.0, 0, 40.0]]])
	var w3: Dictionary = walk0.duplicate(true)
	var r3: Variant = a.call("apply", w3, true, d)
	var p3: Array = w3.get("player", [])
	var placed := bool(place.call("is_enabled")) == true and p3.size() == 3 and is_equal_approx(float(p3[0][1][0]), -120.0) and is_equal_approx(float(p3[0][1][2]), 34.0) \
		and is_equal_approx(float(p3[2][1][0]), -121.0) and is_equal_approx(float(p3[2][1][2]), 34.0)
	say("replay", untouched and env and placed, "not a person: %s ('%s'); TL_EXE_START: %s ('%s'); a person: %s ('%s')" % [
		"untouched" if untouched else "changed", r1, "the environment's start" if env else JSON.stringify(w2.player), r2,
		"the saved place, facing +90 deg" if placed else JSON.stringify(p3), r3])
