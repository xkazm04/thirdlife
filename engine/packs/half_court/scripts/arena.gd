extends RefCounted
# The autumn viaduct court: scenery, onlookers, drifting leaves, dusk lamps and street sounds. Presentation only.

var t: Dictionary
var col: Dictionary
var root: Node3D
var crowd: Array = []
var leaves: Array = []
var lamps_off: Array = []
var lamps_lit: Array = []
var lamps_on := false
var cheer_at := -9999
var groan_at := -9999
var tracks := {}
var squeak_at := -9999
var headless := false

var court: Dictionary

# ctx, the court numbers (tuning "court"); nothing of the game is read here: the arena is presentation only
func setup(ctx, court_t: Dictionary) -> void:
	court = court_t
	headless = ctx.headless
	t = ctx.read_json("arena.json")
	col = t["colors"]
	root = Node3D.new()
	root.name = "Arena"
	ctx.root.add_child(root)
	var built: Dictionary = TLKit.build_layout(ctx.read_json("arena_layout.json"), root)
	_paint()
	_arches()
	_piers()
	_trees(built["nodes"])
	_piles()
	_crowd()
	_lamps()
	_leaves(ctx)

func _colour(key: String) -> Color:
	return Color.html(String(col[key]))

func _mesh(shape: StringName, dims: Variant, at: Vector3, colour: Color, parent: Node3D = null) -> Node3D:
	# scenery is only drawn: the toon mesh of a kernel body is kept, the body never enters the physics space
	var b := TLBodies.make(shape, dims, "stone", {"color": colour, "track": false, "layer": 0, "mask": 0})
	var n := Node3D.new()
	n.position = at
	for child in b.get_children():
		if child is VisualInstance3D:
			b.remove_child(child)
			n.add_child(child)
	b.free()
	(parent if parent else root).add_child(n)
	return n

func _box(size: Vector3, at: Vector3, key: String, parent: Node3D = null) -> Node3D:
	return _mesh(&"box", size, at, _colour(key), parent)

func _plate(x: float, z: float, w: float, d: float, top: float, key: String) -> void:
	_box(Vector3(w, 0.002, d), Vector3(x, top - 0.001, z), key)

func _paint() -> void:
	var p: Dictionary = t["paint"]
	var half := float(court["half_w"])
	var depth := float(court["depth"])
	_plate(0.0, 8.0, 27.0, 26.0, float(p["apron_y"]), "apron")
	_plate(0.0, depth * 0.5, half * 2.0, depth, float(p["court_y"]), "court")
	_plate(0.0, float(p["key_d"]) * 0.5, float(p["key_w"]), float(p["key_d"]), float(p["key_y"]), "key")
	for w in p["worn"]:
		_plate(w[0], w[1], w[2], w[3], float(p["worn_y"]), "key_worn" if int(w[4]) == 1 else "court_worn")

func _arches() -> void:
	var a: Dictionary = t["arches"]
	var z := float(a["z"])
	var deep := float(a["depth"])
	var r := float(a["radius"])
	var ring := float(a["ring"])
	var spring := float(a["spring_y"])
	var height := float(a["height"])
	var pier := float(a["pier_w"])
	var centres: Array = a["centres"]
	var gap := float(centres[1]) - float(centres[0])
	var edges: Array = [float(centres[0]) - gap * 0.5]
	for c in centres:
		edges.append(float(c) + gap * 0.5)
	for x in edges:
		_box(Vector3(pier, height, deep), Vector3(x, height * 0.5, z), "brick")
		_box(Vector3(pier + 0.2, 0.18, deep + 0.2), Vector3(x, spring, z), "coping")
		for course in [0.7, 1.5, 3.7, 4.9, 6.1]:
			_box(Vector3(pier + 0.02, 0.07, deep + 0.02), Vector3(x, course, z), "brick_dark")
	var n := int(a["voussoirs"])
	var steps := int(a["fill_steps"])
	for c in centres:
		for i in n:
			var ang := PI * (i + 0.5) / n
			var mid := r + ring * 0.5
			var stone := _box(Vector3(ring, PI * mid / n * 0.9, deep + 0.12), Vector3(float(c) + cos(ang) * mid, spring + sin(ang) * mid, z), "voussoir" if i % 2 == 0 else "brick_dark")
			stone.rotation.z = ang
		var width := gap - pier
		for i in steps:
			var dx := -width * 0.5 + width * (i + 0.5) / steps
			var out := r + ring * 0.7
			var low := spring + sqrt(maxf(out * out - dx * dx, 0.0))
			_box(Vector3(width / steps + 0.01, height - low, deep - 0.1), Vector3(float(c) + dx, (height + low) * 0.5, z), "brick")
	var span: float = float(edges[-1]) - float(edges[0]) + pier
	_box(Vector3(span, 0.3, deep + 0.3), Vector3(0, height + 0.15, z), "coping")
	_box(Vector3(span, 0.12, deep + 0.04), Vector3(0, 5.55, z), "brick_dark")

