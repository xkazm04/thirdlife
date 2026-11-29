extends RefCounted
## One kart's drawn pose from its simulation: place, heading, nose, the dodge's roll, the lean of a turn, the squat
## of the throttle, the driver's hands on the wheel, the landing squash, a bump's wobble, the boost flame.
## Every angle is eased by a rate, so nothing pops; the body is lifted where a tilt would put a corner under the deck.

const PIVOT := 0.6                    # the tub turns about its middle, 0.6 m up
const CORNERS: Array = [Vector3(-0.8, 0.13, -1.25), Vector3(0.8, 0.13, -1.25), Vector3(-0.8, 0.13, 1.05), Vector3(0.8, 0.13, 1.05),
	Vector3(-0.8, 1.0, -1.25), Vector3(0.8, 1.0, -1.25), Vector3(-0.8, 1.0, 1.05), Vector3(0.8, 1.0, 1.05)]

var k
var v: Node3D
var cfg: Dictionary
var driver: Node3D
var head: Node3D
var tub: Node3D
var lean: float = 0.0                 # roll of a turn (radians, eased)
var squat: float = 0.0                # pitch of the throttle and the brake (radians, eased)
var hands: float = 0.0                # the driver's turn of the wheel (-1..1, eased)
var wobble_f: int = 0
var wobble_dir := Vector3.ZERO
var flame: Node3D = null
var lowest: float = 0.0               # the lowest drawn corner this frame (the visual tests read it)
var lift: float = 0.0


func setup(car, visual: Node3D, c: Dictionary) -> void:
	k = car
	v = visual
	cfg = c
	driver = v.get_node("Driver")
	head = v.get_node("Driver/Head")
	tub = v.get_node("Tub")


func reset() -> void:
	lean = 0.0
	squat = 0.0
	hands = 0.0
	wobble_f = 0
	_flame(false)
	tick(0)


func hit(e: Dictionary, dir: Vector3) -> void:
	wobble_f = 40 if e["type"] == "bump" else 0
	wobble_dir = dir
	TLVfx.squash(v, 0.18, 14, Vector3.UP)


func hit_back(_e: Dictionary) -> void:
	TLVfx.squash(v, 0.1, 10, Vector3.UP)


func tick(_frame: int) -> void:
	v.visible = k.alive()
	if not k.alive():
		_flame(false)
		return
	var i: Dictionary = k.intent
	var steer: float = float(i.get("steer", 0.0)) if k.stun_f <= 0 else 0.0
	var th: float = float(i.get("throttle", 0.0)) if k.stun_f <= 0 else 0.0
	# the hands on the wheel answer the steer at once; the body follows the turn it makes
	hands = move_toward(hands, steer, 0.25)
	var turn_rate: float = 0.0
	if k.on_ground:
		turn_rate = steer * k.forward_speed()
	lean = move_toward(lean, clampf(-turn_rate * 0.006, -0.12, 0.12), 0.02)
	var want_squat: float = 0.0
	if k.on_ground:
		if k.did.has("brake"):
			want_squat = -0.06
		elif k.boosting or th > 0.1:
			want_squat = 0.05 * (1.0 - clampf(k.speed() / 23.0, 0.0, 1.0)) + (0.03 if k.boosting else 0.0)
		elif th < -0.1:
			want_squat = -0.03
	squat = move_toward(squat, want_squat, 0.015)
	var b: Basis = Basis(Vector3.UP, -k.yaw) * Basis(Vector3.RIGHT, k.pitch + squat) * Basis(Vector3.BACK, lean)
	if k.flip_f >= 0:
		var t: float = clampf(float(k.flip_f) / float(cfg["jump"]["dodge_f"]), 0.0, 1.0)
		var ang: float = TAU * (t * t * (3.0 - 2.0 * t))
		var d: Vector2 = k.flip_dir
		var axis := Vector3(-d.y, 0, -d.x)            # forward flip: nose down about the right axis; a side flip rolls
		if axis.length() > 0.01:
			b = b * Basis(axis.normalized(), ang)
	if wobble_f > 0:
		wobble_f -= 1
		var w: float = sin(wobble_f * 0.6) * 0.12 * (wobble_f / 40.0)
		b = b * Basis(Vector3.BACK, w)
	var centre: Vector3 = k.pos + Vector3(0, PIVOT, 0)
	var origin: Vector3 = centre - b * Vector3(0, PIVOT, 0)
	lowest = 1e9
	for c: Vector3 in CORNERS:
		lowest = minf(lowest, (origin + b * c).y)
	lift = maxf(0.0, -lowest + 0.005)
	origin.y += lift
	lowest += lift
	v.transform = Transform3D(b, origin)
	driver.rotation = Vector3(-squat * 2.0, -hands * 0.3, -hands * 0.12)
	head.rotation = Vector3(0, -hands * 0.25, 0)
	_flame(k.boosting)


func _flame(on: bool) -> void:
	if on and flame == null:
		flame = TLVfx.attach("nitro_flame", tub, {"direction": Vector3(0, 0, 1), "scale": 1.2})
	elif not on and flame != null:
		if flame.has_method("stop"):
			flame.stop()
		flame = null
