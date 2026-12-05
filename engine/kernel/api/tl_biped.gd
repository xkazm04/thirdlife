class_name TLBiped
extends CharacterBody3D
## A character on two legs: walks, runs, and skates. The controller owns the physics body and drives a rig through
## the duck-typed calls of KIT-RIG-STYLE.md; without a rig it builds the kernel's stand-in. Capability: `biped`.
##
##   var hero := TLBiped.create({position = Vector3(0, 0, 0)})        # stand-in rig, walk mode
##   ctx.root.add_child(hero)
##   func _pack_tick(frame):
##       var v := ctx.input.vector(&"left", &"right", &"forward", &"back")
##       hero.move(Vector3(v.x, 0, v.y), ctx.input.pressed(&"run"))     # intent, world space; call every frame
##
## Intent in, motion out: `move()`, `brake()`, `jump()` are the only way to steer it, for a player and for AI alike.
## Grip comes from the surface under the feet (law tables): walking on ice is slow to start and slow to stop.
## Mode &"skate": thrust along the facing, momentum, low lateral grip (it drifts), long glide on ice.

signal mode_changed(mode: StringName)
signal pushed(body: RigidBody3D, impulse: float)     ## it ran into a dynamic body and pushed it
signal downed()                                      ## K2: `down()` put him on the ground
signal got_up()                                      ## K2: he stands again and takes `move` again

const OPTIONS: Array = ["rig", "rig_params", "mode", "position", "facing", "name", "group", "walk_speed", "run_speed", "accel",
	"turn_rate", "skate_speed", "skate_accel", "skate_lateral_grip", "skate_turn_rate", "skate_brake", "jump_speed",
	"body_mass", "push_strength", "sole_material", "blade_material", "get_up_frames", "body_scale", "feel", "fly_scale", "moves"]

const _Walker = preload("res://kernel/world/terrain/world_body.gd")
const _Grip = preload("res://kernel/world/terrain/grip_pose.gd")
const _Clock = preload("res://kernel/feel/clip_clock.gd")
var _grip: RefCounted = null
var _wings: RefCounted
const _WalkerSpace = preload("res://kernel/world/terrain/walker_space.gd")
const WALKER_SLIDE_HEIGHT: float = 0.84
const WALKER_HEIGHT: float = _WalkerSpace.HEIGHT

var _walker_space: _WalkerSpace
var _walker: _Walker
## Current world-space grip for a pack rig. Read while walker_motion() reports the corresponding move.
var ledge_top: Vector3:
	get:
		return _walker.ledge_top if _walker != null else Vector3.ZERO
var wall_normal: Vector3:
	get:
		return _walker.wall_normal if _walker != null else Vector3.ZERO
var mantle_progress: float:
	get:
		return _walker.mantle_progress if _walker != null else 0.0
var bar_point: Vector3:
	get:
		return _walker.bar_point if _walker != null else Vector3.ZERO
var bar_axis: Vector3:
	get:
		return _walker.bar_axis if _walker != null else Vector3.ZERO
var bar_theta: float:
	get:
		return _walker.bar_theta if _walker != null else 0.0
var bar_omega: float:
	get:
		return _walker.bar_omega if _walker != null else 0.0
