extends SceneTree
## Toybox (14 Dec 2026): writes a fixture Home holding one of every new toy, for trying them in the exe (a window) and
## for the captures in docs/plans/toybox-2026-12-14/media:
##   <godot> --headless --path engine --script res://kernel/world/build/toybox_course.gd -- --out=<abs dir>
## then  TL_HOME_BUILD_DIR=<abs dir> TL_EXE_START=<printed> <godot> --path engine res://boot/boot.tscn
## In the landscape of boot/village.json, on a clear patch east of (700, -60) (as play_fixture.gd finds one), a stone
## slab and, walking -z from the start:
##   a ball, a cone and a crate (loose things) and a sign (pick it up with E); a goal frame whose zone counts a ball
##   rolled in ("Goal!", every thing back); a stone tower 3 x 3 x 5 whose zone knocks it down when a toy enters
##   ("Strike!", R puts it back), a second ball in line with it 8 m short; a lift (step on: 6 m up to a ledge); a drawbridge (E at the lever: it turns down);
##   a short run (Start, a wall to hop, Checkpoint, Finish) that residents come and try.
## Prints `FIXTURE ok dir=... start=x,z,x2,z2 site=...`.

const Landscape := preload("res://kernel/world/landscape.gd")
const HomeBuild := preload("res://kernel/world/build/home_build.gd")
const Valley := preload("res://kernel/world/home/valley.gd")
const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")
const WALK_AT := Vector2i(700, -60)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out == "" or not out.is_absolute_path():
		print("FIXTURE fail: give -- --out=<abs dir>")
		quit(2)
		return
	var walk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://boot/village.json"))
	var cfg: Dictionary = walk.landscape.duplicate(true)
	cfg.road = walk.road
	cfg.footprints = []
	var xf := []
	var radii := []
	var own := []
	for p: Dictionary in walk.plots:
		xf.append(Transform3D(Basis.IDENTITY, Vector3(p.origin[0], p.origin[1], p.origin[2])))
		radii.append(p.radius)
		own.append(false)
		cfg.footprints.append(Vector2(p.footprint.size_m[0], p.footprint.size_m[1]))
	var node := Node3D.new()
	root.add_child(node)
	TLStyle.set_headless(false)
	Landscape.build(node, xf, radii, own, cfg)
	Landscape.arrive(node)
	var home: RefCounted = node.get_meta(&"tl_home")
	var valley: RefCounted = Valley.new(int(cfg.seed), node.get_meta(&"tl_terrain"))
	for k in 30:
		var sx := WALK_AT.x + 10 * k
		var sz := WALK_AT.y
		var b: RefCounted = HomeBuild.attach(node, walk, valley, {})
		var hi := -INF
		var lo := INF
		for z in range(sz - 26, sz + 16):
			for x in range(sx - 12, sx + 13):
				home.call("ensure", Vector2(x, z))
				var g: float = home.call("ground_y", x + 0.5, z + 0.5)
				hi = maxf(hi, g)
				lo = minf(lo, g)
		if hi - lo > 2.5:
			b.free_all()
			continue
		var o := Vector3i(sx, int(floorf(hi)), sz)
		var r: Dictionary = b.apply(Fixture.flat(ops(o)))
		if bool(r.ok):
			DirAccess.make_dir_recursive_absolute(out)
			var se: String = b.save(out)
			print("FIXTURE %s dir=%s start=%.1f,%.1f,%.1f,%.1f site=%d,%d,%d tries=%d %s" % ["ok" if se == "" else "fail", out,
				sx + 0.5, sz + 11.5, sx + 0.5, sz - 20.0, o.x, o.y, o.z, k + 1, se])
			b.free_all()
			quit(0 if se == "" else 1)
			return
		print("FIXTURE try %d at %d,%d refused: %s" % [k + 1, sx, sz, str(r.get("reason", r.get("refused", "")))])
		b.free_all()
	print("FIXTURE fail: no clear patch")
	quit(1)


static func box(lo: Vector3i, hi: Vector3i) -> Array:
	return [[lo.x, lo.y, lo.z], [hi.x, hi.y, hi.z]]


static func fill(lo: Vector3i, hi: Vector3i, mat: String) -> Array:
	return Fixture.fill(lo, hi, mat)


static func put(at: Vector3i, part: String, params := {}) -> Dictionary:
	var d := {"op": "put", "at": [at.x, at.y, at.z], "part": part, "rot": 0, "seed": 1}
	if not params.is_empty():
		d["params"] = params
	return d


