extends SceneTree
## Lane F1 (day shift 27 Nov 2026): the visitor's body fits the Home's grid (walker_grid.gd; selftest blocks 795 door,
## 796 hop). Headless, ticks only, every course in a world space of its own (world_space.gd) on flat ground (y 0), the
## walker driven one `drive` per frame toward -z (the visitor: `fits_grid` on, as world_space.gd sets it). The courses
## are Home blocks (blocks.gd through block_mesh.gd, collided as drawn) unless said. Run with `-- door` or `-- hop`;
## prints `BODYGRID <case> ok|fail <detail>` per case, then `BODYGRID ok` (or `fail`) and `BODYGRID DONE`.
## door (795)
##   doors    openings 2 cells high in a wall 3 high (1 and 2 wide, 1 deep; 1 wide 4 deep: a tunnel), walked at 4.5 and
##            run at 9 m/s at 0, 10 and 20 degrees to the wall's normal: every walk ends 2 m past the wall's back
##   stairdoor a 2-high doorway at the top of four 0.25 m risers: walked and run through
##   low      the same walls with openings of 1 cell, of 1.5 m (a flipped slab under the lintel) and boxes leaving 1.78 m
##            clear: never through (he is 1.8 m); 1.85 m of boxes: through
##   wall     a wall 3 high with no opening, at 0 and 20 degrees, walked and run: the SHA-1 of the per-frame feet equals
##            the one with `fits_grid` off (against a wall nothing changes)
##   packs    the door and the stair door walked by world_body.gd with its defaults (a pack's TLBiped): the SHA-1 of the
##            per-frame feet equals PACK_SHA, measured with world_body.gd as it was before this lane (main 92fbd458)
## hop (796)
##   row      one block up (3 wide): a walking jump pressed 0.2, 0.4 .. 2.0 m before the face (the capsule's front)
##            stands on it 10 of 10; a running one 10 of 10; a standing one (against the face, W held) too
##   pillar   one block up, 1 x 1 (Tower climb's first pillar): the same (a running jump that clears it counts)
##   two      two blocks up: a walking, running or standing jump never stands on it (presses 0.2 .. 2.0 m)
##   slab     a slab on a block (1.5 m): the same
##   pop      the largest one-frame rise of the feet in the row's walking hops: at most POP_MAX
##   other    a 1 m box that is not a Home block (tagged "rock"): every walking jump's feet SHA-1 equals the one with
##            `fits_grid` off (the hop only steps onto the Home's blocks)

const Space := preload("res://kernel/world/terrain/world_space.gd")
const Mover := preload("res://kernel/world/terrain/world_body.gd")
const Blocks := preload("res://kernel/world/build/blocks.gd")
const BlockMesh := preload("res://kernel/world/build/block_mesh.gd")
const O := Vector3(10.0, 0.0, 20.0)
const FACE := 18.0                       # every course's front face (z): its cells start at z 17
const POP_MAX := 0.45                    # m: a hop's largest one-frame rise of the feet
## world_body.gd before this lane (main 92fbd458, 30 Nov), driven as a pack's TLBiped: 180 frames at 4.5 m/s, straight
const PACK_SHA := {"door": "1210d9df0751dc0d764a1c46c256d2e4bbbc1d72", "stairdoor": "e7979aa956863e90559ec2f61d4370bf50d952d3"}

var ok_all := true
var _frames := 0
var _keep: Array = []


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var what := OS.get_cmdline_user_args()
		if what.has("door") or what.is_empty():
			door()
		if what.has("door") or what.has("packs") or what.is_empty():
			packs()
		if what.has("hop") or what.is_empty():
			hop()
		print("BODYGRID %s" % ("ok" if ok_all else "fail"))
		print("BODYGRID DONE")
		quit(0 if ok_all else 1)
	return false


