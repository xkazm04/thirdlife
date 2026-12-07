class_name TLKitVenue
extends RefCounted
## The venue kit (WP-02-05, night of 5 Dec 2026): what every team venue needs, once, in the house look, so no pack paints
## its own lines or seats its own crowd. Paint helpers draw into a TLMesh the caller owns (palette keys only); the parts
## `crowd`, `awning` and `bunting` are TLKit parts (TLKit.build) whose geometry is made here.
##
##   var mk := TLMesh.new()
##   TLKitVenue.rect(mk, Vector2(-20, -10), Vector2(20, 10), "grass_dark")      # zones at ZONE_Y
##   TLKitVenue.line(mk, Vector2(0, -10), Vector2(0, 10), 0.12, "line_white")   # lines at LINE_Y
##   TLKitVenue.arc(mk, Vector2.ZERO, 9.15, 0.12, 0.0, TAU, "line_white")
##   parent.add_child(mk.instance("Paint"))
##   var crowd := TLKit.build("crowd", {"length": 40, "rows": 8})   # at its stands' position and yaw: it sits on the seats
##   TLKitVenue.cheer(crowd, 1.0, frame)                             # drawing only; amount 0 seats everyone
##
## Two fixed paint layers and no other: zones (rect, stripes, disc) at ZONE_Y, lines (line, arc) over them at LINE_Y.
## The crowd is six MultiMeshInstance3D children Coat0..Coat5 (one per coat key) of one seated figure of 36 triangles;
## no body. References nothing outside the kit and the style.

const ZONE_Y: float = 0.003
const LINE_Y: float = 0.006
const ARC_STEP: float = 0.35        # one arc segment per this much arc (m), at least 8
const COATS: PackedStringArray = ["jacket", "cabin_trim", "bot_body", "pine", "roof_slate", "plaster"]
const CHEER_H: float = 0.22         # how high a cheering figure rises (m)
const CHEER_PERIOD: float = 36.0    # frames of one bounce
const SEAT_UP: float = 0.12         # a seat's top over its row's top (TLKitArena.stands)


# ------------------------------------------------------------------ paint
static func line(mk: TLMesh, a: Vector2, b: Vector2, width: float, key: String) -> void:
	var d: Vector2 = b - a
	if d.length() < 0.0001:
		return
	var s: Vector2 = Vector2(-d.y, d.x).normalized() * width * 0.5
	_flat(mk, a + s, b + s, b - s, a - s, LINE_Y, key)


static func arc(mk: TLMesh, c: Vector2, r: float, width: float, from: float, to: float, key: String) -> void:
	var sweep: float = to - from
	var n: int = maxi(8, ceili(absf(sweep) * r / ARC_STEP))
	var ri: float = maxf(r - width * 0.5, 0.0)
	var ro: float = r + width * 0.5
	for i: int in n:
		var a0: float = from + sweep * float(i) / float(n)
		var a1: float = from + sweep * float(i + 1) / float(n)
		var u0: Vector2 = Vector2(cos(a0), sin(a0))
		var u1: Vector2 = Vector2(cos(a1), sin(a1))
		_flat(mk, c + u0 * ri, c + u1 * ri, c + u1 * ro, c + u0 * ro, LINE_Y, key)


static func disc(mk: TLMesh, c: Vector2, r: float, key: String) -> void:
	var n: int = maxi(12, ceili(TAU * r / ARC_STEP))
	var y: float = ZONE_Y
	for i: int in n:
		var a0: float = TAU * float(i) / float(n)
		var a1: float = TAU * float(i + 1) / float(n)
		mk.quad_up(Vector3(c.x, y, c.y), Vector3(c.x + cos(a0) * r, y, c.y + sin(a0) * r), Vector3(c.x + cos(a1) * r, y, c.y + sin(a1) * r), Vector3(c.x, y, c.y), key)


