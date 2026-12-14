extends RefCounted
## Toybox A1 + B1 (14 Dec 2026, "Toys that roll" fused with "Loose things"; docs/plans/toybox-2026-12-14): the Home's
## one pool of loose bodies. Every piece of a loose kind (loose_kinds.gd: ball, cone, crate) is, during a visit, a rigid
## body of the visitor's space (PhysicsServer3D, Jolt; layer LAYER, mask 1 | LAYER: it meets the ground, the blocks, the
## pieces and the other loose things, never the walker, the cursor or the camera) drawn by one node of its part's own
## meshes. The saved Home never changes: the piece stays where it was put, and the body starts there.
##   kicks     the walker's capsule meeting a thing while he moves toward it sets its speed: his horizontal speed times
##             the kind's `kick`, a little up by its `lift` (a ball leaves the boot, a crate is shoved)
##   home      a thing goes back to its saved pose (asleep) when the pool is made (a visit), when build mode comes on or
##             goes off, on R (the visit's action `reset`), by the rules (`reset`, a run's start), or when it falls
##             FALL_M below or wanders FAR_M from home
##   awake     at most AWAKE_MAX awake: past it the longest-still are put to sleep first
##   knocks    a hard change of a thing's velocity sounds its kind's knock through the Home's voice
##   water     (B5, loose_water.gd) a thing in water floats part under by its weight, is slowed, and drifts with the
##             river; going in fast it splashes
##   rules     `cells()` gives the rules (rules_run.gd `step`) each thing's cell: a `by: toy` trigger reads them
##   rubble    (B4, rubble.gd) a zone's blocks loosened by the effect `loosen` are bodies of this pool too (`rubble`,
##             keyed "r<zone>:x,y,z"): the same cap, knocks, kicks and water; putting things home puts them back in their
##             cells (the saved blocks drawn and solid again)
## Without the pool the pieces layer draws and collides a loose piece as a static piece (`loose_skip` unset).
## Kernel code: the meshes are the kit's; no material, no light, no environment of its own. Never a pack's space.

const Kinds := preload("res://kernel/world/build/loose/loose_kinds.gd")
const HomeVoice := preload("res://kernel/world/home/home_voice.gd")
const Water := preload("res://kernel/world/build/loose/loose_water.gd")
const Rubble := preload("res://kernel/world/build/loose/rubble.gd")
const LAYER := 8
const AWAKE_MAX := 64
const STILL_MPS := 0.05                  # slower than this a thing counts as still
const FALL_M := 40.0
const FAR_M := 300.0
const KICK_GAP := 8                      # frames between two kicks of one thing
const KNOCK_DV := 1.6                    # m/s of velocity change in one frame that sounds a knock
const KNOCK_GAP := 6
const SYNC_EVERY := 30                   # frames between full looks at the pieces layer
const DRY_FRAMES := 120                  # B5: frames out of water before a thing that floated may sleep again
const WALKER_R := 0.35                   # walker_space.gd RADIUS, HEIGHT
const WALKER_H := 1.8

var host: Node = null                    # build_mode.gd
var on := true
var things := {}                         # anchor Vector3i -> thing (see `_make`)
var rubble := {}                         # B4: "r<zone>:x,y,z" -> thing (rubble.gd `_make`)
var rub: RefCounted = null               # rubble.gd
var holder: Node3D = null                # "HomeLoose": the things' nodes
var reset_at: Callable                   # () -> bool, a case's R; else the visit's TLInput action `reset`
var feet_at: Callable                    # () -> Vector3, a case's walker; else build mode's `feet_at`, else the visitor
var stats := {"made": 0, "freed": 0, "kicks": 0, "resets": 0, "homes": 0, "slept": 0, "knocks": 0, "awake_max": 0, "splashes": 0}
var awake := 0
var _ws: Object = null
var _dirty := true
var _building := false
var _feet_was := Vector3.INF
var _frame := 0
var _activated := false
var _water: RefCounted = null            # loose_water.gd, made with the first thing


