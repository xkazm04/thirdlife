extends RefCounted
## Toybox A3 "Builds that move" (14 Dec 2026, docs/plans/toybox-2026-12-14): a zone's blocks moved by the rules' effects
## `move`, `turn` and `home` (contracts/BUILD.md "Builds that move"), beside play_doors.gd and built the same way: the
## saved blocks never change. While a zone is away from home the blocks layer's mask (blocks_layer.gd `set_mask`, key
## KEY + zone id: a door's key is the zone id) leaves its cells out of the section meshes and the chunk bodies, and a
## copy meshed by block_mesh.gd from a scratch store holding only the zone's blocks is drawn at the mover's pose, with a
## body of the copy's own faces in the visitor's space (layer 1: the walker stands on it, loose things meet it), static
## and placed every frame: the visitor's space is stepped only while loose things are in it (loose.gd), so a body
## driven by the step would not move. Back home and still, the mask comes off and the copy goes once the sections under it are rebuilt.
##   move  {"zone", "by": [dx, dy, dz] cells, "frames"}: to home + by, eased in and out over `frames`
##   turn  {"zone", "hinge": [x, y, z] a grid corner, "axis": "x"|"y"|"z", "deg", "frames"}: round the hinge line
##   home  {"zone", "frames"}: back to the saved place
## A `move` or `turn` naming the track the zone is on, or going to, sends it home instead (a lever's second press, a
## shuttle's next beat). A new track while the zone is away waits until it is home. No mover goes faster than SPEED_MAX
## (its frames are raised); at most MOVERS_MAX at once (one more is refused, `refused` counts it).
## The walker riding (standing on its top at the last pose) is carried by the pose's change; a mover that would close
## on the walker (its cells over him at the next pose, or the ride lifting his head into something) holds this frame:
## it stops rather than crushes. Build mode coming on and every visit's start put every mover home at once.
## Never a pack's space, never a state hash; nothing here reads a clock (the progress is counted in frames).

const Blocks := preload("res://kernel/world/build/blocks.gd")
const BlockMesh := preload("res://kernel/world/build/block_mesh.gd")
const MOVERS_MAX := 16
const SPEED_MAX := 4.0                   # metres a second, at the mover's farthest cell
const KEY := 100000                      # mask keys: KEY + zone id
const CELLS_MAX := 4096
const RIDE_UP := 0.35                    # the feet this far over a top cell's face (or RIDE_DOWN under it) ride it
const RIDE_DOWN := 0.2
const RIDE_IN := 0.15                    # metres the feet may stand past a top cell's edge and still ride
const WALKER_R := 0.35                   # world_space.gd RADIUS, HEIGHT
const WALKER_H := 1.8

var build: RefCounted = null             # home_build.gd
var movers := {}                         # zone id -> mover (see `_make`)
var stats := {"started": 0, "holds": 0, "rides": 0, "homes": 0, "refused": 0, "carried_m": 0.0}
var frame := 0


func _init(b: RefCounted = null) -> void:
	build = b


func _layer() -> RefCounted:
	return build.call("layer", "blocks") if build != null else null


## The track of an effect: {"kind": "move", "by": Vector3i} or {"kind": "turn", "hinge": Vector3i, "axis", "deg"}.
static func track_of(e: Dictionary) -> Dictionary:
	if str(e.do) == "move":
		return {"kind": "move", "by": Vector3i(int(e.by[0]), int(e.by[1]), int(e.by[2]))}
	return {"kind": "turn", "hinge": Vector3i(int(e.hinge[0]), int(e.hinge[1]), int(e.hinge[2])), "axis": str(e.axis), "deg": int(e.deg)}


