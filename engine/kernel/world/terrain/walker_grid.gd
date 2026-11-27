extends RefCounted
## Lane F1 (day shift 27 Nov 2026): the visitor's body fits the Home's grid (world_body.gd, only with `fits_grid`, which
## only the village visitor sets: world_space.gd `ensure_mover`; a pack's TLBiped keeps it off, so its hash stays).
##
## door   The ground move lifts the 1.8 m capsule by `step_up` (0.55 m) before its sweep, so it needed 2.35 m of room: a
##        doorway 2 cells high (2.0 m clear) stopped him at the lintel's lower edge (playtest Q6 #1, measured: feet 0.55
##        over the floor, the head's side against the lintel at 2.0). When that lifted sweep is blocked, the same sweep
##        is tried from LOW_LIFTS (0.30 m: over a stair's 0.25 m riser; 0.05 m: over the floor) and the one that goes
##        farther is kept (a tie keeps the lifted one, so against a full wall nothing changes). The probe down then
##        reaches from the lift used. A ceiling 2 cells over the floor already capped the lift (the up test): a tunnel
##        walked; only its mouth stopped him.
## hop    A jump tops out 0.94 m over the floor (JUMP_V 6.93, 60 Hz), and the round foot lands on a 1 m top only when it
##        arrives above 0.85 m: a window of a few ticks, missed 3 of 3 at a walk on Tower climb (playtest Q6 #5). In the
##        air, when the move is stopped by the face of a Home block (walker_riser.gd TAGS) whose walkable top stands at
##        most HOP_UP over his feet and he is moving toward it, he steps onto it as a ground move would (lift, sweep,
##        down onto the edge, walker_riser.gd rolls him over it on the next ticks) and keeps his horizontal speed: a
##        jump onto one block works from feet 0.55 m on, on the way up or down. Two blocks (2.0 m: feet would need 1.55)
##        stay out of reach, as does a slab on a block (1.5 m: 1.05).

const LOW_LIFTS := [0.30, 0.05]       # m: the lifts tried under a lintel, highest first
const HOP_UP := 0.50                  # m: how far a Home block's top may stand over the feet for the hop
const AHEAD := 0.02                   # m past the radius, into the face, where the top is looked for


## The horizontal part of a ground move from `pos`: `rest_m` sliding along what it meets (three times at most).
## Returns {"pos", "hit"}; a hit writes `sp.last_hit`. Every walker's (a pack's too): world_body.gd `_ground_move`'s
## loop, moved here unchanged for that file's length.
static func sweep(sp: Variant, pos: Vector3, rest_m: Vector3) -> Dictionary:
	var hit := false
	for it: int in 3:
		if rest_m.length() < 0.0005:
			break
		# Sweep with 1 mm of clearance here. With the 3 cm ground-probe margin,
		# recovery can shift the sweep so far back that a short push misses the wall.
		if sp._test(Transform3D(Basis(), pos), rest_m, 0.001):
			hit = true
			sp.last_hit = {"tag": sp._tags.get(sp._res.get_collider_rid(0), "?"), "at": sp._res.get_collision_point(0), "n": sp._res.get_collision_normal(0), "from": pos}
			var travel: Vector3 = sp._res.get_travel()
			travel.y = 0.0
			pos += travel
			var rem: Vector3 = sp._res.get_remainder()
			var nrm: Vector3 = sp._res.get_collision_normal(0)
			nrm.y = 0.0
			rest_m = rem - nrm.normalized() * rem.dot(nrm.normalized()) if nrm.length() > 0.001 else Vector3.ZERO
			rest_m.y = 0.0
		else:
			pos += rest_m
			rest_m = Vector3.ZERO
	return {"pos": pos, "hit": hit}


## The ground sweep under a lintel: `lifted` is the sweep from `from + up` (blocked). Returns {"sweep", "up"}: the
## sweep (`sweep`) that went farthest horizontally from `from` and the lift it was made from.
static func under_lintel(body: RefCounted, from: Vector3, rest_m: Vector3, up: Vector3, lifted: Dictionary) -> Dictionary:
	var sp: Variant = body.get("sp")
	var best := {"sweep": lifted, "up": up}
	var best_go := _flat(lifted.pos - from)
	var best_hit: Dictionary = sp.get("last_hit")
	for lift: float in LOW_LIFTS:
		if lift >= up.y:
			continue
		sp.set("last_hit", {})
		var low := Vector3(0.0, lift, 0.0)
		var sw: Dictionary = sweep(sp, from + low, rest_m)
		var go := _flat(sw.pos - from)
		if go > best_go + 0.001:
			best = {"sweep": sw, "up": low}
			best_go = go
			best_hit = sp.get("last_hit")
	sp.set("last_hit", best_hit)
	return best


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## The hop onto one block (see the header), called in the air after the move from `from` to `pos` was stopped by
## something (`sp.last_hit`), with `hv` the horizontal velocity before the move and `wish` the asked one. Returns {} or
## {"pos"} where he now stands (on the block's edge; the caller lands him there and gives back `hv`).
static func hop(body: RefCounted, pos: Vector3, hv: Vector3, wish: Vector3) -> Dictionary:
	var sp: Object = body.get("sp")
	var hit: Dictionary = sp.get("last_hit")
	if hit.is_empty() or not hit.has("n") or wish.length() < 0.01:
		return {}
	var n: Vector3 = hit.n
	n.y = 0.0
	if n.length() < 0.3:
		return {}                                 # not a face (a floor, a ceiling)
	n = n.normalized()
	if wish.normalized().dot(n) > -0.3:
		return {}                                 # not moving toward it
	var at: Vector3 = pos - n * (float(sp.get("walker_radius")) + AHEAD)
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, pos.y + HOP_UP + 0.001, at.z), Vector3(at.x, pos.y + 0.01, at.z), 1)
	q.exclude = [sp.get("body")]
	var h: Dictionary = PhysicsServer3D.space_get_direct_state(sp.get("space")).intersect_ray(q)
	if h.is_empty() or not body.call("_walkable", h.normal) or not Riser.steps_on(sp, h.rid):
		return {}
	var step := -n * maxf(_flat(hv) / 60.0, 0.03)
	var r: Dictionary = body.call("_ground_move", pos, step)
	if str(r.state) != "ground" or (r.pos as Vector3).y < pos.y - 0.001:
		return {}
	return {"pos": r.pos}


const Riser := preload("res://kernel/world/terrain/walker_riser.gd")