func _init(h: Node) -> void:
	host = h
	rub = Rubble.new(self)


## Something was edited (edit_log.gd's watch through toybox.gd): look at the pieces again this frame.
func mark() -> void:
	_dirty = true


func tick(frame: int) -> void:
	_frame = frame
	if not on or host == null:
		return
	if _dirty or frame % SYNC_EVERY == 0:
		sync()
	if things.is_empty() and rubble.is_empty():
		return
	var building := bool(host.get("active"))
	if building != _building:
		_building = building
		reset_all()
	var stage := int(host.call("_stage")) if host.has_method("_stage") else -1
	if not building and stage < 0 and _reset_pressed():
		reset_all()
	var feet: Variant = _feet()
	var vel := Vector3.ZERO
	if feet is Vector3:
		if _feet_was != Vector3.INF and (feet as Vector3).distance_to(_feet_was) < 3.0:
			vel = ((feet as Vector3) - _feet_was) * 60.0
		_feet_was = feet
	var keys: Array = things.keys()
	keys.sort()
	var all := []
	for a: Vector3i in keys:
		all.append(things[a])
	var rkeys: Array = rubble.keys()
	rkeys.sort()
	for k: String in rkeys:
		all.append(rubble[k])
	var awake_list := []
	for i: int in all.size():
		var t: Dictionary = all[i]
		var xf: Transform3D = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var v: Vector3 = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
		var c: Vector3 = xf * (t.local as Transform3D).origin
		(t.node as Node3D).transform = xf
		if bool(t.held):
			continue
		if not building and stage < 0 and feet is Vector3:
			_kick(t, c, feet as Vector3, vel)
		if c.y < (t.home as Transform3D).origin.y - FALL_M or Vector2(c.x - t.home.origin.x, c.z - t.home.origin.z).length() > FAR_M:
			_home(t)
			stats.homes += 1
			continue
		var asleep: bool = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING)
		if _water != null and (not asleep or float(t.wet) > 0.0):
			var w: Dictionary = _water.call("force", c, float(t.half_h), float(t.mass), float(t.volume), v, float(t.wet))
			if float(w.share) > 0.0:
				PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING, false)
				PhysicsServer3D.body_apply_central_force(t.body, w.force)
				if bool(w.splash):
					stats.splashes += 1
					_cue("hit_water", c, clampf(-16.0 + 3.0 * absf(v.y), -16.0, -2.0))
			t.wet = float(w.share)
			_afloat(t, float(w.share) > 0.0)
		var dv := (v - (t.v as Vector3)).length()
		if dv > KNOCK_DV and frame - int(t.knocked) >= KNOCK_GAP and (t.v as Vector3).length() > 0.8:
			t.knocked = frame
			stats.knocks += 1
			_cue(str(t.k.knock), c, clampf(-20.0 + 5.0 * dv, -20.0, -3.0))
		t.v = v
		t.still = int(t.still) + 1 if v.length() < STILL_MPS else 0
		if not bool(PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING)):
			awake_list.append([int(t.still), i])
	awake = awake_list.size()
	if awake > AWAKE_MAX:
		awake_list.sort_custom(func(x: Array, y: Array) -> bool:
			return int(x[0]) > int(y[0]) if int(x[0]) != int(y[0]) else int(x[1]) < int(y[1]))
		for i: int in awake - AWAKE_MAX:
			var t: Dictionary = all[int(awake_list[i][1])]
			PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
			PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
			PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING, true)
			stats.slept += 1
		awake = AWAKE_MAX
	stats.awake_max = maxi(int(stats.awake_max), awake)


