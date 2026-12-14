extends RefCounted
## Toybox (14 Dec 2026): the small world the toybox cases share (selftest 790 on): a 60 m floor in a world space of its
## own (no landscape), the Home's build (home_build.gd), a real visitor steered as a person's keys steer it, build mode
## with its rules (rules_play.gd) and its toybox (toybox.gd), and the Home's voice (home/home_voice.gd). Frames, not
## wall clock. A case drives it with `frame(wish, e, jump)` (the visit's order: the wish before the visitor's step at
## 100000, build mode after at 150000).

const HomeBuild := preload("res://kernel/world/build/home_build.gd")
const BuildMode := preload("res://kernel/world/build/build_mode.gd")
const Space := preload("res://kernel/world/terrain/world_space.gd")
const Visitor := preload("res://kernel/world/visitor.gd")
const Tiers := preload("res://kernel/world/tiers.gd")
const HomeVoice := preload("res://kernel/world/home/home_voice.gd")

var tree: SceneTree
var land: Node3D
var sp: RefCounted
var b: RefCounted
var bm: Node
var v: Node3D
var p: RefCounted
var voice: Node
var sched: RefCounted
var e_now := [false]
var t := 0


func _init(tr: SceneTree) -> void:
	tree = tr


## The world, the visitor at `at` facing -z, build mode `building` or not; `dir` where the Home saves ("" none).
func make(root: Node, dir := "", at := Vector3(0, 0, 12), floor_m := 60.0) -> void:
	land = Node3D.new()
	land.name = "Land"
	root.add_child(land)
	sp = Space.new()
	sp.set("tag", "terrain")
	sp.call("add_box", Transform3D(Basis(), Vector3(0, -0.5, 0)), Vector3(floor_m, 1, floor_m))
	sp.call("finish")
	land.set_meta(&"tl_space", sp)
	b = HomeBuild.new(land, sp, {"seed": 11})
	voice = HomeVoice.mount(land)
	v = Visitor.new()
	land.add_child(v)
	v.setup(at, Vector3.FORWARD)
	v.steer_on()
	bm = BuildMode.new()
	bm.set("build", b)
	bm.set("feet_at", func() -> Vector3: return v.feet)
	bm.set("dir", dir)
	bm.set("land", land)
	root.add_child(bm)
	p = bm.get("play")
	p.set("visitor", v)
	p.set("use_at", func() -> bool: return e_now[0])
	sched = Tiers.new()
	p.set("sched", sched)
	voice.set("stage_at", func() -> int: return -1)
	voice.set("building_at", func() -> bool: return bool(bm.get("active")))


const MATS := {"stone": 1, "stone_dark": 2, "plank": 3, "wood": 4, "white": 9}


## The `place` ops of a box of cubes lo..hi (inclusive) in material `mat` (a key of MATS), y, z, x order.
static func fill(lo: Vector3i, hi: Vector3i, mat := "stone") -> Array:
	var out := []
	for y: int in range(lo.y, hi.y + 1):
		for z: int in range(lo.z, hi.z + 1):
			for x: int in range(lo.x, hi.x + 1):
				out.append({"op": "place", "at": [x, y, z], "shape": 1, "mat": int(MATS.get(mat, 1)), "rot": 0})
	return out


## `ops` with every list in it spread in place (a fill among single ops).
static func flat(ops: Array) -> Array:
	var out := []
	for o: Variant in ops:
		if o is Array:
			out.append_array(o)
		else:
			out.append(o)
	return out


## One frame of a person's keys.
func frame(wish := Vector3.ZERO, e := false, jump := false) -> void:
	await tree.physics_frame
	t += 1
	e_now[0] = e
	v.call("wish", wish, jump, false)
	v.call("step", v.feet, t)


func frames(n: int) -> void:
	for i: int in n:
		await frame()


func touch() -> RefCounted:
	return (bm.get("toybox") as RefCounted).get("touch")


## Everything freed now, in the order the course fixture uses (build mode's exit drops the Home's bodies first).
func free_all() -> void:
	if bm != null and is_instance_valid(bm):
		bm.free()
	if b != null:
		b.free_all()
	if land != null and is_instance_valid(land):
		land.free()
	if sp != null:
		sp.call("free_all")
	bm = null
	land = null
	v = null
	p = null
	b = null
	sp = null
	voice = null
	sched = null
