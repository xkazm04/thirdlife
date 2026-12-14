extends RefCounted
## Toybox A9 (14 Dec 2026, A/1 #9 "Pick it up" fused with B/1's unpicked #2 "Hands"; docs/plans/toybox-2026-12-14): the
## walker's hands in the Home, outside build mode. One E for the whole Home, in this order (C/1 "Race the switch": E is
## one edge per press, a held key never acts twice):
##   1. the feet cell is in a zone a rule fires `on: use` -> the rule (rules_play.gd, as built);
##   2. hands full -> set down: a piece at the cell AHEAD cells in front (its ghost shows there, red with the blocks'
##      reason when it may not go), as ONE batch of `lift` + `put` (one Ctrl+Z); a loose thing let go in front of him;
##   3. a piece or a loose thing within REACH_M in front -> pick it up (the prompt says "pick up <kind>");
##   4. else E is the visit's (a game plot: enter the game).
## An E this file takes is taken back from the scheduler (rules_play.gd `claim_enter`). Q throws a held loose thing
## (THROW_FWD forward, THROW_UP up, half his own speed on top) or puts a held piece back where it was. While his hands are
## full he walks at PACE_K of his pace (the visitor's meta `tl_pace_k`, read by kernel/runner/visit.gd). A thing too big
## for two arms (bounds over BIG_M or BIG_M3) is not picked up: he pushes it. Build mode, a game on stage, a reset or a
## run's start empty his hands (a piece back, a loose thing home). Nothing here is saved but the set-down batch.

const Kinds := preload("res://kernel/world/build/loose/loose_kinds.gd")
const Catalog := preload("res://kernel/world/build/piece_catalog.gd")
const PieceGhost := preload("res://kernel/world/build/piece_ghost.gd")
const REACH_M := 2.5
const AHEAD := 2                         # cells in front of the feet cell a piece is set down in
const PACE_K := 0.8
const THROW_FWD := 9.6
const THROW_UP := 5.4
const HOLD := Vector3(0.0, 1.05, -0.75)  # where a held thing is, in the walker's frame (-z ahead)
const BIG_M := 3.2
const BIG_M3 := 4.0

var host: Node = null                    # build_mode.gd
var loose: RefCounted = null             # loose.gd
var on := true
var held := {}                           # {} | {"what": "piece", "at", "rec", "node"} | {"what": "toy", "at"}
var prompt := ""                         # what E does now ("" nothing of this file's): "pick up bench", "set down bench"
var said := ""                           # the last refusal, shown by the prompt for SAY_FRAMES
var use_at: Callable                     # () -> bool, a case's E edge; else the visit's TLInput `enter`
var throw_at: Callable                   # () -> bool, a case's Q edge; else the visit's TLInput `leave`
var stats := {"picked": 0, "set": 0, "refused": 0, "thrown": 0, "let_go": 0, "back": 0}
var ghost: Node3D = null
var _said_at := -1000
var _frame := 0
var _target := {}                        # the set-down cell and op shown now: {"cell", "op", "why"}

const SAY_FRAMES := 120


func _init(h: Node, lp: RefCounted) -> void:
	host = h
	loose = lp


func tick(frame: int) -> void:
	_frame = frame
	prompt = ""
	if not on or host == null:
		return
	var play: RefCounted = host.get("play")
	var stage := int(host.call("_stage")) if host.has_method("_stage") else -1
	if bool(host.get("active")) or stage >= 0:
		if not held.is_empty():
			drop("build" if stage < 0 else "stage")
		_hide_ghost()
		return
	var v := _visitor()
	var feet: Variant = _feet(v)
	if not (feet is Vector3):
		return
	var yaw := float(v.get("face_yaw")) if v != null else 0.0
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	if str(held.get("what", "")) == "toy" and not _still_held():
		held = {}                                   # a reset took it home
	var e := _edge(use_at, &"enter")
	var q := _edge(throw_at, &"leave")
	var cell: Vector3i = play.call("feet_cell_reaching", feet) if play != null else Vector3i(feet.floor())
	var rules_take_e: bool = play != null and bool(play.call("uses_here", cell))
	if held.is_empty():
		var near := nearest(feet as Vector3, fwd)
		if not near.is_empty() and not rules_take_e:
			prompt = "pick up " + str(near.kind)
			if e:
				_pick(near)
				play.call("claim_enter")
		_hide_ghost()
	else:
		_follow(feet as Vector3, yaw)
		if str(held.what) == "piece":
			_aim(feet as Vector3, fwd)
		if not rules_take_e:
			prompt = ("set down %s" % _kind_of(held)) + ("   Q throw" if str(held.what) == "toy" else "   Q put it back")
			if e:
				set_down(fwd, (feet as Vector3))
				play.call("claim_enter")
		if q and not held.is_empty():
			if str(held.what) == "toy":
				throw(fwd)
			else:
				drop("q")
	if said != "" and frame - _said_at < SAY_FRAMES and prompt != "":
		prompt = said
	if v != null:
		v.set_meta(&"tl_pace_k", PACE_K if not held.is_empty() else 1.0)