static func rect(mk: TLMesh, lo: Vector2, hi: Vector2, key: String) -> void:
	_flat(mk, lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y), ZONE_Y, key)


## Every other band of width `step` across X from lo.x to hi.x (the first band is painted).
static func stripes(mk: TLMesh, lo: Vector2, hi: Vector2, step: float, key: String) -> void:
	var x: float = lo.x
	var k: int = 0
	while x < hi.x - 0.0001 and step > 0.0:
		var x1: float = minf(x + step, hi.x)
		if k % 2 == 0:
			_flat(mk, Vector2(x, lo.y), Vector2(x1, lo.y), Vector2(x1, hi.y), Vector2(x, hi.y), ZONE_Y, key)
		x = x1
		k += 1


static func _flat(mk: TLMesh, a: Vector2, b: Vector2, c: Vector2, d: Vector2, y: float, key: String) -> void:
	mk.quad_up(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3(d.x, y, d.y), key)


# ------------------------------------------------------------------ crowd
## Seat places of a `stands` part built with the same params: the arithmetic of TLKitArena.stands (part frame: the front
## edge at z = 0, rows rising towards -Z). Each is the seat's top centre.
static func seats(length: float, rows: int, row_d: float, rise: float) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in rows:
		var z: float = -float(i) * row_d
		var top: float = float(i + 1) * rise
		var sx: float = -length * 0.5 + 0.3
		while sx < length * 0.5 - 0.6:
			if absf(sx - (-length * 0.17)) < 0.7 or absf(sx - length * 0.19) < 0.7:
				sx += 1.4
				continue
			out.append(Vector3(sx + 0.25, top + SEAT_UP, z - 0.40))
			sx += 0.62
	return out


## One seated figure facing +Z, its origin on the seat: a torso in the coat key, a head, a cap. 36 triangles.
static func figure(coat: String) -> TLMesh:
	var mk: TLMesh = TLMesh.new(7)
	mk.box(Vector3(0.40, 0.48, 0.28), coat, Color.WHITE, 0.0, Vector3(0, 0.26, 0.02))
	mk.box(Vector3(0.22, 0.24, 0.22), "skin", Color.WHITE, 0.0, Vector3(0, 0.64, 0.03))
	mk.box(Vector3(0.25, 0.08, 0.25), "hair", Color.WHITE, 0.0, Vector3(0, 0.79, 0.02))
	return mk


static func build_crowd(n: Node3D, p: Dictionary) -> void:
	var places: PackedVector3Array = seats(float(p["length"]), int(p["rows"]), float(p["row_depth"]), float(p["rise"]))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(p["seed"])
	var groups: Array = []
	for i: int in COATS.size():
		groups.append([])
	for s: Vector3 in places:
		var take: bool = rng.randf() < float(p["fill"])
		var g: int = rng.randi_range(0, COATS.size() - 1)
		var turn: float = rng.randf_range(-0.25, 0.25)
		if take:
			(groups[g] as Array).append(Transform3D(Basis(Vector3.UP, turn), s))
	for i: int in COATS.size():
		var fm: TLMesh = figure(COATS[i])
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = fm.build("crowd_%s" % COATS[i])
		var xs: Array = groups[i]
		mm.instance_count = xs.size()
		var hc: HashingContext = HashingContext.new()
		hc.start(HashingContext.HASH_SHA1)
		hc.update(str(mm.mesh.get_meta("tl_hash", "")).to_utf8_buffer())
		for j: int in xs.size():
			mm.set_instance_transform(j, xs[j])
			hc.update(var_to_bytes(xs[j]))
		var mi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mi.name = "Coat%d" % i
		mi.multimesh = mm
		mi.set_meta("tl_hash", hc.finish().hex_encode())
		var at: PackedVector3Array = PackedVector3Array()
		for x: Transform3D in xs:
			at.append(x.origin)
		mi.set_meta("tl_places", at)      # the figures' seats (a headless MultiMesh keeps no transforms)
		n.add_child(mi)


