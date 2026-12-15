extends RefCounted
## Toybox A6 "Neighbours use your build" (14 Dec 2026, docs/plans/toybox-2026-12-14): one resident trying the Home's run
## (residents.gd makes them). A figure of the walker's own rig in another coat, with a body of its own in the visitor's
## space: a capsule like his (terrain/walker_space.gd) moved by his own walking (terrain/world_body.gd: the same weight,
## jump, risers and one-block hops), on layer LAYER, mask 1 (it meets the ground, the blocks and the pieces; never the
## walker, the loose things or another resident). It plays through a person's hand (TLHand's profile numbers, B/1 #10):
##   route     the start zone's floor centre, the checkpoints in their rules' order, the finish; a waypoint is reached
##             when the feet cell is in its zone
##   reaction  after a waypoint (and after a stop) it waits the profile's `reaction` frames before steering on
##   aim       its heading is off by up to `aim_miss` x AIM_DEG, a new error every AIM_EVERY frames; it overshoots a
##             waypoint by the profile's `overshoot` frames before turning
##   lapses    `lapses_per_minute` times a minute it stands still for `lapse` frames
##   jump      blocked while it wants to go on (its speed under BLOCKED_MPS for BLOCKED_FRAMES), it jumps after a reaction
##   falls     its feet FALL_M below the start: back at the last waypoint (a respawn); more than FALLS_MAX ends the try
## A try ends finished (the finish zone reached), fallen or out of time (TRY_FRAMES). Every draw is a hash of its seed,
## its hand and the frame (no generator): the same course, hand and seed walk the same way. Never a pack's space.

const WalkerSpace := preload("res://kernel/world/terrain/walker_space.gd")
const WorldBody := preload("res://kernel/world/terrain/world_body.gd")
const Check := preload("res://kernel/world/build/rules_check.gd")
const LAYER := 16
const PACE := 6.0                        # m/s: a resident jogs
const AIM_DEG := 28.0
const AIM_EVERY := 40
const BLOCKED_MPS := 0.8
const BLOCKED_FRAMES := 6
const FALL_M := 12.0
const FALLS_MAX := 3
const TRY_FRAMES := 3600
const COATS := {"newcomer": {"top": "flag_b", "legs": "wood_dark"}, "regular": {"top": "flag_a", "legs": "stone"},
	"sharp": {"top": "grass", "legs": "wood_dark"}}

var hand := "regular"
var p: Dictionary = {}                   # the profile's numbers (TLHand.PROFILES)
var seed := 0
var route: Array = []                    # [{"box", "at": Vector3}, ...] start, checkpoints, finish
var goal := 1                            # the waypoint it heads for (0 is the start, where it stands)
var feet := Vector3.ZERO
var frames := 0
var done := false
var finished := false
var falls := 0
var node: Node3D = null
var rig: Node3D = null
var ws: RefCounted = null                # walker_space.gd: its capsule in the visitor's space
var mover: RefCounted = null             # world_body.gd
var _wait := 0                           # frames before it steers (a reaction)
var _over := 0                           # frames it keeps its old heading (an overshoot)
var _lapse_to := -1
var _aim := 0.0
var _heading := Vector3.FORWARD
var _blocked := 0
var _jump_at := -1
var _last := Vector3.ZERO


