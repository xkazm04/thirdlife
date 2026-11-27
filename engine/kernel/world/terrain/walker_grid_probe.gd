extends SceneTree
## F1 exploration probe (scratch; not a gate case): doors and hops for the visitor.

const Space := preload("res://kernel/world/terrain/world_space.gd")
const Blocks := preload("res://kernel/world/build/blocks.gd")
const BlockMesh := preload("res://kernel/world/build/block_mesh.gd")
const O := Vector3(10.0, 0.0, 20.0)

var _frames := 0
var _keep: Array = []


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		run()
		print("PROBE DONE")
		quit(0)
	return false


func space_of(cells: Array) -> Object:
	var ws: Object = Space.new()
	ws.add_box(Transform3D(Basis(), O + Vector3(0.0, -0.5, -5.0)), Vector3(40.0, 1.0, 40.0))
	ws.tag = "home blocks"
	var store: RefCounted = Blocks.new()
	var cube := Blocks.code(Blocks.CUBE, 7)
	for c: Vector3i in cells:
		store.put(c, cube)
	var bm: RefCounted = BlockMesh.new(store, null, ws)
	bm.step(64)
	_keep.append(bm)
	ws.finish()
	return ws


## A wall 3 high across x 5..15 at cell z 17 with a hole `w` wide and `h` high at x 10.. (ceiling: a tunnel `deep`).
func door_cells(w: int, h: int, deep: int) -> Array:
	var out := []
	for z: int in range(17 - deep + 1, 18):
		for x: int in range(5, 16):
			for y: int in 3:
				if x >= 10 and x < 10 + w and y < h:
					continue
				out.append(Vector3i(x, y, z))
	return out


func step_cells(high: int, wide: int, deep: int) -> Array:
	var out := []
	for x: int in range(10 - (wide - 1) / 2, 10 + wide / 2 + 1):
		for z: int in range(17 - deep + 1, 18):
			for y: int in high:
				out.append(Vector3i(x, y, z))
	return out


func walk(ws: Object, start: Vector3, dir: Vector3, speed: float, jump_at_z: float, frames: int, top := INF) -> Dictionary:
	ws.call("place", start)
	ws.call("rest")
	var stood := -1
	var pos := start
	var high := pos.y
	var minz := pos.z
	var jumped := false
	var blocked := 0
	var last := ""
	for f: int in frames:
		var j := false
		if not jumped and is_finite(jump_at_z) and pos.z - 0.35 <= jump_at_z:
			j = true
			jumped = true
		var d: Dictionary = ws.call("drive", pos, dir * speed, j, false)
		pos = d.pos
		if stood < 0 and is_finite(top) and str(d.mode) == "ground" and pos.y > top - 0.2 and pos.z < 17.95:
			stood = f
		high = maxf(high, pos.y)
		minz = minf(minz, pos.z)
		if d.blocked:
			blocked += 1
			last = str(ws.get("last_hit"))
	return {"pos": pos, "high": high, "minz": minz, "blocked": blocked, "last": last, "stood": stood}


func run() -> void:
	# doors: 1 wide 2 high, 2 wide 2 high, tunnel 1 wide 2 high 4 deep
	for spec: Array in [[1, 2, 1], [2, 2, 1], [1, 2, 4], [3, 2, 3]]:
		var ws: Object = space_of(door_cells(spec[0], spec[1], spec[2]))
		for speed: float in [4.5, 9.0]:
			for ang: float in [0.0, 10.0, 20.0]:
				var dir := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(ang))
				var t := (O.z - 17.5) / -dir.z
				var start := Vector3(10.0 + spec[0] * 0.5 - dir.x * t, 0.0, O.z)
				var r := walk(ws, start, dir, speed, INF, 120)
				print("DOOR w%d h%d deep%d speed %.1f ang %.0f: end %s minz %.2f blocked %d %s" % [spec[0], spec[1], spec[2], speed, ang, str(r.pos), r.minz, r.blocked, r.last.left(120) if r.minz > 15 else ""])
		ws.call("free_all")
	# hop windows per jump speed: press distance (capsule front to face) 0.00..2.40 by 0.05
	for jv: float in [6.93]:
		for grid: bool in [false, true]:
			for spec: Array in [[1, 3, 6], [1, 1, 1], [2, 3, 6]]:
				var ws: Object = space_of(step_cells(spec[0], spec[1], spec[2]))
				ws.set("fits_grid", grid)
				ws.call("ensure_mover")
				for speed: float in [4.5, 9.0]:
					var bits := ""
					var lo := INF
					var hi := -INF
					var wins := 0
					var apex := 0.0
					for i: int in 49:
						var dj := 18.0 + 0.05 * i
						var r := walk(ws, Vector3(10.5, 0, O.z + 1.0), Vector3(0, 0, -1), speed, dj, 100, float(spec[0]))
						var y: bool = int(r.stood) >= 0
						bits += "Y" if y else "."
						wins += 1 if y else 0
						if y:
							lo = minf(lo, 0.05 * i)
							hi = maxf(hi, 0.05 * i)
					var r2 := walk(ws, Vector3(10.5, 0, 18.36), Vector3(0, 0, -1), speed, 99.0, 90, float(spec[0]))
					print("WIN jv %.2f grid %s h%d w%d v %.1f: %s  wins %d window %.2f..%.2f standing %s" % [jv, grid, spec[0], spec[1], speed, bits, wins, lo, hi, "Y" if r2.stood >= 0 else "n"])
				ws.call("free_all")
