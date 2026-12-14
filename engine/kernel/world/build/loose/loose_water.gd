extends RefCounted
## Toybox B5 (14 Dec 2026, B/1 #5 "The river carries"): what water does to a loose thing (loose.gd asks once per physics
## frame for each thing not held). A pure force from the thing's pose and the water there:
##   level     the water's surface at (x, z): the village's river and ponds (terrain/village_terrain.gd), else the
##             valley's river (home/valley.gd `water`), and the player's own ponds (the water layer's 3 m cells, cm)
##   buoyancy  RHO * G * volume * the share of its height under the surface, up (a thing lighter than water floats
##             part under: the share where buoyancy meets its weight)
##   drag      toward the water's velocity, by the share under: DRAG per second sideways, BOB per second up and down
##   flow      the village river runs from its first point to its last (downhill), FLOW_MPS along its course where it is
##             within its half width; the valley's river runs downhill along z; ponds are still
## A thing entering water at speed splashes (`hit_water` through the Home's voice). Never a pack's space, never a hash.

const RHO := 1000.0
const G := 9.8
const DRAG := 2.2
const BOB := 3.0
const FLOW_MPS := 0.9
const SPLASH_MPS := 1.5

var build: RefCounted = null             # home_build.gd
var _valley: Object = null
var _looked := false


func _init(b: RefCounted) -> void:
	build = b


## The water's surface at (x, z) in metres, or -INF where there is none.
func level_at(x: float, z: float) -> float:
	var lvl := -INF
	var v := valley()
	if v != null:
		var w: Variant = v.call("water", x, z)
		if w != null:
			lvl = float(w)
	var wl: RefCounted = build.call("layer", "water") if build != null else null
	var st: RefCounted = wl.get("store") if wl != null else null
	var c := Vector2i(floori(x / 3.0), floori(z / 3.0))
	if st != null and bool(st.call("has", c)):
		lvl = maxf(lvl, int(st.call("level", c)) / 100.0)
	return lvl


## The water's velocity at (x, z) (m/s, level): the river's flow, zero in still water.
func flow_at(x: float, z: float) -> Vector3:
	var v := valley()
	if v == null:
		return Vector3.ZERO
	var vt: Variant = v.get("village")
	if vt is Object and vt != null and bool((vt as Object).call("inside", x, z)):
		var rv: Dictionary = (vt as Object).get("river")
		if rv.is_empty() or float((vt as Object).call("river_dist", x, z)) > float(rv.half):
			return Vector3.ZERO
		var pts: PackedVector2Array = rv.pts
		var best := 0
		var p := Vector2(x, z)
		for i: int in pts.size():
			if pts[i].distance_squared_to(p) < pts[best].distance_squared_to(p):
				best = i
		var a := pts[maxi(best - 1, 0)]
		var b := pts[mini(best + 1, pts.size() - 1)]
		var d := (b - a).normalized()
		return Vector3(d.x, 0.0, d.y) * FLOW_MPS
	if absf(x - float(v.call("river_x", z))) < float(v.call("river_width", z)):
		var down := signf(float(v.call("level", z - 4.0)) - float(v.call("level", z + 4.0)))
		return Vector3(0.0, 0.0, down) * FLOW_MPS
	return Vector3.ZERO


## The force on a thing of `mass` kg and `volume` m3 whose centre is `c`, half as tall as `half_h`, moving at `vel`:
## {"force": Vector3, "share": the share of it under water (0: dry), "splash": it just went in fast}.
func force(c: Vector3, half_h: float, mass: float, volume: float, vel: Vector3, was_share: float) -> Dictionary:
	var lvl := level_at(c.x, c.z)
	if lvl == -INF:
		return {"force": Vector3.ZERO, "share": 0.0, "splash": false}
	var share := clampf((lvl - (c.y - half_h)) / maxf(2.0 * half_h, 0.01), 0.0, 1.0)
	if share <= 0.0:
		return {"force": Vector3.ZERO, "share": 0.0, "splash": false}
	var flow := flow_at(c.x, c.z)
	var f := Vector3.UP * RHO * G * volume * share
	var rel := flow - vel
	f += Vector3(rel.x, 0.0, rel.z) * mass * DRAG * share
	f += Vector3(0.0, -vel.y, 0.0) * mass * BOB * share
	return {"force": f, "share": share, "splash": was_share <= 0.0 and vel.y < -SPLASH_MPS}


func valley() -> Object:
	if _looked:
		return _valley
	_looked = true
	var l: RefCounted = build.call("layer", "land") if build != null else null
	if l != null and l.has_method("ground"):
		var g: Variant = l.call("ground")
		if g is Object and g != null and (g as Object).get("valley") != null:
			_valley = (g as Object).get("valley")
	return _valley