var fly_scale: float = _Walker.FLY_SCALE
var _toggle_fly := false
var _climb := 0.0
var _forward_share := 1.0
var _slide: bool = false
var _low: bool = false
var _standing: CapsuleShape3D
var _sliding: CapsuleShape3D
var rig: Node3D
var mode: StringName = &"walk"         ## &"walk" or &"skate"
var walk_speed: float = 2.3
var run_speed: float = 6.0
var accel: float = 28.0                ## m/s2 on a surface with friction 1; scaled by the grip under the feet
var turn_rate: float = 10.0            ## rad/s, walking
var skate_speed: float = 9.5           ## top speed under thrust
var skate_accel: float = 6.5           ## m/s2 of thrust along the facing
var skate_lateral_grip: float = 2.2    ## 1/s: how quickly sideways slip dies; low = long drifts
var skate_turn_rate: float = 2.8       ## rad/s
var skate_brake: float = 9.0           ## m/s2 with `brake()`
var jump_speed: float = 4.5
var body_mass: float = 80.0            ## used when pushing dynamic bodies
var push_strength: float = 1.0
var sole_material: String = "rubber"   ## walking: pair law with the surface gives the grip
var blade_material: String = "steel"   ## skating: pair law with the surface gives the glide
var surface: String = ""               ## material id under the feet ("" = nothing tagged)
var grounded: bool = false
var _move: Vector3 = Vector3.ZERO
var _run: bool = false
var _brake: bool = false
var _jump: bool = false
var _frame: int = 0
var _metrics: Dictionary = {}
var get_up_frames: int = 24            ## K2: frames he takes to rise after `down()` (still ignoring `move`)
var _shape: CollisionShape3D = null
var _body_scale: float = 1.0
var _down_left: int = 0                # K2: frames still lying
var _rise_left: int = 0                # K2: frames still rising
var _stumble_left: int = 0
var _stumble_frames: int = 0
var _stumble_lean: float = 0.0
var _lying_by_tip := false
var _get_up_clip: StringName = &""
var _on_held: bool = false             # K2: the last step stood on a held ball
var _was_on_held: bool = false
var _kept_platform: Array = []         # the platform settings to give back when he steps off it
var _feel = null                       # K8: hit-stop, stun, push-back (kernel/feel/hit_state.gd), made by TLHit
var _clock = null                      # E1: the rig clip's timeline (kernel/feel/clip_clock.gd), made by play_clip
## 1.35: false = the rig is not posed each tick (no locomotion, clip clock, tick or grip fit; clips still start). For a run
## nobody sees, when nothing the game reads comes from the pose (a headless idle run): the pose is drawing only there.
var pose_rig: bool = true


## Options: rig (a rig node; default: TLRigs when installed, else the stand-in), rig_params, mode, position,
## facing (radians about y), name, group, and any tuning variable of this class.
static func create(opts: Dictionary = {}) -> TLBiped:
	TLContext.require("biped", "TLBiped")
	var b: TLBiped = TLBiped.new()
	for k: String in opts.keys():
		if not OPTIONS.has(k):
			push_error("TLBiped.create: unknown option '%s' (options: %s)" % [k, ", ".join(PackedStringArray(OPTIONS))])
		elif not ["rig", "rig_params", "mode", "position", "facing", "name", "group", "body_scale", "feel", "moves"].has(k):
			b.set(k, opts[k])
	match StringName(opts.get("feel", &"default")):
		&"walker":
			b._walker_space = _WalkerSpace.new()
			b._walker_space.body = b.get_rid()
			b._walker = _Walker.new(b._walker_space)
			b.walk_speed = _Walker.WALK_MPS
			b.run_speed = _Walker.RUN_MPS
			b.jump_speed = _Walker.JUMP_V
		&"default":
			pass
		_:
			push_error("TLBiped.create: unknown feel '%s'" % opts["feel"])
	if opts.has("moves"):
		if b._walker == null or not opts.moves is Array:
			push_error("TLBiped.create: moves requires walker feel and an Array of move names")
		else:
			for move_name: Variant in opts.moves:
				match move_name:
					&"ledge": b._walker.grips.ledges = true
					&"bar": b._walker.grips.bars = true
					_: push_error("TLBiped.create: unknown walker move '%s'" % str(move_name))
	var given: Variant = opts.get("rig")
	if given is Node3D:
		var problems: PackedStringArray = TLStandin.check_rig(given as Node3D)
		if problems.is_empty():
			b.rig = given
		else:
			push_error("TLBiped: the rig cannot be used (%s); using the stand-in" % "; ".join(problems))
	if b.rig == null:
		# P12: starting in the requested mode saves a helmet mesh rebuild on the main thread.
		var rp: Dictionary = (opts["rig_params"] as Dictionary).duplicate() if typeof(opts.get("rig_params")) == TYPE_DICTIONARY else {}
		if b._walker != null:
			rp.get_or_add("backpack", false)   # bare back until flight, unless the pack dressed this rig
		var md: String = str(opts.get("mode", "walk"))
		if not rp.has("mode") and (md == "walk" or md == "skate"):
			rp["mode"] = md
		b.rig = TLStandin.rig(&"biped", rp)
	b._metrics = b.rig.call("metrics")
	var h: float = float(b._metrics.get("height", 1.8))
	var r: float = float(b._metrics.get("radius", 0.3))
	var cs: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = r
	cap.height = maxf(h, r * 2.0)
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	b.add_child(cs)
	b._shape = cs
	if opts.has("body_scale") or b._walker != null:
		b.set_body_scale(float(opts.get("body_scale", 1.0)))
	b.add_child(b.rig)
	b.floor_snap_length = 0.25
	if opts.has("position"):
		b.position = opts["position"]
	if opts.has("facing"):
		b.rotation.y = float(opts["facing"])
	if opts.has("name"):
		b.name = str(opts["name"])
	if opts.has("group"):
		b.add_to_group(str(opts["group"]))
	b.mode = StringName(str(opts.get("mode", "walk")))
	return b


