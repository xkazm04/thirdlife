extends RefCounted
## Toybox B4 "Knock it down, put it back" (14 Dec 2026, docs/plans/toybox-2026-12-14): a zone's blocks loosened by the
## rules' effect `loosen` (contracts/BUILD.md "Loose things") fall as bodies of the loose pool (loose.gd: one awake cap,
## the same knocks, kicks and water), and every one is back in its cell, the saved blocks as they were, when the pool
## puts things home (R, `reset`, a run's start, build mode, a new visit). The saved build never changes: the blocks layer's
## mask (blocks_layer.gd `set_mask`, key KEY + zone id) leaves the zone's cells out of the section meshes and the chunk
## bodies while it is loose, as a door's open does.
##   cells   the zone's block cells in y, z, x order, at most CELLS_MAX (a larger zone is refused, `refused` counts it)
##   body    a box of BOX_M (a hair under a cell, so a stack does not lock), the mass of its material by DENSITY, the
##           knock of its family (stone, wood, glass), drawn by a block of its own code meshed by block_mesh.gd once
##   push    each starts with a push out from the zone's middle, more the higher it stands (PUSH m/s at the top, a
##           BASE share of it at the bottom), tipping outward (SPIN), and a little sideways from its cell's hash (no
##           generator): the same zone falls the same way every time. Seen in the exe (14 Dec): at 1.6 m/s on the top only,
##           a 3 x 3 x 5 stone tower (2 t a block) leaned and stood; it now comes down
## Kernel code: no material, light or environment of its own (block_mesh.gd draws in the style's palette).

const Blocks := preload("res://kernel/world/build/blocks.gd")
const BlockMesh := preload("res://kernel/world/build/block_mesh.gd")
const KEY := 200000
const CELLS_MAX := 256
const BOX_M := 0.96
const PUSH := 3.2
const BASE := 0.2
const SIDE := 0.6
const SPIN := 0.9                        # rad/s of tip per m/s of push
const DENSITY := {"wood": 520.0, "stone": 2300.0, "glass": 2500.0}   # kg per cubic metre
const LAYER := 8

var _pool: WeakRef = null                # loose.gd, weakly (it holds this helper)
var pool: RefCounted:
	get:
		return _pool.get_ref() as RefCounted if _pool != null else null
var zones := {}                          # zone id -> {"lo", "hi", "keys": [rubble key, ...]}
var stats := {"loosened": 0, "bodies": 0, "back": 0, "refused": 0}
var _looks := {}                         # block code -> Node3D template (one block meshed at the origin)


func _init(p: RefCounted) -> void:
	_pool = weakref(p)


## Zone `zid` (`box` its cells) loosened: its blocks become bodies. Returns how many (0: already loose, empty, too big).
func loosen(zid: int, box: Array) -> int:
	if zones.has(zid) or box.is_empty():
		return 0
	var build: RefCounted = pool.get("host").get("build") if pool.get("host") != null else null
	var store: RefCounted = build.get("blocks") if build != null else null
	var ws: Object = pool.call("space")
	if store == null or ws == null:
		return 0
	var lo := Vector3i(int(box[0][0]), int(box[0][1]), int(box[0][2]))
	var hi := Vector3i(int(box[1][0]), int(box[1][1]), int(box[1][2]))
	var cells := []
	for y: int in range(lo.y, hi.y + 1):
		for z: int in range(lo.z, hi.z + 1):
			for x: int in range(lo.x, hi.x + 1):
				var code: int = store.call("get_code", Vector3i(x, y, z))
				if code != 0:
					cells.append([Vector3i(x, y, z), code])
	if cells.is_empty():
		return 0
	if cells.size() > CELLS_MAX:
		stats.refused += 1
		return 0
	(build.call("layer", "blocks") as RefCounted).call("set_mask", KEY + zid, lo, hi, true)
	var mid := Vector3((lo.x + hi.x + 1) * 0.5, float(lo.y), (lo.z + hi.z + 1) * 0.5)
	var keys := []
	var rubble: Dictionary = pool.get("rubble")
	for cc: Array in cells:
		var c: Vector3i = cc[0]
		var key := "r%d:%d,%d,%d" % [zid, c.x, c.y, c.z]
		var t := _make(c, int(cc[1]), ws, mid, lo, hi, zid)
		t["zid"] = zid
		rubble[key] = t
		keys.append(key)
	zones[zid] = {"lo": lo, "hi": hi, "keys": keys}
	stats.loosened += 1
	stats.bodies += keys.size()
	pool.call("_activate", true)
	return keys.size()


