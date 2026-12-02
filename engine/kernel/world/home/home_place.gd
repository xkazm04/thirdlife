extends Node
## WP-08-04 (night of 2 Dec 2026): arrive where you left, on your feet. `<home>/place.json` (the folder the Home's build
## is saved in: user://home, or TL_HOME_BUILD_DIR; never in build.json, settings.json or a world file):
##   {"schema": "tl.home-place/1", "at": [x_cm, y_cm, z_cm], "yaw_cdeg": 0..35999}
## where the visitor's feet last stood on the ground, and where he faced (yaw 0 = -z, as visitor.gd `look_yaw`).
## Integers; unknown keys are errors. Not precious: a file that does not read is moved to `place.json.bad` once, and
## the walk's own start is used.
## Mounted by home/hook.gd `grow` after the day cycle; physics priority 150002 (after build mode, 150000, and the day
## cycle, 150001). Off unless `enabled` (boot/arrive.gd turns it on for a person's walk: the exe's World from the
## menu, no TL_EXE_START, no --record or --input; a case turns it on itself) and build mode has a folder. So a
## scripted, a recorded or a replayed walk, and a walk the kernel's own tools start, never read or write the place,
## and a record replays where it was made. Then:
##   arrive  once: what is under him is built first (`flush` up to FLUSH_MAX pending sections, else the sections round
##           his cell: block_mesh.gd `step_near`), then a free slot is found in the STORE, not the space: over the
##           columns his capsule overlaps, no block from his feet to TALL above, else he is raised onto the highest block
##           there and it is asked again. He is put there (visitor.gd `put`, his feet's height kept: the floor just
##           under them). The walk's start came from the file already (boot/arrive.gd), so the saved place only refines
##           the height and the yaw; with no file the road start is only lifted out of blocks. One `home_arrive` line.
##   keep    every frame while no game is on stage, he is on the ground and not flying: his feet and yaw (quitting in
##           flight returns you to where you took off)
##   write   whole (temporary file, read back, rename): when the Home goes, on the window's close request, and every
##           SAVE_EVERY frames after a move of more than MOVED_M.

const Blocks := preload("res://kernel/world/build/blocks.gd")
const SCHEMA := "tl.home-place/1"
const FILE := "place.json"
const KEYS := ["schema", "at", "yaw_cdeg"]
const SAVE_EVERY := 3600
const MOVED_M := 1.0
const FLUSH_MAX := 256                  # pending block sections built at once on arrival; more: only those round him
const HALF := 0.35                      # the standing capsule's radius (metres)
const TALL := 1.75                      # its height

static var enabled := false             # set by boot/arrive.gd `apply` (a person's walk) or a case: `enable(true)`
var land: Node3D = null                 # the landscape the Home hangs under
var visitor: Node3D = null              # set by a case; else the view's visitor
var stage_at: Callable                  # () -> int, set by a case; else the view's `stage` (-1: no game on stage)
var dir := ""
var arrived := false
var have := false                       # a place on the ground has been kept
var feet := Vector3.ZERO
var yaw := 0.0
var frames := 0
var last_arrive: Dictionary = {}        # the `home_arrive` line's figures, for a case
var _written := Vector3(INF, INF, INF)
var _view: Node = null
var _done := false


static func mount(parent: Node3D) -> Node:
	var n: Node = (load("res://kernel/world/home/home_place.gd") as GDScript).new()
	n.name = "HomePlace"
	n.set("land", parent)
	parent.add_child(n)
	parent.set_meta(&"tl_home_place", n)
	return n


static func enable(on: bool) -> void:
	enabled = on


static func is_enabled() -> bool:
	return enabled


func _ready() -> void:
	process_physics_priority = 150002          # after build mode (150000) and the day cycle (150001)
	_view = land.get_parent() if land != null else null
	tree_exiting.connect(_on_exit)


# ------------------------------------------------------------------ the file
## {"ok", "reason", "feet": Vector3 (metres), "yaw": radians} of `d`/place.json. No file: ok false, reason "". A file
## that does not read is moved to place.json.bad (an older one replaced) and its reason returned.
static func read(d: String) -> Dictionary:
	var path := d.path_join(FILE)
	if d.is_empty() or not FileAccess.file_exists(path):
		return {"ok": false, "reason": ""}
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var why := error_of(doc)
	if why != "":
		if FileAccess.file_exists(path + ".bad"):
			DirAccess.remove_absolute(path + ".bad")
		DirAccess.rename_absolute(path, path + ".bad")
		push_warning("[place] %s does not read (%s): moved to %s.bad; the walk's start is used" % [path, why, FILE])
		return {"ok": false, "reason": why}
	var at: Array = doc.at
	return {"ok": true, "reason": "", "feet": Vector3(float(at[0]), float(at[1]), float(at[2])) / 100.0,
		"yaw": deg_to_rad(float(doc.yaw_cdeg) / 100.0)}


static func error_of(doc: Variant) -> String:
	if not (doc is Dictionary):
		return "not a JSON object"
	for k: Variant in doc:
		if not KEYS.has(k):
			return "unknown key '%s'" % str(k)
	if str(doc.get("schema", "")) != SCHEMA:
		return "schema is not %s" % SCHEMA
	var at: Variant = doc.get("at")
	if not (at is Array) or (at as Array).size() != 3:
		return "at must be [x_cm, y_cm, z_cm]"
	for n: Variant in at:
		if not _int(n):
			return "at must hold whole numbers (centimetres)"
	var y: Variant = doc.get("yaw_cdeg")
	if not _int(y) or float(y) < 0.0 or float(y) > 35999.0:
		return "yaw_cdeg must be a whole number 0..35999"
	return ""