## Send the mode once both nodes enter the tree so the skeleton can update.
func _ready() -> void:
	if rig != null:
		rig.call("set_param", &"mode", mode)


## The intent for this frame: a world-space direction (y ignored), length 0..1. Call it every frame; zero = stop.
func move(direction: Vector3, run: bool = false) -> void:
	_move = Vector3(direction.x, 0.0, direction.z).limit_length(1.0)
	_run = run
	_forward_share = 1.0


func brake(on: bool = true) -> void:
	_brake = on


## Jumps on the next frame if it stands on something.
func jump() -> void:
	_jump = true


## Mark the cylinder/capsule shapes of a static body as finite swing bars.
static func mark_bar(body: CollisionObject3D) -> void:
	if not body is StaticBody3D:
		push_error("TLBiped.mark_bar: expected a StaticBody3D")
		return
	body.set_meta(&"tl_bar", true); body.add_to_group(&"tl_bar")   # the group: chase cameras do not avoid a bar

## Requests a grounded run slide, or drops a walker from a ledge or bar.
func slide() -> void:
	if _walker != null:
		_slide = true

## Sets walker flight for the next physics step.
func fly(on: bool = true) -> void:
	if _walker != null:
		_toggle_fly = on != (_walker.mode == "fly")

func is_flying() -> bool:
	return _walker != null and _walker.mode == "fly"


## Vertical intent for the next walker flight step.
func climb(v: float) -> void:
	_climb = clampf(v, -1.0, 1.0)


## Walker locomotion after the last physics step: ground, air, fly, slide, slope, hang, mantle or bar.
func walker_motion() -> StringName:
	return StringName(_walker.mode) if _walker != null else &""


func set_mode(mode_: StringName) -> void:
	if mode_ != mode:
		mode = mode_
		if rig != null and is_inside_tree():
			rig.call("set_param", &"mode", mode)
		mode_changed.emit(mode)


## Reads four (or more) declared actions and moves: map keys left, right, forward, back, and optionally run, brake,
## jump. `view` turns the stick into world space (pass an orbit camera's `yaw_basis()` for camera-relative control).
func drive_from_input(input: TLInput, map: Dictionary, view: Basis = Basis.IDENTITY) -> void:
	var v: Vector2 = input.vector(map["left"], map["right"], map["forward"], map["back"])
	move(view * Vector3(v.x, 0.0, v.y), map.has("run") and input.pressed(map["run"]))
	_forward_share = maxf(0, -v.normalized().y)
	if map.has("fly") and input.just_pressed(map["fly"]):
		fly(not is_flying())
	if map.has("climb") or map.has("descend"):
		var up := input.strength(map["climb"]) if map.has("climb") else 0.0
		var down_intent := input.strength(map["descend"]) if map.has("descend") else 0.0
		climb(up - down_intent)
	if map.has("brake"):
		brake(input.pressed(map["brake"]))
	if map.has("jump") and input.just_pressed(map["jump"]):
		jump()
	if map.has("slide") and input.just_pressed(map["slide"]):
		slide()