## The pool made to match the pieces layer: a body for every loose piece, none for a piece that is gone or changed.
func sync() -> void:
	_dirty = false
	var b: RefCounted = host.get("build")
	var pl: RefCounted = b.call("layer", "pieces") if b != null else null
	if pl == null:
		return
	if _ws == null:
		_ws = (pl.get("ctx") as Dictionary).get("space")
		if _ws == null:
			return
	if pl.get("loose_skip") == null or (pl.get("loose_skip") as Dictionary).is_empty():
		pl.set("loose_skip", Kinds.KINDS)
		for a: Vector3i in pl.get("pieces"):
			if Kinds.is_loose(str(pl.get("pieces")[a].part)):
				(pl.get("dirty") as Dictionary)[pl.call("section_of", a)] = true
	var want := {}
	for a: Vector3i in pl.get("pieces"):
		var r: Dictionary = pl.get("pieces")[a]
		if Kinds.is_loose(str(r.part)):
			want[a] = r
	for a: Vector3i in things.keys():
		if not want.has(a) or not is_same(want[a], things[a].rec):
			_free(things[a])
			things.erase(a)
	var keys: Array = want.keys()
	keys.sort()
	for a: Vector3i in keys:
		if not things.has(a):
			things[a] = _make(want[a])
	_activate(not things.is_empty() or not rubble.is_empty())


## Every thing back home, asleep; every loosened zone back in its cells.
func reset_all() -> void:
	for a: Vector3i in things:
		_home(things[a])
	rub.call("back", [])
	_activate(not things.is_empty())
	stats.resets += 1


## The things whose centre is in `box` ([[x0, y0, z0], [x1, y1, z1]], inclusive cells) back home; every thing when `box`
## is empty. Returns how many went.
func reset_in(box: Array) -> int:
	if box.is_empty():
		reset_all()
		return things.size()
	var n := 0
	var keys: Array = things.keys()
	keys.sort()
	for a: Vector3i in keys:
		var c := cell_of(things[a])
		if c.x >= int(box[0][0]) and c.x <= int(box[1][0]) and c.y >= int(box[0][1]) and c.y <= int(box[1][1]) \
				and c.z >= int(box[0][2]) and c.z <= int(box[1][2]):
			_home(things[a])
			n += 1
	n += int(rub.call("back", box))
	stats.resets += 1
	return n


## B4: zone `zid`'s blocks (`box` its cells) loosened into the pool (rubble.gd). Returns how many bodies.
func loosen(zid: int, box: Array) -> int:
	return int(rub.call("loosen", zid, box)) if on else 0


## The visitor's space (world_space.gd), or null before the pieces layer has one.
func space() -> Object:
	if _ws == null:
		var b: RefCounted = host.get("build") if host != null else null
		var pl: RefCounted = b.call("layer", "pieces") if b != null else null
		var ctx: Variant = pl.get("ctx") if pl != null else null
		_ws = (ctx as Dictionary).get("space") if ctx is Dictionary else null
	return _ws


## The node the things are drawn under ("HomeLoose" under the Home's land), made on first use.
func holder_node() -> Node3D:
	if holder == null:
		holder = Node3D.new()
		holder.name = "HomeLoose"
		var land: Node = host.get("land")
		(land if land != null else host).add_child(holder)
	return holder


## [[key "x,y,z" of the anchor, kind, the cell its centre is in], ...] in anchor order: what the rules see.
func cells() -> Array:
	var out := []
	var keys: Array = things.keys()
	keys.sort()
	for a: Vector3i in keys:
		out.append(["%d,%d,%d" % [a.x, a.y, a.z], str(things[a].kind), cell_of(things[a])])
	return out


func cell_of(t: Dictionary) -> Vector3i:
	var xf: Transform3D = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
	return Vector3i((xf * (t.local as Transform3D).origin).floor())


## The thing anchored at `a` (its dictionary: kind, body, node, home, local, radius, mass, held), or {}.
func at(a: Vector3i) -> Dictionary:
	return things.get(a, {})


## The centre of the thing anchored at `a` now (world metres).
func centre_of(a: Vector3i) -> Vector3:
	var t: Dictionary = things[a]
	var xf: Transform3D = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
	return xf * (t.local as Transform3D).origin