## The zones whose box meets `box` ([] every one) back: their bodies gone, their blocks drawn and solid again.
func back(box: Array = []) -> int:
	var n := 0
	var ids: Array = zones.keys()
	ids.sort()
	for zid: int in ids:
		var z: Dictionary = zones[zid]
		if not box.is_empty() and not _meets(z.lo, z.hi, box):
			continue
		var rubble: Dictionary = pool.get("rubble")
		for key: String in z.keys:
			if rubble.has(key):
				pool.call("_free", rubble[key])
				rubble.erase(key)
		var build: RefCounted = pool.get("host").get("build") if pool.get("host") != null else null
		if build != null:
			(build.call("layer", "blocks") as RefCounted).call("set_mask", KEY + zid, z.lo, z.hi, false)
		zones.erase(zid)
		stats.back += 1
		n += 1
	return n


static func _meets(lo: Vector3i, hi: Vector3i, box: Array) -> bool:
	return lo.x <= int(box[1][0]) and hi.x >= int(box[0][0]) and lo.y <= int(box[1][1]) and hi.y >= int(box[0][1]) \
		and lo.z <= int(box[1][2]) and hi.z >= int(box[0][2])


func is_loose(zid: int) -> bool:
	return zones.has(zid)


func free_all() -> void:
	back([])
	for code: int in _looks:
		(_looks[code] as Node).free()
	_looks.clear()


# ------------------------------------------------------------------ parts
func _make(c: Vector3i, code: int, ws: Object, mid: Vector3, lo: Vector3i, hi: Vector3i, zid: int) -> Dictionary:
	var fam := family_of(code)
	var mass := float(DENSITY[fam]) * BOX_M * BOX_M * BOX_M
	var k := {"kick": 0.35, "lift": 0.0, "knock": "hit_%s" % fam, "bounce": 0.05, "friction": 0.8}
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * BOX_M
	var home := Transform3D(Basis.IDENTITY, Vector3(c) + Vector3.ONE * 0.5)
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_set_space(body, ws.get("space"))
	PhysicsServer3D.body_add_shape(body, shape.get_rid(), Transform3D.IDENTITY)
	PhysicsServer3D.body_set_collision_layer(body, LAYER)
	PhysicsServer3D.body_set_collision_mask(body, 1 | LAYER)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_MASS, mass)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_BOUNCE, float(k.bounce))
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_FRICTION, float(k.friction))
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, 0.1)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, 0.5)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, home)
	var n := Node3D.new()
	n.name = "rubble_%d_%d_%d" % [c.x, c.y, c.z]
	var look := _look(code)
	if look != null:
		var l := look.duplicate() as Node3D
		l.position = -Vector3.ONE * 0.5
		n.add_child(l)
	(pool.call("holder_node") as Node3D).add_child(n)
	n.transform = home
	var v := push(c, mid, lo, hi, zid)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3(v.z, 0.0, -v.x) * SPIN)
	var st: Dictionary = pool.get("stats")
	st.made = int(st.made) + 1
	return {"kind": "block", "k": k, "rec": {}, "body": body, "node": n, "shape": shape, "local": Transform3D.IDENTITY,
		"home": home, "radius": 0.5, "mass": mass, "still": 0, "kicked": -100, "knocked": -100, "v": v, "held": false,
		"half_h": 0.5, "volume": BOX_M * BOX_M * BOX_M, "wet": 0.0}


## The start velocity of cell `c` of zone `zid`: out from the zone's middle, more the higher it stands, a little sideways
## by the cell's hash.
static func push(c: Vector3i, mid: Vector3, lo: Vector3i, hi: Vector3i, zid: int) -> Vector3:
	var rel := Vector2(c.x + 0.5 - mid.x, c.z + 0.5 - mid.z)
	var hsh := hash([zid, c.x, c.y, c.z])
	var a := float(hsh & 1023) / 1023.0 * TAU
	var j := Vector2(cos(a), sin(a))
	var dir := (rel.normalized() if rel.length() > 0.1 else j)
	var up := float(c.y - lo.y + 1) / float(hi.y - lo.y + 1)
	var s := PUSH * (BASE + (1.0 - BASE) * up)
	var side := j * SIDE * float((hsh >> 10) & 255) / 255.0
	return Vector3(dir.x * s + side.x, 0.0, dir.y * s + side.y)


## A block's knock family: stone, wood or glass (touch_answer.gd `family_of_mat`).
static func family_of(code: int) -> String:
	match Blocks.mat_key(Blocks.mat_of(code)):
		"plank", "wood_dark":
			return "wood"
		"glass":
			return "glass"
	return "stone"


## One block of `code` meshed alone at the origin (cells 0..1), made once per code.
func _look(code: int) -> Node3D:
	if _looks.has(code):
		return _looks[code]
	var scratch: RefCounted = Blocks.new(16)
	if not scratch.call("put", Vector3i.ZERO, code):
		return null
	var holder := Node3D.new()
	var m: RefCounted = BlockMesh.new(scratch, holder, null)
	m.call("rebuild", Vector2i.ZERO)
	_looks[code] = holder
	return holder