func say(name: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("BODYGRID %s %s %s" % [name, "ok" if ok else "fail", detail])


## A world space: the ground, then Home blocks `cells` ({Vector3i: code}) and boxes `boxes` ([[centre, size, tag]]).
func space_of(cells: Dictionary, boxes: Array = []) -> Object:
	var ws: Object = Space.new()
	ws.add_box(Transform3D(Basis(), O + Vector3(0.0, -0.5, -5.0)), Vector3(40.0, 1.0, 40.0))
	for b: Array in boxes:
		ws.tag = b[2]
		ws.add_box(Transform3D(Basis(), b[0]), b[1])
	ws.tag = "home blocks"
	if not cells.is_empty():
		var store: RefCounted = Blocks.new()
		for c: Vector3i in cells:
			store.put(c, cells[c])
		var bm: RefCounted = BlockMesh.new(store, null, ws)
		bm.step(64)
		_keep.append(bm)
	ws.finish()
	return ws


func cube() -> int:
	return Blocks.code(Blocks.CUBE, 7)


## A wall 3 high across x 5..15, `deep` cells from z 17 back, with a hole `w` wide and `h` cells high at x 10.
## `lintel`: a block code put in the hole's top cell (a flipped slab makes it 0.5 m lower).
func wall(w: int, h: int, deep: int, lintel := 0, floor_y := 0) -> Dictionary:
	var out := {}
	for z: int in range(17 - deep + 1, 18):
		for x: int in range(5, 16):
			for y: int in 3:
				var hole := x >= 10 and x < 10 + w and y < h
				if not hole:
					out[Vector3i(x, y + floor_y, z)] = cube()
				elif lintel != 0 and y == h - 1:
					out[Vector3i(x, y + floor_y, z)] = lintel
	return out


## One walker from `start` along `dir` at `speed` for `frames` frames; `jump_z`: the jump is pressed on the first frame
## the capsule's front (z - radius) is at or past it (INF: never; the walk's direction is -z). `top`: a course's top y
## ("stood": the first frame grounded within 0.2 m under it, on the course: z < FACE - 0.05). `mover`: a pack's
## walker (world_body.gd, no flags) instead of the visitor. `past_z`: "past" is the first frame the feet are under it.
func walk(ws: Object, start: Vector3, dir: Vector3, speed: float, frames: int, jump_z := INF, top := INF, mover: RefCounted = null, past_z := -INF) -> Dictionary:
	ws.call("place", start)
	if mover == null:
		ws.call("rest")
	var pos := start
	var trace := PackedVector3Array()
	var out := {"stood": -1, "past": -1, "minz": pos.z, "high": pos.y, "pop": 0.0, "blocked": 0}
	var jumped := false
	for f: int in frames:
		var j := false
		if not jumped and pos.z - Space.RADIUS <= jump_z:
			j = true
			jumped = true
		var d: Dictionary
		if mover != null:
			d = mover.drive(pos, dir * speed, j, false)
			ws.call("place", d.pos)
		else:
			d = ws.call("drive", pos, dir * speed, j, false)
		var np: Vector3 = d.pos
		out.pop = maxf(out.pop, np.y - pos.y)
		pos = np
		trace.append(pos)
		if int(out.stood) < 0 and is_finite(top) and str(d.mode) == "ground" and pos.y > top - 0.2 and pos.z < FACE - 0.05:
			out.stood = f
		if int(out.past) < 0 and pos.z < past_z:
			out.past = f
		out.minz = minf(out.minz, pos.z)
		out.high = maxf(out.high, pos.y)
		out.blocked += 1 if d.blocked else 0
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA1)
	sha.update(trace.to_byte_array())
	out.sha = sha.finish().hex_encode()
	out.pos = pos
	return out


## The start for a walk along `dir` (degrees off -z) that crosses x `cx` at z 17.5, from z O.z.
func aimed(cx: float, deg: float) -> Array:
	var dir := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(deg))
	var t := (O.z - 17.5) / -dir.z
	return [Vector3(cx - dir.x * t, 0.0, O.z), dir]


