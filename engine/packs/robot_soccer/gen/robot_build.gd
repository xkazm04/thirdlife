extends RefCounted
## Robot soccer's robot and ball (lane G-robot, 29 Nov). The rink core's skater is drawn as a robot on two wheels (the sim's
## glide is a wheeled body's roll), and the stick's blade is the robot's kicking foot: one leg of two fixed-length bones from
## a hip on its chassis to the blade on the grass (scripts/robot_view.gd solves it every frame; a bone never changes
## length). The look follows the Create pack's robots: a rounded body in the team's colour, big round eyes, a dark chest
## plate with a lamp. Built facing +x (the sim's yaw 0); the parts are named pivots that robot_view.gd turns.
##
## Measures (metres): wheels r 0.22 at z +-0.34 (0.12 wide); chassis 0.72 x 0.24 x 0.6; the head a dome 0.42 x 0.36 x 0.5
## on the back half, its top at 0.81 m (a low rover: the camera sees the carried ball over it); everything inside the sim's
## 0.4 m body circle but the leg. The leg: hip at (0.22, 0.34, 0.2), thigh 0.62, shin 0.62, foot a paddle 0.24 x 0.1 x 0.16.

const WHEEL_R: float = 0.22
const WHEEL_Z: float = 0.34
const HIP: Vector3 = Vector3(0.22, 0.34, 0.2)
const THIGH: float = 0.62
const SHIN: float = 0.62
const HEAD_TOP: float = 0.81


static func generate(ctx) -> void:
	ctx.root.set_meta(&"robot_build", "gen/robot_build.gd")


static func _piece(parent: Node3D, n: String, at: Vector3 = Vector3.ZERO) -> Node3D:
	var p := Node3D.new()
	p.name = n
	p.position = at
	parent.add_child(p)
	return p


static func _add(parent: Node3D, mk: TLMesh, n: String) -> void:
	var mi: MeshInstance3D = mk.instance(n)
	parent.add_child(mi)