## The pose of `track` at eased share `k` (0 home .. 1 there).
static func pose_of(track: Dictionary, k: float) -> Transform3D:
	if track.is_empty():
		return Transform3D.IDENTITY
	if str(track.kind) == "move":
		return Transform3D(Basis.IDENTITY, Vector3(track.by) * k)
	var ax := Vector3.RIGHT if str(track.axis) == "x" else (Vector3.UP if str(track.axis) == "y" else Vector3.BACK)
	var h := Vector3(track.hinge)
	var b := Basis(ax, deg_to_rad(float(track.deg)) * k)
	return Transform3D(b, h - b * h)


static func smooth(s: float) -> float:
	var t := clampf(s, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The frames a mover takes on `track` at the least: its farthest cell at SPEED_MAX on average.
static func frames_least(track: Dictionary, lo: Vector3i, hi: Vector3i) -> int:
	var far := 0.0
	if str(track.kind) == "move":
		far = Vector3(track.by).length()
	else:
		var h := Vector3(track.hinge)
		for c: Vector3 in [Vector3(lo), Vector3(hi + Vector3i.ONE), Vector3(lo.x, hi.y + 1, lo.z), Vector3(hi.x + 1, lo.y, hi.z + 1)]:
			far = maxf(far, (c - h).length())
		far *= deg_to_rad(absf(float(track.deg)))
	return int(ceil(far / SPEED_MAX * 60.0))


## A rule's effect on zone `zid` (`box` its cells): `e` is the effect's saved form. `instant`: no glide (not used by
## the rules; a case may).
func effect(zid: int, box: Array, e: Dictionary, at_frame: int) -> void:
	frame = at_frame
	var m: Dictionary = movers.get(zid, {})
	if str(e.do) == "home":
		if not m.is_empty():
			_aim(m, 0.0, int(e.frames))
		return
	var tr := track_of(e)
	if m.is_empty():
		if movers.size() >= MOVERS_MAX:
			stats.refused += 1
			return
		m = _make(zid, box)
		if m.is_empty():
			return
		movers[zid] = m
	if (m.track as Dictionary).is_empty() or (float(m.s) <= 0.0 and float(m.to) <= 0.0):
		m.track = tr
		m.pending = {}
		_aim(m, 1.0, int(e.frames))
		stats.started += 1
	elif _same(m.track, tr):
		_aim(m, 0.0 if float(m.to) >= 1.0 else 1.0, int(e.frames))
	else:
		m.pending = {"track": tr, "frames": int(e.frames)}
		_aim(m, 0.0, int(e.frames))


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return str(a) == str(b)


func _aim(m: Dictionary, to: float, frames: int) -> void:
	m.to = to
	m.rate = 1.0 / float(maxi(frames, frames_least(m.track, m.lo, m.hi)))


## The zone's blocks alone as a copy and a kinematic body ({} when it holds no block or there is no root).
func _make(zid: int, box: Array) -> Dictionary:
	var root: Node3D = build.get("root")
	var src: RefCounted = build.get("blocks")
	if root == null or src == null:
		return {}
	var lo := Vector3i(int(box[0][0]), int(box[0][1]), int(box[0][2]))
	var hi := Vector3i(int(box[1][0]), int(box[1][1]), int(box[1][2]))
	var scratch: RefCounted = Blocks.new(int(src.get("sec")))
	var cells := {}
	var tops := {}
	for y: int in range(lo.y, hi.y + 1):
		for z: int in range(lo.z, hi.z + 1):
			for x: int in range(lo.x, hi.x + 1):
				var c := Vector3i(x, y, z)
				var code: int = src.call("get_code", c)
				if code != 0 and cells.size() < CELLS_MAX and scratch.call("put", c, code):
					cells[c] = true
	if cells.is_empty():
		return {}
	for c: Vector3i in cells:
		if not cells.has(c + Vector3i.UP):
			tops[c] = true
	var node := Node3D.new()
	node.name = "Mover_%d" % zid
	root.add_child(node)
	var mesher: RefCounted = BlockMesh.new(scratch, node, null)
	var body := RID()
	var ws: Object = _space()
	if ws != null:
		body = PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_set_space(body, ws.get("space"))
		PhysicsServer3D.body_set_collision_layer(body, 1)
		PhysicsServer3D.body_set_collision_mask(body, 0)
	for s: Vector2i in Blocks.sorted_ids(scratch.get("sections")):
		mesher.call("rebuild", s)
		var shapes: Dictionary = mesher.get("shapes")
		if body.is_valid() and shapes.has(s):
			PhysicsServer3D.body_add_shape(body, (shapes[s] as Shape3D).get_rid(),
				Transform3D(Basis.IDENTITY, Vector3(s.x * int(scratch.get("sec")), 0.0, s.y * int(scratch.get("sec")))))
	var bl := _layer()
	if bl != null:
		bl.call("set_mask", KEY + zid, lo, hi, true)
	return {"zid": zid, "lo": lo, "hi": hi, "cells": cells, "tops": tops, "node": node, "mesher": mesher, "body": body,
		"track": {}, "pending": {}, "s": 0.0, "to": 0.0, "rate": 0.0, "pose": Transform3D.IDENTITY, "held": 0,
		"masked": true, "home_at": -1}


## One physics frame: each mover glides toward its aim unless that would close on the walker `w` (the visitor: his
## `feet`, his `space`; null: nobody); a rider is carried.
func tick(at_frame: int, w: Node3D = null) -> void:
	frame = at_frame
	var ids: Array = movers.keys()
	ids.sort()
	for zid: int in ids:
		var m: Dictionary = movers[zid]
		var s := float(m.s)
		if s != float(m.to):
			var s2 := move_toward(s, float(m.to), float(m.rate))
			var was: Transform3D = m.pose
			var now := pose_of(m.track, smooth(s2))
			var feet: Variant = w.get("feet") if w != null else null
			var ride := feet is Vector3 and rides(m, was, feet as Vector3)
			var to_feet: Vector3 = now * (was.affine_inverse() * (feet as Vector3)) if ride else Vector3.ZERO
			if feet is Vector3 and (_closes(m, now, feet as Vector3, ride) or (ride and _head_hits(m, w, to_feet))):
				m.held = int(m.held) + 1
				stats.holds += 1
			else:
				m.s = s2
				m.pose = now
				_show(m)
				if ride:
					_carry(w, feet as Vector3, to_feet)
		if float(m.s) <= 0.0 and float(m.to) <= 0.0:
			_at_home(zid, m)


## The pose shown and collided now.
func _show(m: Dictionary) -> void:
	var xf: Transform3D = m.pose
	if is_instance_valid(m.node):
		(m.node as Node3D).transform = xf
	if (m.body as RID).is_valid():
		PhysicsServer3D.body_set_state(m.body, PhysicsServer3D.BODY_STATE_TRANSFORM, xf)


## Home and still: a waiting track starts; else the mask comes off and, once the sections are drawn again, the copy goes.
func _at_home(zid: int, m: Dictionary) -> void:
	if not (m.pending as Dictionary).is_empty():
		m.track = m.pending.track
		_aim(m, 1.0, int(m.pending.frames))
		m.pending = {}
		stats.started += 1
		return
	if bool(m.masked):
		m.masked = false
		m.home_at = frame
		var bl := _layer()
		if bl != null:
			bl.call("set_mask", KEY + zid, m.lo, m.hi, false)
		return
	if not _pending(m.lo, m.hi):
		_drop(zid)
		stats.homes += 1


## True when feet at `feet` stand on one of the mover's top cells at pose `xf`.
static func rides(m: Dictionary, xf: Transform3D, feet: Vector3) -> bool:
	var l := xf.affine_inverse() * feet
	var cy := floori(l.y - 0.5)
	for yy: int in [cy, cy + 1, cy - 1]:
		var dy := l.y - float(yy + 1)
		if dy > RIDE_UP or dy < -RIDE_DOWN:
			continue
		for dx: float in [-RIDE_IN, RIDE_IN]:
			for dz: float in [-RIDE_IN, RIDE_IN]:
				if (m.tops as Dictionary).has(Vector3i(floori(l.x + dx), yy, floori(l.z + dz))):
					return true
	return false


## True when the mover's cells at pose `xf` would overlap the walker standing at `feet` (a rider's own floor aside).
static func _closes(m: Dictionary, xf: Transform3D, feet: Vector3, ride: bool) -> bool:
	if ride:
		return false
	var inv := xf.affine_inverse()
	var r := WALKER_R
	for h: float in [0.45, 0.9, WALKER_H - WALKER_R]:
		var l := inv * (feet + Vector3(0.0, h, 0.0))
		var c := Vector3i(l.floor())
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var q := c + Vector3i(dx, dy, dz)
					if not (m.cells as Dictionary).has(q):
						continue
					var near := l.clamp(Vector3(q), Vector3(q) + Vector3.ONE)
					if near.distance_to(l) < r:
						return true
	return false


## True when the walker carried to `to_feet` would meet something above him (a ceiling): the lift holds.
func _head_hits(m: Dictionary, w: Node3D, to_feet: Vector3) -> bool:
	var ws: Object = _space()
	if ws == null:
		return false
	var st := PhysicsServer3D.space_get_direct_state(ws.get("space"))
	if st == null:
		return false
	var cap := CapsuleShape3D.new()
	cap.radius = WALKER_R - 0.08
	cap.height = WALKER_H - 0.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, to_feet + Vector3(0.0, 0.25 + cap.height * 0.5 + 0.05, 0.0))
	q.collision_mask = 1
	var ex: Array[RID] = []
	for zid: int in movers:
		if (movers[zid].body as RID).is_valid():
			ex.append(movers[zid].body)
	q.exclude = ex
	return not st.intersect_shape(q, 1).is_empty()