func _piers() -> void:
	var p: Dictionary = t["piers"]
	var s: Array = p["size"]
	var cap := float(p["cap_h"])
	for side in [-1.0, 1.0]:
		for z in p["z"]:
			var x: float = side * float(p["x"])
			_box(Vector3(s[0], s[1], s[2]), Vector3(x, float(s[1]) * 0.5, z), "brick")
			_box(Vector3(float(s[0]) + 0.15, cap, float(s[2]) + 0.15), Vector3(x, float(s[1]) + cap * 0.5, z), "coping")

func _trees(nodes: Dictionary) -> void:
	var c: Dictionary = t["crowns"]
	var keys := ["leaf_yellow", "leaf_gold", "leaf_yellow", "leaf_rust"]
	var i := 0
	for id in nodes:
		if not String(id).begins_with("tree"):
			continue
		var tree: Node3D = nodes[id]
		var h := float(tree.get_meta("tl_params", {}).get("height", 7.0))
		# the kit tree takes one autumn colour (a kernel toon material), then gets its trunk back and a fuller crown
		var tint := _mesh(&"box", Vector3.ONE, Vector3.ZERO, _colour(keys[i % keys.size()]))
		var paint: Material = (tint.get_child(0) as GeometryInstance3D).material_override
		tint.free()
		for m in tree.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = paint
		var base := tree.position
		_mesh(&"cylinder", Vector2(h * float(c["trunk_r"]), h * 0.5), base + Vector3(0, h * 0.25, 0), _colour("trunk"))
		for k in int(c["count"]):
			var ang := TAU * k / float(c["count"]) + i
			var off := Vector3(cos(ang), 0.35 * sin(ang * 2.0), sin(ang)) * h * float(c["spread"])
			_mesh(&"sphere", h * float(c["radius"]), base + Vector3(0, h * float(c["lift"]), 0) + off, _colour(keys[(i + k / 3) % keys.size()]))
		i += 1

func _piles() -> void:
	var i := 0
	for p in t["leaf_piles"]:
		var r := float(p[2])
		for k in 3:
			var n := _mesh(&"sphere", r * (1.0 - 0.22 * k), Vector3(float(p[0]) + (k - 1) * r * 0.6, 0.0, float(p[1]) + (k % 2) * r * 0.35), _colour(["leaf_yellow", "leaf_rust", "leaf_gold"][(i + k) % 3]))
			n.scale = Vector3(1.0, 0.32, 1.0)
		i += 1

func _crowd() -> void:
	var coats: Array = col["coats"]
	var i := 0
	for p in t["onlookers"]["places"]:
		var who := Node3D.new()
		who.position = Vector3(p[0], 0, p[1])
		# face the middle of the court
		who.rotation.y = atan2(-float(p[0]), 5.0 - float(p[1]))
		root.add_child(who)
		var tall := 0.92 + 0.04 * (i % 4)
		var coat := Color.html(String(coats[i % coats.size()]))
		_box(Vector3(0.34, 0.75, 0.22), Vector3(0, 0.375, 0), "legs", who)
		var chest := Node3D.new()
		chest.position = Vector3(0, 0.75, 0)
		who.add_child(chest)
		_mesh(&"box", Vector3(0.52, 0.66 * tall, 0.3), Vector3(0, 0.33 * tall, 0), coat, chest)
		_mesh(&"sphere", 0.17, Vector3(0, 0.66 * tall + 0.18, 0), _colour("skin"), chest)
		var arms: Array = []
		for side in [-1.0, 1.0]:
			var arm := Node3D.new()
			arm.position = Vector3(side * 0.33, 0.58 * tall, 0)
			chest.add_child(arm)
			_mesh(&"box", Vector3(0.12, 0.56, 0.14), Vector3(0, -0.24, 0), coat, arm)
			arms.append(arm)
		crowd.append({"who": who, "chest": chest, "arms": arms, "i": i})
		i += 1

func _lamps() -> void:
	var l: Dictionary = t["lamps"]
	var a: Dictionary = t["arches"]
	var gap := float(a["centres"][1]) - float(a["centres"][0])
	var s := float(l["size"])
	var front := float(a["z"]) + float(a["depth"]) * 0.5 + s * 0.6
	for k in 4:
		var at := Vector3(float(a["centres"][0]) - gap * 0.5 + gap * k, float(l["y"]), front)
		_box(Vector3(s * 1.4, 0.08, s * 1.4), at + Vector3(0, s * 0.55, 0), "legs")
		lamps_off.append(_box(Vector3(s, s, s), at, "lamp_off"))
		var lit := _box(Vector3(s * 1.15, s * 1.15, s * 1.15), at, "lamp_on")
		lit.visible = false
		lamps_lit.append(lit)