static func write(d: String, at: Vector3, yaw_rad: float) -> String:
	var c := at * 100.0
	var doc := {"schema": SCHEMA, "at": [roundi(c.x), roundi(c.y), roundi(c.z)],
		"yaw_cdeg": posmod(roundi(rad_to_deg(yaw_rad) * 100.0), 36000)}
	var text := JSON.stringify(doc, "", false) + "\n"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d) if d.begins_with("user://") else d)
	var path := d.path_join(FILE)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "cannot write %s (error %d)" % [tmp, FileAccess.get_open_error()]
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return "the temporary file %s did not read back whole" % tmp
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		DirAccess.remove_absolute(tmp)
		return "could not rename %s to %s (error %d)" % [tmp, path, err]
	return ""


static func _int(v: Variant) -> bool:
	return (v is float or v is int) and float(v) == floorf(float(v))


# ------------------------------------------------------------------ per frame
func _physics_process(_delta: float) -> void:
	frames += 1
	if not enabled:
		return
	var bm: Node = land.get_meta(&"tl_build_mode") if land != null and land.has_meta(&"tl_build_mode") else null
	if dir.is_empty() and bm != null and str(bm.get("dir")) != "":
		dir = str(bm.get("dir"))
	if dir.is_empty():
		return
	var v := _visitor()
	if v == null:
		return
	if not arrived:
		arrive(bm, v)
		return
	if _stage() >= 0 or v.get("flying") == true or str(v.get("mode")) != "ground":
		return
	feet = v.get("feet")
	yaw = float(v.get("look_yaw"))
	have = true
	if frames % SAVE_EVERY == 0 and feet.distance_to(_written) > MOVED_M:
		save("every")


## Puts him where the last visit ended (or lifts the road start out of blocks); see the header.
func arrive(bm: Node, v: Node3D) -> void:
	arrived = true
	var b: RefCounted = bm.get("build") if bm != null else null
	var r := read(dir)
	var from: Vector3 = v.get("feet")
	var saved := bool(r.ok)
	var at: Vector3 = r.feet if saved else from
	var yw: float = float(r.yaw) if saved else float(v.get("look_yaw"))
	var built := 0
	var lifted := 0.0
	if b != null:
		var cell := Vector3i(at.floor())
		if int(b.call("stats").pending) <= FLUSH_MAX:
			built = int(b.call("flush"))
		else:
			built = int((b.get("mesh") as RefCounted).call("step_near", cell, 1))
		var y := free_y(b, at)
		lifted = y - at.y
		at.y = y
	if saved or lifted > 0.0:
		v.call("put", at, yw, false)
		var w: Variant = _view.get("world") if _view != null else null
		if w is Node:
			(w as Node).set("player_pos", Vector3(at.x, 0.0, at.z))
	var f: Vector3 = v.get("feet")
	feet = f
	yaw = float(v.get("look_yaw"))
	have = true
	_written = f if saved else Vector3(INF, INF, INF)
	last_arrive = {"saved": saved, "from": from, "feet": f, "lifted": lifted, "built": built}
	print(JSON.stringify({"schema": "tl.view/1", "kind": "home_arrive", "dir": dir, "saved": saved,
		"reason": str(r.get("reason", "")), "from": _r3(from), "feet": _r3(f), "lifted_m": snappedf(lifted, 0.01),
		"sections_built": built}, "", false))


## The lowest feet height at or above `at.y` where the standing capsule at (at.x, at.z) overlaps no block of the store.
static func free_y(b: RefCounted, at: Vector3) -> float:
	var y := at.y
	for i: int in Blocks.LEVELS + 1:
		var top := Blocks.Y_MIN - 1
		for x: int in range(floori(at.x - HALF), floori(at.x + HALF) + 1):
			for z: int in range(floori(at.z - HALF), floori(at.z + HALF) + 1):
				for cy: int in range(maxi(floori(y + 0.01), Blocks.Y_MIN), mini(floori(y + TALL), Blocks.Y_MAX) + 1):
					if int(b.call("code_at", Vector3i(x, cy, z))) != 0:
						top = maxi(top, cy)
		if top < Blocks.Y_MIN or top >= Blocks.Y_MAX:
			if top >= Blocks.Y_MAX:
				y = Blocks.Y_MAX + 1.0
			break
		y = top + 1.0
	return y


## Writes the place now. "" or what went wrong.
func save(why: String) -> String:
	if dir.is_empty() or not have or not enabled:
		return ""
	var err := write(dir, feet, yaw)
	if err != "":
		push_error("[place] the visitor's place was not saved: " + err)
		return err
	_written = feet
	print(JSON.stringify({"schema": "tl.view/1", "kind": "home_place_save", "why": why, "feet": _r3(feet),
		"yaw_deg": snappedf(rad_to_deg(yaw), 0.01)}, "", false))
	return ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save("quit")


func _on_exit() -> void:
	if _done:
		return
	_done = true
	save("quit")


func _visitor() -> Node3D:
	if visitor != null:
		return visitor if is_instance_valid(visitor) else null
	var v: Variant = _view.get("visitor") if _view != null else null
	return v if is_instance_valid(v) and v is Node3D else null


func _stage() -> int:
	if stage_at.is_valid():
		return int(stage_at.call())
	var s: Variant = _view.get("stage") if _view != null else null
	return int(s) if s != null else -1


static func _r3(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