## The walker carried from `from` to `to` (his feet, his body in the space; his speed is not changed by the ride).
func _carry(w: Node3D, from: Vector3, to: Vector3) -> void:
	var d := to - from
	w.set("feet", to)
	if w.get("_last") is Vector3:
		w.set("_last", (w.get("_last") as Vector3) + d)
	w.position = to
	var sp: Variant = w.get("space")
	if sp is Object and (sp as Object).has_method("place"):
		(sp as Object).call("place", to)
	stats.rides += 1
	stats.carried_m = float(stats.carried_m) + d.length()


func _pending(lo: Vector3i, hi: Vector3i) -> bool:
	var store: RefCounted = build.get("blocks")
	var dirty: Dictionary = store.get("dirty")
	var a: Vector2i = store.call("section_of", lo - Vector3i(2, 0, 2))
	var b: Vector2i = store.call("section_of", hi + Vector3i(2, 0, 2))
	for sz in range(a.y, b.y + 1):
		for sx in range(a.x, b.x + 1):
			if dirty.has(Vector2i(sx, sz)):
				return true
	return false


func _drop(zid: int) -> void:
	var m: Dictionary = movers.get(zid, {})
	if m.is_empty():
		return
	if (m.body as RID).is_valid():
		PhysicsServer3D.free_rid(m.body)
	if is_instance_valid(m.node):
		(m.node as Node).queue_free()
	if bool(m.masked):
		var bl := _layer()
		if bl != null:
			bl.call("set_mask", KEY + zid, m.lo, m.hi, false)
	movers.erase(zid)


## Every mover home at once (build mode comes on, a visit begins or ends, a run starts).
func clear() -> void:
	for zid: int in movers.keys():
		_drop(zid)


## Zone `zid`'s pose now (identity: home or no mover), for a case and the HUD.
func pose(zid: int) -> Transform3D:
	return movers[zid].pose if movers.has(zid) else Transform3D.IDENTITY


func _space() -> Object:
	var pl: RefCounted = build.call("layer", "pieces") if build != null else null
	var ctx: Variant = pl.get("ctx") if pl != null else null
	return (ctx as Dictionary).get("space") if ctx is Dictionary else null
