extends RefCounted
## Toybox A1 + B1 (14 Dec 2026, "Toys that roll" fused with "Loose things"): the kinds of piece that are loose things.
## A loose thing is a piece of one of these kit parts, put with the ordinary `put` op (contracts/BUILD.md "Loose things"):
## saved like every piece, it moves in a visit as a body of the visitor's space (build/loose/loose.gd) and goes back to
## its saved pose at every visit, run, build mode, R and `reset`. Without the pool (a case with the build alone) it is
## drawn and collided as a static piece, as before. Data only.
##   shape     the body's shape from the part's prototype: "sphere" (its bounds' width), "box" (its bounds), "hull" (the
##             convex hull of its meshes)
##   mass      kg ("mass_m3": kg per cubic metre of its bounds, for a part whose size is a knob)
##   bounce, friction, lin_damp, ang_damp   the body's own (Jolt, the visitor's space)
##   kick      the walker's horizontal speed times this is the speed a kick gives it; `lift` that times up
##   knock     the cue its hits sound (kernel/data/sounds.json)

const KINDS := {
	"ball": {"shape": "sphere", "mass": 0.45, "bounce": 0.72, "friction": 0.55, "lin_damp": 0.12, "ang_damp": 0.35,
		"kick": 1.7, "lift": 0.28, "knock": "hit_rubber"},
	"cone": {"shape": "hull", "mass": 1.2, "bounce": 0.25, "friction": 0.7, "lin_damp": 0.3, "ang_damp": 0.8,
		"kick": 1.05, "lift": 0.12, "knock": "hit_plastic"},
	"crate": {"shape": "box", "mass_m3": 450.0, "bounce": 0.08, "friction": 0.85, "lin_damp": 0.4, "ang_damp": 1.0,
		"kick": 0.6, "lift": 0.0, "knock": "hit_wood"},
}


static func is_loose(part: String) -> bool:
	return KINDS.has(part)


## The kinds' names, sorted (what a rule's `kind` may name).
static func names() -> Array:
	var out: Array = KINDS.keys()
	out.sort()
	return out


## The body's mass in kg for a part whose prototype bounds are `aabb`.
static func mass_of(part: String, aabb: AABB) -> float:
	var k: Dictionary = KINDS[part]
	if k.has("mass"):
		return float(k.mass)
	return maxf(0.5, float(k.mass_m3) * aabb.size.x * aabb.size.y * aabb.size.z)