## Unit vector the body faces (its -z).
func forward() -> Vector3:
	return -global_transform.basis.z


func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

## Puts the character somewhere, at rest.
func place(at: Vector3, facing: float = 0.0) -> void:
	global_position = at
	rotation.y = facing
	velocity = Vector3.ZERO
	if _walker != null:
		var held_grip := _walker.mode in ["hang", "mantle", "bar"]
		_walker.rest()
		_toggle_fly = false
		_climb = 0.0
		_set_low(false)
		_jump = false
		_slide = false
		grounded = true
		if held_grip or _rig_has(&"slide"):
			rig.call("play", &"")
	if is_inside_tree():
		reset_physics_interpolation()   # D15: drawn at the new place at once, never a glide from the old one (draw only)


var _ctx: TLContext = null
var _feet_query: PhysicsShapeQueryParameters3D = null


## K2, K3. True when a ball (TLBall: held, or loose and moving: a puck just shot or poked from under him) touches the
## bottom of the body. K3: with a body of 0.66 m the rounded bottom reaches a puck 0.18 m from his centre (0.12 m at 0.3 m).
func _held_under_feet() -> bool:
	if _feet_query == null:
		var s: SphereShape3D = SphereShape3D.new()
		s.radius = _body_radius() + 0.05
		_feet_query = PhysicsShapeQueryParameters3D.new()
		_feet_query.shape = s
		_feet_query.exclude = [get_rid()]
		_feet_query.collide_with_areas = false
	(_feet_query.shape as SphereShape3D).radius = _body_radius() + 0.05
	_feet_query.transform = Transform3D(Basis.IDENTITY, global_position + up_direction * _body_radius())
	# K6: the pack's own physics space (a world gives every pack its own; the viewport's space is empty there)
	for hit: Dictionary in TLContext.space_state_of(self).intersect_shape(_feet_query, 8):
		var o: Object = hit.get("collider")
		if o is TLBall:
			return true
	return false


func _body_radius() -> float:
	return body_radius()


# ---- K2: down, shove, stumble, a body sized with the rig ------------------------------------------------------------

## Holds him down for `frames` ticks, then plays the rise over `get_up_frames`.
## A moving biped falls along his horizontal velocity. At rest he falls forward.
func down(frames: int) -> void:
	TLHit._down(self, frames, Vector3.ZERO)


## True from `down()` until he stands again (lying and rising).
func is_down() -> bool:
	return _down_left > 0 or _rise_left > 0


## Frames until he takes `move` again (0 when he stands).
func down_frames_left() -> int:
	return _down_left + (get_up_frames if _down_left > 0 else _rise_left)


## Moves him without a fall: `impulse` in N s, divided by `body_mass` and added to his velocity (also while down).
func shove(impulse: Vector3) -> void:
	velocity += impulse / maxf(body_mass, 1.0)


## A short loss of control for `frames`: a third of the intent reaches the legs, no brake, and the rig leans to the
## side (`lean`, -1 left .. 1 right, fading to 0); the TLRigs biped shows the lean, the stand-in shows nothing.
## Ignored while he is down.
func stumble(frames: int, lean: float = 0.7) -> void:
	if is_down() or frames <= 0:
		return
	_stumble_left = frames
	_stumble_frames = frames
	_stumble_lean = clampf(lean, -1.0, 1.0)
	_rig_param(&"lean", _stumble_lean)


