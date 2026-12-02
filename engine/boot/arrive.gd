extends RefCounted
## WP-08-04 (night of 2 Dec 2026): where a walk of the Home starts (boot.gd `_make_walk`). Static; no class_name.
##   TL_EXE_START=x,z,x2,z2   (D1 22 Nov, a test instrument) start at x,z facing x2,z2, as before: it always wins
##   a person's walk          the place the last visit ended (kernel/world/home/home_place.gd: `<home>/place.json`),
##                            when it reads and lies inside the valley's limit; the third point one metre ahead along
##                            its yaw, so the view faces him the same way. Else the walk's own start (the road).
## A recorded or replayed walk, and a scripted one, start where the walk file says, so a record replays the same; for
## those (and under TL_EXE_START) home_place.gd stays off: it neither moves him nor writes the place.

const Place := preload("res://kernel/world/home/home_place.gd")
const Valley := preload("res://kernel/world/home/valley.gd")


## The Home's folder: TL_HOME_BUILD_DIR when it is an absolute path, else user://home (as build_mode.gd opens it).
static func home_dir() -> String:
	var d := OS.get_environment("TL_HOME_BUILD_DIR")
	return d if d.is_absolute_path() else "user://home"


## Sets `walk["player"]` where this walk starts. Returns what decided it: "exe_start", "place" or "" (the walk's own).
static func apply(walk: Dictionary, person: bool, home: String) -> String:
	Place.enable(false)
	if OS.get_environment("TL_EXE_START").split_floats(",").size() == 4:     # D1 22 Nov, a test instrument: start at x,z facing x2,z2
		var at: PackedFloat64Array = OS.get_environment("TL_EXE_START").split_floats(",")
		walk["player"] = [[0, [at[0], 0, at[1]]], [60, [at[0], 0, at[1]]], [61, [at[2], 0, at[3]]]]
		return "exe_start"
	if not person:
		return ""
	Place.enable(true)                         # the place is kept and written from now on, and a road start is lifted out of blocks
	var r: Dictionary = Place.read(home)
	if not bool(r.ok):
		return ""
	var f: Vector3 = r.feet
	if absf(f.x) > Valley.LIMIT or absf(f.z) > Valley.LIMIT:
		return ""
	var y: float = r.yaw
	walk["player"] = [[0, [f.x, 0, f.z]], [60, [f.x, 0, f.z]], [61, [f.x - sin(y), 0, f.z - cos(y)]]]
	return "place"