# --------------------------------------------------------------------------------------------------------------- door
func door() -> void:
	var parts := []
	var through := 0
	var walks := 0
	var slowest := 0
	for spec: Array in [[1, 1], [2, 1], [1, 4]]:
		var ws: Object = space_of(wall(spec[0], 2, spec[1]))
		for speed: float in [4.5, 9.0]:
			for deg: float in [0.0, 10.0, 20.0]:
				var a := aimed(10.0 + spec[0] * 0.5, deg)
				var r := walk(ws, a[0], a[1], speed, 150, INF, INF, null, 18.0 - spec[1] - 2.0)
				walks += 1
				var past: bool = float(r.minz) < 18.0 - spec[1] - 2.0
				through += 1 if past else 0
				if past:
					slowest = maxi(slowest, int(r.past))
				if not past:
					parts.append("w%d d%d %.1f m/s %d deg stopped at z %.2f" % [spec[0], spec[1], speed, deg, r.minz])
		ws.call("free_all")
	say("doors", through == walks, "%d of %d walks through (1 and 2 wide, 1 deep; 1 wide 4 deep; 4.5 and 9 m/s; 0, 10, 20 deg), the slowest past the wall's back at frame %d of 150%s" % [through, walks, slowest, "; " + "; ".join(parts) if not parts.is_empty() else ""])
	# a 2-high doorway at the top of four 0.25 m risers (boxes tagged as Home blocks: real risers)
	var sd := stair_door()
	var sparts := []
	var sok := true
	for speed: float in [4.5, 9.0]:
		var r := walk(sd, Vector3(10.5, 0, O.z), Vector3(0, 0, -1), speed, 200)
		var past: bool = float(r.minz) < 13.0
		sok = sok and past
		sparts.append("%.1f m/s: z %.2f, feet %.2f" % [speed, r.minz, (r.pos as Vector3).y])
	sd.call("free_all")
	say("stairdoor", sok, "; ".join(sparts))
	# openings he must not pass
	var lparts := []
	var lok := true
	var lows := {"1 cell": space_of(wall(1, 1, 1)), "1.5 m": space_of(wall(1, 2, 1, Blocks.code(Blocks.SLAB, 7, 0, true))),
		"1.78 m boxes": box_door(1.78), "1.85 m boxes": box_door(1.85)}
	for k: String in lows:
		for speed: float in [4.5, 9.0]:
			var r := walk(lows[k], Vector3(10.5, 0, O.z), Vector3(0, 0, -1), speed, 150)
			var past: bool = float(r.minz) < 15.0
			var want := k == "1.85 m boxes"
			lok = lok and past == want
			lparts.append("%s %.1f: %s (z %.2f)" % [k, speed, "through" if past else "stopped", r.minz])
		lows[k].call("free_all")
	say("low", lok, "; ".join(lparts))
	# a wall: nothing changes
	var wparts := []
	var wok := true
	var ww: Object = space_of(wall(0, 0, 1))
	for speed: float in [4.5, 9.0]:
		for deg: float in [0.0, 20.0]:
			var a := aimed(10.5, deg)
			var on := walk(ww, a[0], a[1], speed, 120)
			ww.call("ensure_mover").set("fits_grid", false)
			var off := walk(ww, a[0], a[1], speed, 120)
			ww.call("ensure_mover").set("fits_grid", true)
			wok = wok and on.sha == off.sha and float(on.minz) > 18.0
			wparts.append("%.1f %d deg: %s" % [speed, deg, "same" if on.sha == off.sha else "DIFFERS"])
	ww.call("free_all")
	say("wall", wok, "; ".join(wparts))


## A pack's walker (world_body.gd with its defaults) through the door and the stair door: its feet as before this lane.
func packs() -> void:
	var pparts := []
	var pok := true
	for k: String in ["door", "stairdoor"]:
		var ps: Object = space_of(wall(1, 2, 1)) if k == "door" else stair_door()
		var r := walk(ps, Vector3(10.5, 0, O.z), Vector3(0, 0, -1), 4.5, 180, INF, INF, Mover.new(ps))
		var want: String = PACK_SHA[k]
		pok = pok and r.sha == want
		pparts.append("%s: sha %s (%s), stopped at z %.2f" % [k, r.sha, "as before" if r.sha == want else "before " + want.left(12), r.minz])
		ps.call("free_all")
	say("packs", pok, "; ".join(pparts))


## Four 0.25 m risers from z 17.5 to a 1 m platform (boxes tagged "home blocks"), a wall 3 high on it at z 15..16 (its
## face over the last riser) with a hole 1 wide and 2 high at x 10.
func stair_door() -> Object:
	var boxes := []
	for i: int in 4:
		var front := FACE - 0.5 - 0.5 * i
		boxes.append([Vector3(O.x, 0.25 * i + 0.125, (front + 2.0) * 0.5), Vector3(10.0, 0.25, front - 2.0), "home blocks"])
	var cells := {}
	for x: int in range(5, 16):
		for y: int in 3:
			if x == 10 and y < 2:
				continue
			cells[Vector3i(x, y + 1, 15)] = cube()
	return space_of(cells, boxes)