func is_stumbling() -> bool:
	return _stumble_left > 0


## Sizes the collision body with the rig: the capsule is the rig's metrics (radius, height at rig scale 1) times
## `scale_`. Call it with the scale you give the rig (`rig.scale = Vector3(2.2, 2.2, 2.2)`; `set_body_scale(2.2)`).
## 1.0 = the body a biped always had. Also the create option `body_scale`.
func set_body_scale(scale_: float) -> void:
	_body_scale = clampf(scale_, 0.1, 10.0)
	if _shape == null:
		return
	var h: float = float(_metrics.get("height", 1.8)) * _body_scale
	var r: float = float(_metrics.get("radius", 0.3)) * _body_scale
	if _walker != null:
		h = WALKER_HEIGHT * _body_scale
		r = _WalkerSpace.RADIUS * _body_scale
		_walker_space.walker_radius = r
		_walker_space.walker_height = h
		_sliding = CapsuleShape3D.new()
		_sliding.radius = r
		_sliding.height = WALKER_SLIDE_HEIGHT * _body_scale
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = r
	cap.height = maxf(h, r * 2.0)
	_standing = cap
	if _low:
		cap = _sliding
	_shape.shape = cap
	_shape.position.y = cap.height * 0.5


## The radius of the collision body in metres (the rig's radius times the body scale).
func body_radius() -> float:
	if _shape != null and _shape.shape is CapsuleShape3D:
		return (_shape.shape as CapsuleShape3D).radius
	return 0.3


## E1 (1.14): plays a rig clip on a frame timeline: `timing` [[frame, clip frame], ...] from this call (the next tick is
## frame 1), rising, linear between; [] = its own pace, as after the last knot. Hit-stop holds it; another play ends it.
func play_clip(clip: StringName, timing: Array = [], blend: float = 0.034) -> void:
	_clock = _Clock.play(self, clip, timing, blend)


## E1 (1.14): the clip playing now runs at `speed` clip frames per tick (1 = as authored, 0 = held) until it changes.
func set_clip_speed(speed: float) -> void:
	_clock = _Clock.paced(rig, speed, _clock)


## E1 (1.14): the rig clip now (&"" = locomotion) and its time in frames. Drawing only, like the two above (no hash).
func clip_now() -> StringName:
	return _Clock.now(rig)


func clip_frame() -> float:
	return _Clock.frame_of(rig)


## Kernel side: the state of down and stumble, for the state hash ("" while he stands and does not stumble).
func _down_text() -> String:
	var feel: String = _feel.text() if _feel != null else ""   # K8: "" unless a hit-stop, stun or push runs
	if _down_left <= 0 and _rise_left <= 0 and _stumble_left <= 0 and feel.is_empty():
		return ""
	return "%d,%d,%d" % [_down_left, _rise_left, _stumble_left] + feel


func _rig_has(clip: StringName) -> bool:
	return rig != null and not rig is TLStandinRig and rig.has_method("clips") and (rig.call("clips") as PackedStringArray).has(String(clip))


func _rig_param(p: StringName, v: Variant) -> void:
	if rig != null and rig.has_method("set_param"):
		rig.call("set_param", p, v)


func _set_low(low: bool) -> void:
	if low == _low:
		return
	_low = low
	_walker_space.crouched = low
	var cap: CapsuleShape3D = _sliding if low else _standing
	_shape.shape = cap
	_shape.position.y = cap.height * 0.5
	_shape.force_update_transform()


