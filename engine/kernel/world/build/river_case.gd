extends SceneTree
## Toybox B5 (14 Dec 2026): the headless case of selftest 807 (engine/tools/selftest.d/807-home-river.sh): the river
## carries (loose/loose_water.gd on the loose pool) in the landscape of boot/village.json (the Home grown, build mode
## mounted). A crate and a ball are put on dry ground near the water as pieces, then dropped in (their bodies set over
## the water, as a throw would). Prints `HOME river.<case> ok|fail <detail>`, `HOME river ok` (or fail), `HOME DONE`.
##   float   a 1 m crate dropped in the village river splashes, floats 30-70 % under, and has drifted downstream
##   same    the same drop again (the crate home first): the same place after the same frames, to the bit
##   pond    a ball dropped in the middle of a village pond rides the surface (a light ball: barely under) within 1 m
##   dry     the ball on dry ground feels no water: no force, never wet
##   ball    that ball dropped in the river beside the crate's line goes with it: a light ball, barely under, carried
##           downstream (the drag's least share while wet)

const CaseUtil := preload("res://kernel/world/build/case_util.gd")

var ok_all := true
var node: Node3D
var b: RefCounted
var bm: Node
var lp: RefCounted
var t := 0


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME river.%s %s %s" % [n, "ok" if ok else "fail", detail])


func frames(n: int) -> void:
	for i: int in n:
		await physics_frame
		t += 1


func run() -> void:
	TLStyle.set_headless(false)
	node = CaseUtil.landscape(root, CaseUtil.walk())
	b = node.get_meta(&"tl_build")
	bm = node.get_meta(&"tl_build_mode")
	bm.set("feet_at", func() -> Vector3: return Vector3(0, -500, 0))     # nobody near: no kicks
	lp = (bm.get("toybox") as RefCounted).get("loose")
	var valley: Object = (b.call("layer", "land") as RefCounted).call("ground").get("valley")
	var vt: Object = valley.get("village")
	var rv: Dictionary = vt.get("river")
	var pts: PackedVector2Array = rv.pts
	var i := pts.size() / 2
	var at := pts[i]
	var down := (pts[i + 1] - pts[i - 1]).normalized()
	var pond: Dictionary = (vt.get("ponds") as Array)[(vt.get("ponds") as Array).size() - 1]
	var crate := put_near(at, "crate", {}, 40.0)
	var ball := put_near(pond.c, "ball", {"radius": 0.3}, 60.0)
	var dry := put_near(at + Vector2(-down.y, down.x) * 30.0, "ball", {"radius": 0.3}, 40.0)
	await frames(40)
	var ok_put: bool = crate != Vector3i.MAX and ball != Vector3i.MAX and dry != Vector3i.MAX and (lp.get("things") as Dictionary).size() >= 3
	if not ok_put:
		say("float", false, "could not put the crate and balls near the water: crate %s ball %s dry %s, %d things" % [crate, ball, dry, (lp.get("things") as Dictionary).size()])
		_end()
		return
	var water: RefCounted = lp.get("_water")
	var lvl: float = water.call("level_at", at.x, at.y)
	var r1: Dictionary = await drop(crate, Vector3(at.x, lvl + 1.2, at.y), 300)
	var t0: Dictionary = lp.call("at", crate)
	var drift := Vector2(r1.c.x - at.x, r1.c.z - at.y).dot(down)
	var share := float(r1.share)
	say("float", int(r1.splashes) >= 1 and share >= 0.3 and share <= 0.7 and drift > 1.0,
		"the river at %s (level %.2f m, flowing %s): the crate (%.0f kg) splashed %d, floats %.0f %% under, drifted %.1f m downstream in 300 frames" % [
		str(at), lvl, str(down), float(t0.mass), int(r1.splashes), share * 100.0, drift])
	lp.call("home_one", crate)
	await frames(2)
	var r2: Dictionary = await drop(crate, Vector3(at.x, lvl + 1.2, at.y), 300)
	say("same", r1.xf == r2.xf, "after the same drop: %s and %s" % [str((r1.xf as Transform3D).origin), str((r2.xf as Transform3D).origin)])
	var plvl: float = water.call("level_at", pond.c.x, pond.c.y)
	var rp: Dictionary = await drop(ball, Vector3(pond.c.x, plvl + 0.8, pond.c.y), 300)
	var moved := Vector2(rp.c.x - pond.c.x, rp.c.z - pond.c.y).length()
	say("pond", float(rp.share) > 0.0 and float(rp.share) < 0.5 and absf(float(rp.c.y) - plvl) < 0.35 and moved < 1.0,
		"the pond at %s (level %.2f m): the ball (0.45 kg, r 0.3 m: it should float about 0.4 %% under) rides the surface %.1f %% under, its centre %.2f m from the level, %.2f m from where it fell" % [
		str(pond.c), plvl, float(rp.share) * 100.0, float(rp.c.y) - plvl, moved])
	var td: Dictionary = lp.call("at", dry)
	var cd: Vector3 = lp.call("centre_of", dry)
	var f: Dictionary = water.call("force", cd, float(td.half_h), float(td.mass), float(td.volume), Vector3.ZERO, 0.0)
	say("dry", float(f.share) == 0.0 and (f.force as Vector3) == Vector3.ZERO and float(td.wet) == 0.0,
		"the ball on the bank at %s: water level there %s, force %s, wet %.2f" % [str(cd), str(water.call("level_at", cd.x, cd.z)), str(f.force), float(td.wet)])
	var bx := at + Vector2(-down.y, down.x) * 1.0
	var rb: Dictionary = await drop(dry, Vector3(bx.x, lvl + 0.8, bx.y), 300)
	var drift_b := Vector2(rb.c.x - bx.x, rb.c.z - bx.y).dot(down)
	say("ball", float(rb.share) > 0.0 and drift_b > 1.0,
		"the ball dropped in the river at %s: %.1f %% under, carried %.1f m downstream in 300 frames" % [str(bx), float(rb.share) * 100.0, drift_b])
	_end()