func _leaves(ctx) -> void:
	var l: Dictionary = t["leaves"]
	# the seeded generator is put back afterwards: scenery must not change how the match plays
	var kept: int = ctx.rng.state
	var s := float(l["size"])
	for i in mini(int(l["count"]), 40):
		var home := Vector3(ctx.rng.randf_range(-float(l["x"]), float(l["x"])), ctx.rng.randf_range(0.0, float(l["top"])), ctx.rng.randf_range(float(l["z"][0]), float(l["z"][1])))
		var phase: float = ctx.rng.randf_range(0.0, TAU)
		var n := _box(Vector3(s, 0.012, s * 0.7), home, ["leaf_yellow", "leaf_gold", "leaf_rust"][i % 3])
		leaves.append({"node": n, "home": home, "phase": phase})
	ctx.rng.state = kept

func tick(frame: int, seconds: float, bodies: Array) -> void:
	if not lamps_on and seconds >= float(t["lamps"]["on_s"]):
		_light(true)
		TLAudio.play("beep", Vector3(0, 3.3, -2.5), float(t["lamps"]["cue_db"]))
	elif lamps_on and seconds < float(t["lamps"]["on_s"]):
		_light(false)
	_squeaks(frame, bodies)
	if not headless:
		_drift(frame)
		_react(frame)

func _light(on: bool) -> void:
	lamps_on = on
	for n in lamps_off:
		n.visible = not on
	for n in lamps_lit:
		n.visible = on

# bodies: [[id, Vector3]] (where each player stands now)
func _squeaks(frame: int, bodies: Array) -> void:
	var s: Dictionary = t["audio"]
	var back := int(s["squeak_back_f"])
	if frame % back != 0:
		return
	for b in bodies:
		var id: String = b[0]
		var now: Vector3 = b[1]
		var last: Dictionary = tracks.get(id, {"at": now, "move": Vector3.ZERO})
		var move: Vector3 = Vector3(now.x - last["at"].x, 0, now.z - last["at"].z) * (60.0 / back)
		var was: Vector3 = last["move"]
		var fast := float(s["squeak_speed"])
		if move.length() > fast and was.length() > fast and frame - squeak_at >= int(s["squeak_gap_f"]):
			if move.angle_to(was) > deg_to_rad(float(s["squeak_deg"])):
				squeak_at = frame
				TLAudio.play("skate", now, float(s["squeak_db"]))
		tracks[id] = {"at": now, "move": move}

func _drift(frame: int) -> void:
	var l: Dictionary = t["leaves"]
	var time := frame / 60.0
	var top := float(l["top"])
	var half := float(l["x"])
	for leaf in leaves:
		var home: Vector3 = leaf["home"]
		var ph: float = leaf["phase"]
		var n: Node3D = leaf["node"]
		var y := fposmod(home.y - time * float(l["fall"]), top)
		var x := fposmod(home.x + time * float(l["drift"]) + half, half * 2.0) - half
		n.position = Vector3(x + sin(time * 1.3 + ph) * float(l["sway"]), y + 0.05, home.z + cos(time * 0.9 + ph) * float(l["sway"]))
		n.rotation = Vector3(sin(time * 2.1 + ph) * 0.9, time + ph, cos(time * 1.7 + ph) * 0.7)

func _react(frame: int) -> void:
	var o: Dictionary = t["onlookers"]
	var cheering := frame - cheer_at < int(o["cheer_f"])
	var groaning := not cheering and frame - groan_at < int(o["groan_f"])
	for p in crowd:
		var i: int = p["i"]
		var who: Node3D = p["who"]
		# a few frames of spread, so the street does not move as one figure
		var f := maxi(frame - cheer_at - i % 5 * 2, 0)
		var hop := absf(sin(PI * f / float(o["hop_f"]))) * float(o["hop"]) if cheering else 0.0
		who.position.y = hop
		(p["chest"] as Node3D).rotation.x = -float(o["lean"]) if groaning else 0.0
		(p["chest"] as Node3D).rotation.z = sin(frame * 0.03 + i) * float(o["sway"])
		for k in 2:
			var arm: Node3D = p["arms"][k]
			arm.rotation.z = (-1.0 if k == 0 else 1.0) * (2.7 if cheering else (0.35 if groaning else 0.08))

# the crowd answers the game's moments: a block, a slam, a steal lift it; a rim-out groans
func on_event(ev: Dictionary, at: Vector3) -> void:
	var kind: String = ev["kind"]
	var frame: int = ev["frame"]
	if kind in ["block", "dunk", "steal", "shove"] or (kind == "make" and int(ev["data"].get("pts", 1)) == 2):
		cheer_at = frame
		if kind in ["block", "dunk"]:
			TLAudio.play("cheer", Vector3(0, 1.5, -1.5), float(t["audio"]["cheer_db"]))
		if kind == "shove":
			var b: Dictionary = t["burst"]
			TLVfx.burst("debris", at + Vector3(0, float(b["y"]), 0), root, {"color": _colour("leaf_yellow"), "scale": float(b["scale"])})
	elif kind == "miss":
		groan_at = frame
	elif kind == "match_start":
		tracks.clear()
		cheer_at = -9999
		groan_at = -9999
		squeak_at = -9999

func state() -> Dictionary:
	return {"lamps_on": lamps_on}