func _walker_tick(delta: float, mv: Vector3, brk: bool) -> void:
	_walker_space.space = PhysicsServer3D.body_get_space(get_rid())
	_walker.vel = velocity
	var wish: Vector3 = mv * (run_speed if _run else walk_speed)
	var in_flight := is_flying() != _toggle_fly
	var cruise := run_speed * maxf(0.0, fly_scale)
	if in_flight:
		wish = mv * lerpf(run_speed, cruise, _forward_share)
	if not in_flight and _slide and not _jump and not is_down() and _walker.can_start_slide():
		_set_low(true)
	var was_gripping := _walker.mode in ["hang", "mantle", "bar"]
	var res: Dictionary = _walker.drive(global_position, wish, _jump and not is_down(), _slide and not is_down(), brk, _toggle_fly, _climb, cruise)
	_toggle_fly = false
	_climb = 0.0
	_jump = false
	_slide = false
	global_position = res["pos"]
	velocity = res["vel"]
	grounded = res["grounded"]
	if res.events.has("fly_start") and _wings == null:
		_wings = preload("res://kernel/world/flight_wings.gd").attach(rig)
	if _wings != null:
		var share := clampf(speed() / maxf(cruise, 0.001), 0.0, 1.0)
		_wings.call("tick", is_flying(), share, _walker.fly_turn, _frame, res.events.has("fly_end"))
	if _low and _walker.mode != "slide":
		# The short capsule swept upwards covers exactly the added headroom.
		if not _walker_space._test(Transform3D(Basis.IDENTITY, global_position), Vector3.UP * (_standing.height - _sliding.height)):
			_set_low(false)
	var flat := Vector2(velocity.x, velocity.z)
	if _walker.mode in ["hang", "mantle"]:
		rotation.y = atan2(_walker.wall_normal.x, _walker.wall_normal.z)
	elif _walker.mode == "bar":
		rotation.y = _Grip.bar_facing(self, _walker)  # across the bar, kept through the swing (it reverses each half)
	elif flat.length() > 0.5:
		rotation.y = rotate_toward(rotation.y, atan2(-flat.x, -flat.y), turn_rate * delta)
	for event: String in res["events"]:
		var clip := StringName(event)
		if event == "slope":
			clip = &"slope_slide"
		elif event == "fly_start" and was_gripping:
			clip = &"fly" if _rig_has(&"fly") else &""
		elif event == "bar":
			clip = &"swing"
		elif event in ["end_slide", "end_mantle", "release", "drop"]:
			clip = &""
		if rig != null and (clip == &"" or _rig_has(clip)):
			rig.call("play", clip)
	if rig != null:                                  # 1.10: the figure's pose on a grip (kernel/world/terrain/grip_pose.gd)
		_grip = _grip if _grip != null else _Grip.new()
		_grip.call("pose", self, rig, _walker, _body_scale)