## A9 (carry.gd): the thing at `a` held in the walker's arms (`on`: a kinematic body that meets nothing, moved by
## `place`) or let go with velocity `vel` (a body again, awake).
func hold(a: Vector3i, on_: bool, vel := Vector3.ZERO) -> void:
	var t: Dictionary = things.get(a, {})
	if t.is_empty():
		return
	t.held = on_
	if on_:
		PhysicsServer3D.body_set_mode(t.body, PhysicsServer3D.BODY_MODE_KINEMATIC)
		PhysicsServer3D.body_set_collision_layer(t.body, 0)
		PhysicsServer3D.body_set_collision_mask(t.body, 0)
		return
	_body_back(t)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING, false)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, vel)
	t.v = vel


func is_held(a: Vector3i) -> bool:
	return bool(things.get(a, {}).get("held", false))


## Moves the (held) thing at `a` to `xf` now.
func place(a: Vector3i, xf: Transform3D) -> void:
	var t: Dictionary = things.get(a, {})
	if not t.is_empty():
		PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
		(t.node as Node3D).transform = xf


## The thing at `a` back home (let go first when held).
func home_one(a: Vector3i) -> void:
	if things.has(a):
		_home(things[a])


func free_all() -> void:
	for a: Vector3i in things:
		_free(things[a])
	things.clear()
	rub.call("free_all")
	_activate(false)
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
	holder = null


# ------------------------------------------------------------------ parts
func _make(r: Dictionary) -> Dictionary:
	var kind := str(r.part)
	var k: Dictionary = Kinds.KINDS[kind]
	var pr: Dictionary = r.proto
	var box: AABB = pr.aabb
	var shape: Shape3D
	var local := Transform3D(Basis(), box.get_center())
	var radius := maxf(box.size.x, box.size.z) * 0.5
	var volume := box.size.x * box.size.y * box.size.z * (0.45 if str(k.shape) == "hull" else 1.0)
	match str(k.shape):
		"sphere":
			var s := SphereShape3D.new()
			s.radius = maxf(0.02, box.size.x * 0.5)
			shape = s
			volume = 4.0 / 3.0 * PI * pow(s.radius, 3.0)
		"box":
			var bx := BoxShape3D.new()
			bx.size = box.size.max(Vector3(0.05, 0.05, 0.05))
			shape = bx
		_:
			var pts := PackedVector3Array()
			for m: Array in pr.meshes:
				for p: Vector3 in (m[0] as Mesh).get_faces():
					pts.append((m[1] as Transform3D) * p)
			var hull := ConvexPolygonShape3D.new()
			hull.points = pts
			shape = hull
			local = Transform3D.IDENTITY
	var mass := Kinds.mass_of(kind, box)
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_set_space(body, _ws.get("space"))
	PhysicsServer3D.body_add_shape(body, shape.get_rid(), local)
	PhysicsServer3D.body_set_collision_layer(body, LAYER)
	PhysicsServer3D.body_set_collision_mask(body, 1 | LAYER)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_MASS, mass)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_BOUNCE, float(k.bounce))
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_FRICTION, float(k.friction))
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, float(k.lin_damp))
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, float(k.ang_damp))
	if _water == null:
		_water = Water.new(host.get("build"))
	holder_node()
	var n := Node3D.new()
	n.name = "%s_%d_%d_%d" % [kind, (r.at as Vector3i).x, (r.at as Vector3i).y, (r.at as Vector3i).z]
	for m: Array in pr.meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.transform = m[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(m[2]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	holder.add_child(n)
	stats.made += 1
	var t := {"kind": kind, "k": k, "rec": r, "body": body, "node": n, "shape": shape, "local": local, "home": r.xf, "radius": radius,
		"mass": mass, "still": 0, "kicked": -KICK_GAP, "knocked": -KNOCK_GAP, "v": Vector3.ZERO, "held": false,
		"half_h": box.size.y * 0.5, "volume": volume, "wet": 0.0}
	_home(t)
	return t


func _home(t: Dictionary) -> void:
	if bool(t.held):
		_body_back(t)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM, t.home)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
	if bool(t.get("afloat", false)):
		t.afloat = false
		PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_CAN_SLEEP, true)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING, true)
	t.v = Vector3.ZERO
	t.still = 0
	t.wet = 0.0
	var n: Node3D = t.node
	if is_instance_valid(n):
		n.transform = t.home
		if n.is_inside_tree():
			n.reset_physics_interpolation()