func _end() -> void:
	print("HOME river %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


## Puts `part` on the first cell within `reach` m of `c` (rings out) that takes it; its anchor, or Vector3i.MAX.
func put_near(c: Vector2, part: String, params: Dictionary, reach: float) -> Vector3i:
	var land: RefCounted = b.call("layer", "land")
	for ring: int in range(0, int(reach), 3):
		var n := maxi(1, ring * 2)
		for k: int in n:
			var a := TAU * float(k) / float(n)
			var x := floori(c.x + cos(a) * ring)
			var z := floori(c.y + sin(a) * ring)
			var gy: float = land.call("height_at", x + 0.5, z + 0.5)
			if is_nan(gy):
				continue
			var cell := Vector3i(x, floori(gy + 0.01), z)
			var lvl: float = lp.get("_water").call("level_at", x + 0.5, z + 0.5) if lp.get("_water") != null else -INF
			if lvl > gy - 0.2:
				continue                                   # under water: the bank only
			var op := {"op": "put", "at": [cell.x, cell.y, cell.z], "part": part, "rot": 0, "seed": 1}
			if not params.is_empty():
				op["params"] = params
			var r: Dictionary = b.call("apply", [op])
			if bool(r.ok):
				return cell
	return Vector3i.MAX


## The thing at `a` dropped (its centre) at `c`, awake, still; after `n` frames: {"c", "xf", "share", "splashes"}
## (share: the mean share under water over the last 60 frames).
func drop(a: Vector3i, c: Vector3, n: int) -> Dictionary:
	var th: Dictionary = lp.call("at", a)
	var xf := Transform3D(Basis.IDENTITY, c - (th.local as Transform3D).origin)
	PhysicsServer3D.body_set_state(th.body, PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
	PhysicsServer3D.body_set_state(th.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3(0, -3.0, 0))
	PhysicsServer3D.body_set_state(th.body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
	PhysicsServer3D.body_set_state(th.body, PhysicsServer3D.BODY_STATE_SLEEPING, false)
	var s0 := int((lp.get("stats") as Dictionary).splashes)
	var sum := 0.0
	for i: int in n:
		await frames(1)
		if i >= n - 60:
			sum += float(th.wet)
	var now: Transform3D = PhysicsServer3D.body_get_state(th.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
	return {"c": now * (th.local as Transform3D).origin, "xf": now, "share": sum / 60.0,
		"splashes": int((lp.get("stats") as Dictionary).splashes) - s0}