func _physics_process(delta: float) -> void:
	var held: int = _feel.step(self) if _feel != null else 0   # K8: 1 = hit-stop (everything holds), 2 = stunned
	if held == 1:
		return
	# K2: down (lying or rising) or K8 stunned: no intent, the brake on; stumbling: a third of the intent, no brake
	var mv: Vector3 = Vector3.ZERO if is_down() or held == 2 else (_move * 0.3 if _stumble_left > 0 else _move)
	var brk: bool = true if is_down() or held == 2 else (false if _stumble_left > 0 else _brake)
	_frame += 1
	var under: Dictionary = TLLaws.surface_under(self, global_position + Vector3.UP * 0.2, 0.6, [get_rid()])
	surface = str(under.get("material", "")) if under.get("hit", false) else ""
	if _walker != null:
		_walker_tick(delta, mv, brk)
		TLHit._step_down(self)
		_tick_rig(grounded)
		return
	grounded = is_on_floor()
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if mode == &"skate":
		var glide_mu: float = float(TLLaws.pair(blade_material, surface)["friction"]) if not surface.is_empty() else 0.3
		var fwd: Vector3 = forward()
		fwd.y = 0.0
		fwd = fwd.normalized()
		if mv.length() > 0.05:
			var want: float = atan2(-mv.x, -mv.z)
			rotation.y = rotate_toward(rotation.y, want, skate_turn_rate * delta)
			fwd = -global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized()
		if grounded:
			var along: float = flat.dot(fwd)
			var side: Vector3 = flat - fwd * along
			if mv.length() > 0.05 and not brk and along < skate_speed:
				along = minf(skate_speed, along + skate_accel * mv.length() * delta)
			var drag: float = glide_mu * 9.8 + (skate_brake if brk else 0.0)
			along = move_toward(along, 0.0, drag * delta)
			var side_kill: float = skate_lateral_grip + (skate_brake * 0.5 if brk else 0.0)
			side = side * maxf(0.0, 1.0 - side_kill * delta)
			flat = fwd * along + side
	else:
		var grip: float = 1.0
		if not surface.is_empty():
			grip = clampf(float(TLLaws.pair(sole_material, surface)["friction"]), 0.03, 1.0)
		var target: Vector3 = Vector3.ZERO if brk else mv * (run_speed if _run else walk_speed)
		if grounded:
			flat = flat.move_toward(target, accel * grip * delta)
		else:
			flat = flat.move_toward(target, accel * 0.1 * delta)
		if mv.length() > 0.05:
			rotation.y = rotate_toward(rotation.y, atan2(-mv.x, -mv.z), turn_rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if grounded:
		if _jump and not is_down():
			velocity.y = jump_speed
	else:
		velocity.y -= 9.8 * delta
	_jump = false
	var before: Vector3 = velocity
	# K2, K3: a ball (TLBall) is never a moving floor: held (kinematic, moved by its holder every frame) or loose (a puck
	# released, shot or poked from under him, spinning: its contact velocity reached 88 m/s in the hockey pack). While he stood
	# on one at the last step, its motion is not followed and leaving it adds nothing; the pack's own platform settings
	# come back when he stands on anything else.
	if _on_held != _was_on_held:
		if _on_held:
			_kept_platform = [platform_floor_layers, platform_on_leave]
			platform_floor_layers = 0
			platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
		else:
			platform_floor_layers = int(_kept_platform[0])
			platform_on_leave = int(_kept_platform[1]) as CharacterBody3D.PlatformOnLeave
		_was_on_held = _on_held
	move_and_slide()
	# a moving floor under him (or one already left out): is it a ball? (the floor found by snapping is in no
	# slide collision, so the feet are asked directly; a still floor costs nothing)
	_on_held = (get_platform_velocity().length_squared() > 0.000001 or _was_on_held) and is_on_floor() and _held_under_feet()
	for i: int in get_slide_collision_count():
		var col: KinematicCollision3D = get_slide_collision(i)
		var other: Object = col.get_collider()
		if other is RigidBody3D:
			var rb: RigidBody3D = other
			var closing: float = (before - rb.linear_velocity).dot(-col.get_normal())
			if closing > 0.05:
				var impulse: float = closing * minf(body_mass, rb.mass) * push_strength
				rb.apply_impulse(-col.get_normal() * impulse, col.get_position() - rb.global_position)
				pushed.emit(rb, impulse)
				TLDamage.report(rb, impulse, self)
	if _down_left > 0 or _rise_left > 0 or _stumble_left > 0:
		TLHit._step_down(self)
	_tick_rig(is_on_floor())


func _tick_rig(on_ground: bool) -> void:
	if rig != null and pose_rig:
		rig.call("set_locomotion", global_transform.basis.inverse() * velocity, on_ground)
		if _ctx == null:
			_ctx = TLContext.of(self)        # N2: the pack this biped belongs to, not "the pack of the process"
		if _clock != null and not _clock.step(rig):
			_clock = null                    # E1: the timeline ended, or the rig plays another clip
		rig.call("tick", _ctx.frame if _ctx != null else _frame)
		if _walker != null and _walker.mode in ["bar", "hang", "mantle"] and rig.has_method("_fit_grip"):
			var bar := _walker.mode == "bar"
			rig.call("_fit_grip", bar_point if bar else ledge_top, bar_axis if bar else Vector3.UP.cross(wall_normal), mantle_progress if _walker.mode == "mantle" else 0.0)