## Every op of the course with its slab's top cells at o.y (feet stand at o.y + 1).
static func ops(o: Vector3i) -> Array:
	var F := o.y + 1
	var at := func(x: int, y: int, z: int) -> Vector3i: return Vector3i(o.x + x, y, o.z + z)
	var z_ := func(n: int, lo: Vector3i, hi: Vector3i, look: String, name: String) -> Dictionary:
		return {"op": "zone", "id": n, "box": box(lo, hi), "look": look, "name": name}
	var out := [fill(at.call(-11, o.y - 2, -25), at.call(11, o.y, 14), "stone")]
	# loose things and a piece to carry
	out.append_array([put(at.call(0, F, 8), "ball", {"radius": 0.3}), put(at.call(3, F, 8), "cone"), put(at.call(-3, F, 8), "crate"),
		put(at.call(-5, F, 11), "sign"), put(at.call(7, F, 8), "ball", {"radius": 0.3})])
	# the goal frame
	out.append_array([fill(at.call(-3, F, 0), at.call(-3, F + 2, 1), "plank"), fill(at.call(3, F, 0), at.call(3, F + 2, 1), "plank"),
		fill(at.call(-3, F + 3, 0), at.call(3, F + 3, 1), "plank"),
		z_.call(1, at.call(-2, F, 0), at.call(2, F + 2, 1), "none", "Goal"),
		{"op": "rule", "id": 1, "when": {"on": "enter", "zone": 1, "by": "toy", "kind": "ball"},
			"do": [{"do": "add", "counter": "goals", "by": 1}, {"do": "say", "text": "Goal!", "frames": 120}, {"do": "reset"}]}])
	# the skittles tower
	out.append_array([fill(at.call(6, F, -2), at.call(8, F + 4, 0), "stone"),
		z_.call(2, at.call(5, F, -3), at.call(9, F + 4, 1), "none", "Skittles"),
		{"op": "rule", "id": 2, "when": {"on": "enter", "zone": 2, "by": "toy"},
			"do": [{"do": "loosen", "zone": 2}, {"do": "say", "text": "Strike! (R puts it back)", "frames": 180}]}])
	# the lift: the slab's top cells under it rise 6 m to a ledge
	out.append_array([fill(at.call(-9, F + 5, -13), at.call(-6, F + 5, -10), "plank"),
		z_.call(3, at.call(-9, o.y, -9), at.call(-7, o.y, -7), "none", "Lift"),
		z_.call(4, at.call(-9, F, -9), at.call(-7, F + 1, -7), "pad", "Lift call"),
		{"op": "rule", "id": 3, "when": {"on": "enter", "zone": 4}, "do": [{"do": "move", "zone": 3, "by": [0, 6, 0], "frames": 90}]}])
	# the drawbridge and its lever
	out.append_array([fill(at.call(4, F, -10), at.call(8, F + 3, -10), "wood"),
		z_.call(5, at.call(4, F, -10), at.call(8, F + 3, -10), "none", "Bridge"),
		z_.call(6, at.call(2, F, -8), at.call(3, F + 1, -7), "pad", "Lever"),
		{"op": "rule", "id": 4, "when": {"on": "use", "zone": 6},
			"do": [{"do": "turn", "zone": 5, "hinge": [o.x + 4, F, o.z - 10], "axis": "x", "deg": -90, "frames": 60}]}])
	# a short run the residents try
	out.append_array([fill(at.call(-3, F, -20), at.call(3, F, -20), "plank"),
		z_.call(7, at.call(-1, F, -17), at.call(1, F + 1, -16), "pad", "Start"),
		z_.call(8, at.call(-2, F, -22), at.call(2, F + 1, -21), "pad", "Checkpoint"),
		z_.call(9, at.call(-1, F, -25), at.call(1, F + 1, -24), "flag", "Finish"),
		{"op": "rule", "id": 5, "when": {"on": "enter", "zone": 7}, "do": [{"do": "start", "run": "Short run"}]},
		{"op": "rule", "id": 6, "when": {"on": "enter", "zone": 8}, "if": [{"running": true}], "do": [{"do": "checkpoint", "zone": 8}]},
		{"op": "rule", "id": 7, "when": {"on": "enter", "zone": 9}, "if": [{"running": true}], "do": [{"do": "finish"}]}])
	return out
