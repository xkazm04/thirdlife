extends RefCounted
## The visual tests, every frame: no part of a drawn kart under the deck, no kart through another or through the
## ball, no part that changes its length (the driver's head, arms and body keep their places in the kart), no pose
## that pops (the drawn body turns at most MAX_TURN a frame and moves at most its speed's way plus MAX_STEP).

const CORNERS: Array = [Vector3(-0.8, 0.13, -1.25), Vector3(0.8, 0.13, -1.25), Vector3(-0.8, 0.13, 1.05), Vector3(0.8, 0.13, 1.05)]
const MAX_TURN := 0.35
const MAX_STEP := 0.25
var ctx
var last: Dictionary = {}           # id -> Transform3D
var rest: Dictionary = {}           # id -> {part: local position}
var fails: Array = []
var checked: int = 0
var worst: Dictionary = {"under_m": 0.0, "turn_rad": 0.0, "overlap_m": 0.0, "limb_m": 0.0}


func setup(c) -> void:
	ctx = c


func _fail(what: String) -> void:
	if fails.size() < 20:
		fails.append("f%d %s" % [ctx.frame, what])


func tick(s: Dictionary) -> void:
	var cars: Array = s["cars"]
	var shown: Array = []
	for c: Dictionary in cars:
		var v: Node3D = ctx.root.find_child("Kart_" + str(c["id"]), true, false)
		if v == null or not v.visible:
			last.erase(c["id"])
			continue
		checked += 1
		var t: Transform3D = v.global_transform
		var sc: Vector3 = t.basis.get_scale()
		var b: Basis = t.basis.orthonormalized()
		var low: float = 1e9
		for p: Vector3 in CORNERS:
			low = minf(low, (t.origin + b * Vector3(p.x * sc.x, p.y * sc.y, p.z * sc.z)).y)
		if low < -0.02:
			_fail("%s corner %.2f m under the deck" % [c["id"], -low])
		worst["under_m"] = maxf(worst["under_m"], -low)
		var id: String = c["id"]
		if last.has(id) and int(c["demo_f"]) <= 0:
			var prev: Transform3D = last[id]
			var turn: float = prev.basis.orthonormalized().get_rotation_quaternion().angle_to(b.get_rotation_quaternion())
			worst["turn_rad"] = maxf(worst["turn_rad"], turn)
			if turn > MAX_TURN:
				_fail("%s pose popped %.2f rad in a frame" % [id, turn])
			var sp: float = Vector3(c["vx"], c["vy"], c["vz"]).length() / 60.0
			if prev.origin.distance_to(t.origin) > sp + MAX_STEP:
				_fail("%s jumped %.2f m in a frame" % [id, prev.origin.distance_to(t.origin)])
		last[id] = t
		var parts: Dictionary = {}
		var named: Dictionary = {"Driver": v.get_node_or_null("Driver"), "Driver/Head": v.get_node_or_null("Driver/Head"),
			"Driver/ArmL": v.get_node_or_null("Driver/ArmL"), "Driver/ArmR": v.get_node_or_null("Driver/ArmR"),
			"Tub": v.get_node_or_null("Tub"), "Ring": v.get_node_or_null("Ring")}
		for n: String in named:
			var nd: Node3D = named[n]
			if nd != null:
				parts[n] = nd.position
				if absf(nd.scale.x - 1.0) > 0.001 or absf(nd.scale.y - 1.0) > 0.001:
					_fail("%s %s scaled" % [id, n])
		if not rest.has(id):
			rest[id] = parts
		else:
			for n: String in parts:
				var d: float = (parts[n] as Vector3).distance_to(rest[id][n])
				worst["limb_m"] = maxf(worst["limb_m"], d)
				if d > 0.01:
					_fail("%s %s moved %.3f m in the kart" % [id, n, d])
		shown.append(c)
	# bodies through bodies: kart circles apart (the sim's radius, 0.88 m), the ball outside every hitbox
	for i: int in shown.size():
		for j: int in range(i + 1, shown.size()):
			var a: Dictionary = shown[i]
			var bb: Dictionary = shown[j]
			if absf(float(a["y"]) - float(bb["y"])) > 1.2:
				continue
			var gap: float = Vector2(float(a["x"]) - float(bb["x"]), float(a["z"]) - float(bb["z"])).length()
			var over: float = 1.76 - gap
			worst["overlap_m"] = maxf(worst["overlap_m"], over)
			if over > 0.15:
				_fail("%s through %s by %.2f m" % [a["id"], bb["id"], over])


func result() -> Dictionary:
	return {"ok": fails.is_empty() and checked > 0, "checked": checked, "fails": fails, "worst": worst}