## A doorway of boxes (not Home blocks): 1 m wide, `clear` m high, in a 3 m wall at z 17..18.
func box_door(clear: float) -> Object:
	return space_of({}, [[Vector3(7.5, 1.5, 17.5), Vector3(5.0, 3.0, 1.0), "wall"], [Vector3(13.5, 1.5, 17.5), Vector3(5.0, 3.0, 1.0), "wall"],
		[Vector3(10.5, clear + (3.0 - clear) * 0.5, 17.5), Vector3(1.0, 3.0 - clear, 1.0), "wall"]])


# ---------------------------------------------------------------------------------------------------------------- hop
func hop() -> void:
	var pop := 0.0
	for spec: Array in [["row", 1, 3, 6, 1.0], ["pillar", 1, 1, 1, 1.0], ["two", 2, 3, 6, 2.0], ["slab", 1, 3, 6, 1.5]]:
		var cells := {}
		for x: int in range(10 - (spec[2] - 1) / 2, 10 + spec[2] / 2 + 1):
			for z: int in range(17 - spec[3] + 1, 18):
				for y: int in spec[1]:
					cells[Vector3i(x, y, z)] = cube()
				if spec[0] == "slab":
					cells[Vector3i(x, 1, z)] = Blocks.code(Blocks.SLAB, 7)
		var ws: Object = space_of(cells)
		var top: float = spec[4]
		var want: bool = top < 1.01
		var parts := []
		var ok := true
		for speed: float in [4.5, 9.0]:
			var wins := 0
			var bits := ""
			var fr := []
			for i: int in 10:
				var r := walk(ws, Vector3(10.5, 0, O.z + 1.0), Vector3(0, 0, -1), speed, 100, FACE + 0.2 * (i + 1), top)
				var on: bool = int(r.stood) >= 0 or (spec[0] == "pillar" and speed > 5.0 and float(r.minz) < 16.0 and float(r.high) > 0.99)
				wins += 1 if on else 0
				bits += "Y" if on else "."
				if int(r.stood) >= 0:
					fr.append(int(r.stood))
				if spec[0] == "row" and speed < 5.0:
					pop = maxf(pop, r.pop)
			var st := walk(ws, Vector3(10.5, 0, FACE + Space.RADIUS + 0.01), Vector3(0, 0, -1), speed, 100, 99.0, top)
			var st_on: bool = int(st.stood) >= 0
			ok = ok and (wins == 10 and st_on if want else wins == 0 and not st_on)
			var on_at := "on top at frame %d..%d" % [fr.min(), fr.max()] if not fr.is_empty() else "never on top"
			parts.append("%s %.1f: %d of 10 (%s, %s), standing %s" % ["walk" if speed < 5.0 else "run", speed, wins, bits, on_at, "on" if st_on else "not on"])
		ws.call("free_all")
		say(spec[0], ok, "; ".join(parts))
	say("pop", pop <= POP_MAX, "largest one-frame rise of the feet in the walking hops %.3f m (at most %.2f)" % [pop, POP_MAX])
	# a 1 m box that is not a Home block
	var ws2: Object = space_of({}, [[Vector3(10.5, 0.5, 15.0), Vector3(3.0, 1.0, 6.0), "rock"]])
	var same := 0
	for i: int in 10:
		var on := walk(ws2, Vector3(10.5, 0, O.z + 1.0), Vector3(0, 0, -1), 4.5, 100, FACE + 0.2 * (i + 1))
		ws2.call("ensure_mover").set("fits_grid", false)
		var off := walk(ws2, Vector3(10.5, 0, O.z + 1.0), Vector3(0, 0, -1), 4.5, 100, FACE + 0.2 * (i + 1))
		ws2.call("ensure_mover").set("fits_grid", true)
		same += 1 if on.sha == off.sha else 0
	ws2.call("free_all")
	say("other", same == 10, "%d of 10 walking jumps at a 1 m rock walk as without the hop" % same)
