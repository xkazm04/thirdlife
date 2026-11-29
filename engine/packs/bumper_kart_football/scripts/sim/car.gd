extends RefCounted
## One car's state, in metres and seconds (the tuning's uu converted once by law.gd). pos.y is the height of the
## car's ground point (0 on the deck); yaw 0 faces -z, positive yaw turns right (+x); pitch positive is nose up.

var id: String = ""
var team: String = ""
var slot: int = 0
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw: float = 0.0
var pitch: float = 0.0
var pitch_rate: float = 0.0
var yaw_rate: float = 0.0
var on_ground: bool = true
var boost: float = 33.333
var boosting: bool = false
var supersonic: bool = false
# the jump: frames since the first jump left the ground (-1 on the ground), whether the hold still adds, the second jump
var air_f: int = -1
var hold_f: int = 0
var holding: bool = false
var second_used: bool = false
var jump_was: bool = false
# the dodge: frames into it (-1 none) and its direction in the car's frame (x right, y forward)
var flip_f: int = -1
var flip_dir := Vector2.ZERO
var flip_world := Vector3.ZERO
# reactions: frames left of a bump's stun, of the demolition, of the landing squash
var stun_f: int = 0
var demo_f: int = 0
var land_f: int = 0
var land_speed: float = 0.0
var psy_cool: int = 0
var last_touch_f: int = -9999
var touches: int = 0
var out: bool = false            # not in this match (team size, the gym)
var brain = null
var visual: Node3D = null
var intent: Dictionary = {}
# what the car did this frame (for the pose and the tests): the answer to each key
var did: Dictionary = {}


func fwd() -> Vector3:
	return Vector3(sin(yaw), 0.0, -cos(yaw))


func right() -> Vector3:
	return Vector3(cos(yaw), 0.0, sin(yaw))


func nose() -> Vector3:
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func basis() -> Basis:
	return Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, pitch)


func speed() -> float:
	return vel.length()


func forward_speed() -> float:
	return vel.dot(fwd())


func alive() -> bool:
	return demo_f <= 0 and not out