## B5: a thing in water may not sleep (it would hang where a bob left it, out of the water's reach) until it has been dry
## DRY_FRAMES frames.
func _afloat(t: Dictionary, wet: bool) -> void:
	if wet:
		t.dry = 0
		if not bool(t.get("afloat", false)):
			t.afloat = true
			PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_CAN_SLEEP, false)
	elif bool(t.get("afloat", false)):
		t.dry = int(t.get("dry", 0)) + 1
		if int(t.dry) > DRY_FRAMES:
			t.afloat = false
			PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_CAN_SLEEP, true)


func _body_back(t: Dictionary) -> void:
	t.held = false
	PhysicsServer3D.body_set_mode(t.body, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_set_collision_layer(t.body, LAYER)
	PhysicsServer3D.body_set_collision_mask(t.body, 1 | LAYER)


## The walker at `feet` moving at `vel` meets thing `t` (centre `c`): its speed set along where he pushes it.
func _kick(t: Dictionary, c: Vector3, feet: Vector3, vel: Vector3) -> void:
	var r: float = t.radius
	var d := Vector2(c.x - feet.x, c.z - feet.z)
	if d.length() > WALKER_R + r or c.y < feet.y - r or c.y > feet.y + WALKER_H + r:
		return
	var vh := Vector2(vel.x, vel.z)
	var dir := d.normalized() if d.length() > 0.01 else vh.normalized()
	if vh.length() < 0.3 or vh.dot(dir) < 0.3 or _frame - int(t.kicked) < KICK_GAP:
		return
	t.kicked = _frame
	stats.kicks += 1
	var k: Dictionary = t.k
	var along := (dir + vh.normalized()).normalized()
	var s := vh.length() * float(k.kick)
	var v := Vector3(along.x * s, vh.length() * float(k.lift), along.y * s)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING, false)
	PhysicsServer3D.body_set_state(t.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v)
	_cue(str(k.knock), c, -8.0)


func _free(t: Dictionary) -> void:
	PhysicsServer3D.free_rid(t.body)
	if is_instance_valid(t.node):
		(t.node as Node).queue_free()
	stats.freed += 1


## The visitor's space steps only while it holds a loose thing (world_space.gd `finish` leaves it idle: statics only).
func _activate(want: bool) -> void:
	if _ws == null or want == _activated:
		return
	_activated = want
	PhysicsServer3D.space_set_active(_ws.get("space"), want)


func _feet() -> Variant:
	if feet_at.is_valid():
		return feet_at.call()
	var fa: Variant = host.get("feet_at")
	if fa is Callable and (fa as Callable).is_valid():
		return (fa as Callable).call()
	var v: Variant = host.call("_visitor") if host.has_method("_visitor") else null
	return (v as Node3D).get("feet") if v is Node3D else null


func _reset_pressed() -> bool:
	if reset_at.is_valid():
		return bool(reset_at.call())
	var view: Variant = host.get("_view")
	var visit: Variant = (view as Node).get("visit") if view is Node else null
	var input: Variant = (visit as Node).get("input") if visit is Node else null
	return input is TLInput and (input as TLInput).just_pressed(&"reset")


func _cue(cue: String, at: Vector3, db: float) -> void:
	var land: Variant = host.get("land")
	var voice: Node = HomeVoice.of(land) if land is Node else null
	if voice != null:
		voice.call("cue", StringName(cue), at, db)