## The nearest piece or loose thing within REACH_M of `feet`, in front of him (`fwd`), not too big: {"what", "at",
## "kind", "d"} or {}.
func nearest(feet: Vector3, fwd: Vector3) -> Dictionary:
	var best := {}
	var b: RefCounted = host.get("build")
	var pl: RefCounted = b.call("layer", "pieces") if b != null else null
	if loose != null:
		for a: Vector3i in loose.get("things"):
			var c: Vector3 = loose.call("centre_of", a)
			best = _better(best, "toy", a, str(loose.call("at", a).kind), c, feet, fwd)
	if pl != null:
		var s0: Vector2i = pl.call("section_of", Vector3i(feet.floor()))
		for dz: int in range(-1, 2):
			for dx: int in range(-1, 2):
				for a: Vector3i in (pl.get("by_sec") as Dictionary).get(s0 + Vector2i(dx, dz), {}):
					var r: Dictionary = pl.get("pieces")[a]
					if Kinds.is_loose(str(r.part)) and loose != null and not (loose.get("things") as Dictionary).is_empty():
						continue
					var box: AABB = (r.proto as Dictionary).aabb
					if maxf(box.size.x, maxf(box.size.y, box.size.z)) > BIG_M or box.size.x * box.size.y * box.size.z > BIG_M3:
						continue
					best = _better(best, "piece", a, str(r.part), (r.xf as Transform3D) * box.get_center(), feet, fwd)
	return best


func _better(best: Dictionary, what: String, a: Vector3i, kind: String, c: Vector3, feet: Vector3, fwd: Vector3) -> Dictionary:
	var d := Vector2(c.x - feet.x, c.z - feet.z)
	if d.length() > REACH_M or c.y < feet.y - 1.0 or c.y > feet.y + 2.5:
		return best
	if d.length() > 0.3 and Vector2(fwd.x, fwd.z).dot(d.normalized()) < 0.3:
		return best
	if not best.is_empty() and float(best.d) <= d.length():
		return best
	return {"what": what, "at": a, "kind": kind, "d": d.length()}


## Sets down what is held: a piece as one batch (`lift` where it was, `put` at the cell ahead) or refused with the reason
## (he keeps it); a loose thing let go in front of him at his own speed.
func set_down(fwd: Vector3, feet: Vector3) -> bool:
	if str(held.get("what", "")) == "toy":
		_release(Vector3.ZERO)
		stats.let_go += 1
		return true
	_aim(feet, fwd)
	if str(_target.get("why", "")) != "":
		said = "cannot set it down: " + str(_target.why)
		_said_at = _frame
		stats.refused += 1
		return false
	var b: RefCounted = host.get("build")
	var lift := {"op": "lift"}
	lift.merge(_saved(held.rec))
	b.call("begin_batch", "hand")
	var r: Dictionary = b.call("apply", [lift, _target.op])
	b.call("end_batch")
	if not (r.refused as Array).is_empty():
		said = "cannot set it down: " + str(r.refused[0][1])
		_said_at = _frame
		stats.refused += 1
	_unhide()
	held = {}
	_hide_ghost()
	stats.set += 1
	return true


## Q with a loose thing: thrown along `fwd`.
func throw(fwd: Vector3) -> void:
	_release(fwd * THROW_FWD + Vector3.UP * THROW_UP)
	stats.thrown += 1


## Empties his hands: a piece back where it was (nothing applied), a loose thing home.
func drop(_why: String) -> void:
	if held.is_empty():
		return
	if str(held.what) == "piece":
		_unhide()
	else:
		var t: Dictionary = loose.call("at", held.at)
		if not t.is_empty():
			loose.call("home_one", held.at)
	held = {}
	_hide_ghost()
	stats.back += 1


func free_all() -> void:
	if not held.is_empty():
		drop("free")
	if ghost != null and is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null


# ------------------------------------------------------------------ parts
func _pick(near: Dictionary) -> void:
	stats.picked += 1
	said = ""
	if str(near.what) == "toy":
		held = {"what": "toy", "at": near.at}
		loose.call("hold", near.at, true)
		return
	var pl: RefCounted = (host.get("build") as RefCounted).call("layer", "pieces")
	var r: Dictionary = pl.get("pieces")[near.at]
	(pl.get("hidden") as Dictionary)[near.at] = true
	(pl.get("dirty") as Dictionary)[pl.call("section_of", near.at)] = true
	var n := Node3D.new()
	n.name = "Carried"
	for m: Array in (r.proto as Dictionary).meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.transform = m[1]
		n.add_child(mi)
	var land: Node = host.get("land")
	(land if land != null else host).add_child(n)
	held = {"what": "piece", "at": near.at, "rec": r, "node": n}