func _init(space: Object, parent: Node3D, hand_: String, seed_: int, route_: Array) -> void:
	hand = hand_
	p = TLHand.PROFILES.get(hand, {})
	seed = seed_
	route = route_
	var at: Vector3 = route[0].at
	var side := (_draw(1) - 0.5) * 1.2
	feet = at + Vector3(side, 0.0, (_draw(2) - 0.5) * 1.2)
	ws = WalkerSpace.new()
	ws.set("space", space.get("space"))
	var cap := CapsuleShape3D.new()
	cap.radius = WalkerSpace.RADIUS
	cap.height = WalkerSpace.HEIGHT
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_KINEMATIC)
	PhysicsServer3D.body_set_space(body, space.get("space"))
	PhysicsServer3D.body_add_shape(body, cap.get_rid(), Transform3D(Basis(), Vector3(0.0, WalkerSpace.HEIGHT * 0.5, 0.0)))
	PhysicsServer3D.body_set_collision_layer(body, LAYER)
	PhysicsServer3D.body_set_collision_mask(body, 1)
	ws.set("body", body)
	ws.set_meta(&"cap", cap)
	var g: float = ws.call("ground_at", feet.x, feet.z, feet.y + 3.0)
	if not is_nan(g):
		feet.y = g
	ws.call("place", feet)
	mover = WorldBody.new(ws)
	mover.set("step_risers", true)
	mover.set("fits_grid", true)
	node = Node3D.new()
	node.name = "Resident_%s_%d" % [hand, seed]
	parent.add_child(node)
	rig = TLRigs.build("biped", {"backpack": false, "colors": COATS.get(hand, {})})
	if rig != null:
		node.add_child(rig)
	node.position = feet
	_last = feet
	_wait = _range("reaction")


## One physics frame of its try.
func tick(frame: int) -> void:
	if done:
		return
	frames += 1
	var wp: Dictionary = route[goal]
	if Check.box_has(wp.box, Vector3i((feet + Vector3(0, 0.05, 0)).floor())):
		if goal == route.size() - 1:
			finished = true
			done = true
			return
		goal += 1
		_wait = _range("reaction")
		_over = _range("overshoot")
		wp = route[goal]
	if frames >= TRY_FRAMES:
		done = true
		return
	if _lapse_to < frame and _draw(frame * 7 + 3) < float(p.get("lapses_per_minute", 0.0)) / 3600.0:
		_lapse_to = frame + _range("lapse")
	if frames % AIM_EVERY == 1:
		_aim = deg_to_rad((_draw(frame * 5 + 11) * 2.0 - 1.0) * float(p.get("aim_miss", 0.0)) * AIM_DEG)
	var to: Vector3 = (wp.at as Vector3) - feet
	to.y = 0.0
	var want := Vector3.ZERO
	if _wait > 0 or frame < _lapse_to:
		_wait = maxi(0, _wait - 1)
	elif _over > 0:
		_over -= 1
		want = _heading * PACE
	elif to.length() > 0.05:
		_heading = to.normalized().rotated(Vector3.UP, _aim)
		want = _heading * PACE
	var moved := Vector2(feet.x - _last.x, feet.z - _last.z).length() * 60.0
	_blocked = _blocked + 1 if want != Vector3.ZERO and moved < BLOCKED_MPS else 0
	if _blocked == BLOCKED_FRAMES and _jump_at < frame:
		_jump_at = frame + _range("reaction")
	var jump := frame == _jump_at
	_last = feet
	var res: Dictionary = mover.call("drive", feet, want, jump, false)
	feet = res.pos
	ws.call("place", feet)
	if feet.y < (route[0].at as Vector3).y - FALL_M:
		falls += 1
		if falls > FALLS_MAX:
			done = true
			return
		feet = route[maxi(goal - 1, 0)].at
		ws.call("place", feet)
		mover.call("rest")
		_wait = _range("reaction")
	node.position = feet
	var d := feet - _last
	d.y = 0.0
	if d.length() > 0.002:
		node.rotation.y = atan2(-d.x, -d.z)
	if rig != null:
		rig.call("set_locomotion", (d * 60.0).rotated(Vector3.UP, -node.rotation.y), bool(mover.get("grounded")))
		rig.call("tick", frame)


func free_all() -> void:
	if ws != null and (ws.get("body") as RID).is_valid():
		PhysicsServer3D.free_rid(ws.get("body"))
		ws.set("body", RID())
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = null


## A draw in [0, 1) from its seed, its hand and `k` (no generator).
func _draw(k: int) -> float:
	return float(hash([seed, hand, k]) & 0xFFFFFF) / float(0x1000000)


## A whole number of frames in the profile's range `key` ([lo, hi]; 0 for a perfect hand).
func _range(key: String) -> int:
	var r: Array = p.get(key, [0, 0])
	return int(r[0]) + int(floor(_draw(frames * 13 + key.length() * 101) * float(int(r[1]) - int(r[0]) + 1)))