## The crowd rises and sits in coat groups: group i at amount * CHEER_H * |sin(TAU * (frame + 7 i) / CHEER_PERIOD)|.
## Drawing only (the caller gives the frame); amount 0 seats everyone.
static func cheer(crowd: Node3D, amount: float, frame: int) -> void:
	if crowd == null:
		return
	for i: int in COATS.size():
		var g: Node3D = crowd.get_node_or_null("Coat%d" % i) as Node3D
		if g != null:
			g.position.y = amount * CHEER_H * absf(sin(TAU * float(frame + 7 * i) / CHEER_PERIOD))


# ------------------------------------------------------------------ awning, bunting
## A striped canopy centred on the origin along X (a stall's awning: the front edge at z = 0 and `height`, the back at
## -depth and height + 0.5), a valance hanging from the front edge, posts under it.
static func awning(p: Dictionary) -> TLMesh:
	var mk: TLMesh = TLMesh.new(11)
	var L: float = p["length"]
	var D: float = p["depth"]
	var H: float = p["height"]
	var n: int = int(p["stripes"])
	for i: int in n:
		var x0: float = -L * 0.5 + L * float(i) / float(n)
		var x1: float = -L * 0.5 + L * float(i + 1) / float(n)
		var key: String = String(p["color_a"]) if i % 2 == 0 else String(p["color_b"])
		mk.quad_up_any(Vector3(x0, H, 0.0), Vector3(x1, H, 0.0), Vector3(x1, H + 0.5, -D), Vector3(x0, H + 0.5, -D), key)
		# the valance: a scallop hanging from the front edge
		mk.quad_up_any(Vector3(x0, H, 0.0), Vector3(x1, H, 0.0), Vector3(x1, H - 0.28, 0.0), Vector3(x0, H - 0.28, 0.0), key)
	if bool(p["posts"]):
		for x: float in post_xs(L):
			mk.cyl(0.05, H, 8, "rim_metal", Color.WHITE, -1.0, Vector3(x, 0.0, -0.05))
	return mk


static func post_xs(length: float) -> PackedFloat32Array:
	var k: int = maxi(1, ceili(length / 4.0))
	var out: PackedFloat32Array = PackedFloat32Array()
	for i: int in k + 1:
		out.append(-length * 0.5 + 0.1 + (length - 0.2) * float(i) / float(k))
	return out


## A sagging line of pennants along +X from the origin (y = 0 at both ends; the caller places it at height).
static func bunting(p: Dictionary) -> TLMesh:
	var mk: TLMesh = TLMesh.new(13)
	var L: float = p["length"]
	var sag: float = p["sag"]
	var step: float = p["step"]
	var fh: float = p["flag_h"]
	var y_at: Callable = func(x: float) -> float:
		var u: float = 2.0 * x / L - 1.0
		return -sag * (1.0 - u * u)
	var segs: int = maxi(4, ceili(L / 1.0))
	for i: int in segs:
		var a: float = L * float(i) / float(segs)
		var b: float = L * float(i + 1) / float(segs)
		mk.bar(Vector3(a, y_at.call(a), 0.0), Vector3(b, y_at.call(b), 0.0), 0.025, 0.025, "tire")
	var k: int = 0
	var x: float = step * 0.5
	while x < L - step * 0.25:
		var w: float = minf(step * 0.7, L - x) * 0.5
		var y0: float = y_at.call(x - w)
		var y1: float = y_at.call(x + w)
		var key: String = String(p["color_a"]) if k % 2 == 0 else String(p["color_b"])
		var tip: Vector3 = Vector3(x, (y0 + y1) * 0.5 - fh, 0.0)
		mk.tri(Vector3(x - w, y0, 0.0), Vector3(x + w, y1, 0.0), tip, key)
		mk.tri(Vector3(x + w, y1, 0.0), Vector3(x - w, y0, 0.0), tip, key)
		x += step
		k += 1
	return mk