func _follow(feet: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), feet) * Transform3D(Basis(), HOLD)
	if str(held.what) == "toy":
		var t: Dictionary = loose.call("at", held.at)
		if not t.is_empty():
			var at := xf * Transform3D(Basis(), -(t.local as Transform3D).origin)
			loose.call("place", held.at, at)
	elif is_instance_valid(held.get("node")):
		var r: Dictionary = held.rec
		var box: AABB = (r.proto as Dictionary).aabb
		(held.node as Node3D).transform = xf * Transform3D((r.xf as Transform3D).basis, -box.get_center())


## The cell AHEAD cells in front of the feet cell (his facing snapped to a quarter), on the ground there; the put op
## that would set the held piece down there and why it may not ("" it may), shown as the ghost.
func _aim(feet: Vector3, fwd: Vector3) -> void:
	var step := Vector3i(roundi(fwd.x), 0, 0) if absf(fwd.x) >= absf(fwd.z) else Vector3i(0, 0, roundi(fwd.z))
	var base := Vector3i((feet + Vector3(0, 0.05, 0)).floor())
	var cell := base + step * AHEAD
	var r: Dictionary = held.rec
	var op := {"op": "put", "at": [cell.x, cell.y, cell.z], "part": r.part, "rot": r.rot, "seed": r.seed}
	if not (r.params as Dictionary).is_empty():
		op["params"] = (r.params as Dictionary).duplicate(true)
	var b: RefCounted = host.get("build")
	var lift := {"op": "lift"}
	lift.merge(_saved(r))
	var dry: Dictionary = b.call("preview", [lift, op])
	var why := ""
	for x: Array in dry.refused:
		why = str(x[1])
		break
	_target = {"cell": cell, "op": op, "why": why}
	if ghost == null or not is_instance_valid(ghost):
		ghost = PieceGhost.new()
		var land: Node = host.get("land")
		(land if land != null else host).add_child(ghost)
	var pl: RefCounted = b.call("layer", "pieces")
	var xf: Transform3D = Catalog.placement(str(r.part), cell, int(r.rot), 0.0)
	var g: float = pl.call("ground_y", cell.x + 0.5, cell.z + 0.5)
	if not is_nan(g) and g >= float(cell.y) and g < float(cell.y) + 1.0:
		xf.origin.y = g
	ghost.call("show_pieces", [[r.proto, xf]], why != "", "%s|%s" % [str(cell), why])


func _hide_ghost() -> void:
	if ghost != null and is_instance_valid(ghost):
		ghost.call("hide_ghost")


func _unhide() -> void:
	var pl: RefCounted = (host.get("build") as RefCounted).call("layer", "pieces")
	if (pl.get("hidden") as Dictionary).erase(held.at):
		(pl.get("dirty") as Dictionary)[pl.call("section_of", held.at)] = true
	if is_instance_valid(held.get("node")):
		(held.node as Node).queue_free()


func _release(extra: Vector3) -> void:
	var v := _visitor()
	var wv: Vector3 = v.get("vel") if v != null and v.get("vel") is Vector3 else Vector3.ZERO
	loose.call("hold", held.at, false, Vector3(wv.x, 0.0, wv.z) * (0.5 if extra != Vector3.ZERO else 1.0) + extra)
	held = {}


func _still_held() -> bool:
	return bool(loose.call("is_held", held.at))


static func _saved(r: Dictionary) -> Dictionary:
	var out := {"at": [r.at.x, r.at.y, r.at.z], "part": r.part}
	if not (r.params as Dictionary).is_empty():
		out["params"] = (r.params as Dictionary).duplicate(true)
	out["rot"] = r.rot
	out["seed"] = r.seed
	return out


func _kind_of(h: Dictionary) -> String:
	if str(h.what) == "toy":
		return str(loose.call("at", h.at).kind)
	return str(h.rec.part)


func _visitor() -> Node3D:
	var v: Variant = host.call("_visitor") if host.has_method("_visitor") else null
	if v is Node3D:
		return v
	var play: RefCounted = host.get("play")
	var pv: Variant = play.call("visitor_node") if play != null else null
	return pv if pv is Node3D else null


func _feet(v: Node3D) -> Variant:
	var fa: Variant = host.get("feet_at")
	if fa is Callable and (fa as Callable).is_valid():
		return (fa as Callable).call()
	return v.get("feet") if v != null else null


func _edge(c: Callable, action: StringName) -> bool:
	if c.is_valid():
		return bool(c.call())
	var view: Variant = host.get("_view")
	var visit: Variant = (view as Node).get("visit") if view is Node else null
	var input: Variant = (visit as Node).get("input") if visit is Node else null
	return input is TLInput and (input as TLInput).just_pressed(action)