## One robot: {"root", "tilt", "body", "wheel_l", "wheel_r", "head", "thigh", "shin", "foot"}. `colour` the team's
## (the cartridge's game.teams[].colour_hex, linear), `human` puts a lamp on its head.
static func robot(parent: Node3D, colour: Color, human: bool, nm: String) -> Dictionary:
	var root := _piece(parent, nm)
	var tilt := _piece(root, "Tilt")
	var body := _piece(tilt, "Body")
	var shade: Color = colour.darkened(0.25)
	var parts: Dictionary = {"root": root, "tilt": tilt, "body": body}
	for side: float in [-1.0, 1.0]:
		var w := _piece(body, "Wheel" + ("L" if side < 0.0 else "R"), Vector3(0, WHEEL_R, side * WHEEL_Z))
		var mk := TLMesh.new(61)
		mk.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.06)))
		mk.cyl(WHEEL_R, 0.12, 14, "tire")
		mk.cyl(0.1, 0.13, 8, "steel_light", Color.WHITE, -1.0, Vector3(0, -0.005, 0))
		mk.pop()
		mk.boxm(Vector3(-0.16, -0.025, -0.07), Vector3(0.16, 0.025, 0.07), "steel")   # a spoke bar: the wheel's turn shows
		_add(w, mk, "WheelMesh")
		parts["wheel_l" if side < 0.0 else "wheel_r"] = w
	# a low rover (lane G-robot step 2): the chase camera must see the carried ball over it, as Rocket League's low cars
	# let it see theirs. A chassis 0.72 long and 0.24 deep on the wheels, a kick plate ahead, the head a dome on its back
	# half (its top 0.81 m) with the eyes looking ahead over the plate.
	var mk := TLMesh.new(62)
	mk.rbox(Vector3(0.72, 0.24, 0.6), "white", shade, 0.06, Vector3(0, 0.34, 0))                 # chassis
	mk.rbox(Vector3(0.06, 0.16, 0.5), "bot_dark", Color.WHITE, 0.02, Vector3(0.36, 0.3, 0))      # the kick plate (facing +x)
	mk.boxm(Vector3(0.38, 0.33, -0.12), Vector3(0.4, 0.37, 0.12), "head_light")                   # its lamp strip
	mk.rbox(Vector3(0.12, 0.14, 0.3), "bot_dark", Color.WHITE, 0.04, Vector3(-0.36, 0.42, 0))     # the boost nozzle at the back
	_add(body, mk, "RobotBody")
	var head := _piece(body, "Head", Vector3(-0.12, 0.45, 0))
	var hm := TLMesh.new(63)
	hm.rbox(Vector3(0.42, 0.36, 0.5), "white", colour, 0.12, Vector3(0, 0.18, 0))
	for side: float in [-1.0, 1.0]:
		hm.blob(Vector3(0.05, 0.1, 0.1), 1, 0.0, "white", Color.WHITE, 0.0, Vector3(0.2, 0.2, side * 0.11))         # eye
		hm.blob(Vector3(0.025, 0.05, 0.05), 1, 0.0, "bot_dark", Color.WHITE, 0.0, Vector3(0.24, 0.195, side * 0.1))  # pupil
	if human:
		hm.cyl(0.025, 0.16, 6, "steel", Color.WHITE, -1.0, Vector3(-0.08, 0.36, 0))
		hm.blob(Vector3(0.06, 0.06, 0.06), 1, 0.0, "neon_lime", Color.WHITE, 0.0, Vector3(-0.08, 0.54, 0))
	_add(head, hm, "RobotHead")
	parts["head"] = head
	# the kicking leg: thigh and shin along their own +y from their pivots, the foot at the shin's end
	var thigh := _piece(body, "Thigh", HIP)
	var tm := TLMesh.new(64)
	tm.capsule(Vector3.ZERO, Vector3(0, THIGH, 0), 0.06, "white", shade, 8, 2)
	tm.blob(Vector3(0.08, 0.08, 0.08), 1, 0.0, "bot_dark", Color.WHITE, 0.0, Vector3.ZERO)
	_add(thigh, tm, "ThighMesh")
	var shin := _piece(body, "Shin", HIP)
	var sm := TLMesh.new(65)
	sm.capsule(Vector3.ZERO, Vector3(0, SHIN, 0), 0.05, "steel_light", Color.WHITE, 8, 2)
	sm.blob(Vector3(0.075, 0.075, 0.075), 1, 0.0, "bot_dark", Color.WHITE, 0.0, Vector3.ZERO)
	_add(shin, sm, "ShinMesh")
	var foot := _piece(shin, "Foot", Vector3(0, SHIN, 0))
	var fm := TLMesh.new(66)
	fm.rbox(Vector3(0.1, 0.1, 0.24), "white", colour, 0.03, Vector3.ZERO)
	_add(foot, fm, "FootMesh")
	parts["thigh"] = thigh
	parts["shin"] = shin
	parts["foot"] = foot
	return parts


## The ball: white with six dark patches (its roll reads), centred on its node. `r` the cartridge's game.puck.radius_m.
static func ball(parent: Node3D, r: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Ball"
	parent.add_child(n)
	var spin := _piece(n, "Spin")
	var mk := TLMesh.new(67)
	mk.blob(Vector3(r, r, r), 2, 0.0, "white")
	for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var side: Vector3 = d.cross(Vector3(0.3, 0.9, 0.2)).normalized() * 0.0
		mk.blob(Vector3(r * 0.42, r * 0.42, r * 0.42) * Vector3(1.0 if d.x == 0.0 else 0.25, 1.0 if d.y == 0.0 else 0.25, 1.0 if d.z == 0.0 else 0.25), 1, 0.0, "bot_dark", Color.WHITE, 0.0, d * r * 0.93 + side)
	_add(spin, mk, "BallMesh")
	var shadow := _piece(parent, "BallShadow")
	var sh := TLMesh.new(68)
	sh.cyl(r * 0.9, 0.004, 16, "grass_dark")
	_add(shadow, sh, "BallShadowMesh")
	n.set_meta(&"shadow", shadow)
	n.set_meta(&"spin", spin)
	return n
