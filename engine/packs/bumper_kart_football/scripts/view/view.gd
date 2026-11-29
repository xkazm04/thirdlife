extends RefCounted
## The drawing: boards, goals, pads, the karts and the ball, posed from the simulation each frame. Visual only:
## nothing here writes the simulation (the state hash is the same with it skipped).

const Pose := preload("pose.gd")

var ctx
var g
var Art: GDScript
var look: Dictionary
var cfg: Dictionary
var ball_vis: Node3D
var ball_roll: Node3D
var ball_shadow: Node3D
var pad_nodes: Array = []
var poses: Dictionary = {}           # car id -> Pose
var last_goal: Dictionary = {}
var last_ball := Vector3.ZERO


func setup(c, game) -> void:
	ctx = c
	g = game
	cfg = g.cfg
	Art = ctx.load_script("gen/kart_flat.gd")
	look = ctx.read_json("look.json")
	_boards()
	for end: float in [-1.0, 1.0]:
		_goal_frame(end, Color(str(cfg["look"]["mint" if end < 0.0 else "red"])))
	_marks()


func _m(uu: float) -> float:
	return uu * float(cfg["units"]["m_per_uu"])


## The boards round the rounded rectangle (posts of glass above them are not drawn: the ball meets an unseen wall
## up to the ceiling, as Rocket League's glass).
func _boards() -> void:
	var a: Dictionary = cfg["arena"]
	var hx: float = _m(a["half_x"])
	var hz: float = _m(a["half_z"])
	var cr: float = _m(a["corner_r"])
	var gh: float = _m(a["goal_half"])
	var h: float = _m(a["board_h"])
	var col := Color(str(cfg["look"]["board"]))
	var cap := Color(str(cfg["look"]["rail"]))
	for s: int in [-1, 1]:
		Art.box(ctx.root, Vector3(0.4, h, (hz - cr) * 2.0), col, Vector3(s * (hx + 0.2), h * 0.5, 0))
		Art.box(ctx.root, Vector3(0.6, 0.25, (hz - cr) * 2.0), cap, Vector3(s * (hx + 0.2), h + 0.12, 0))
		var w: float = hx - cr - gh
		for e: int in [-1, 1]:
			Art.box(ctx.root, Vector3(w, h, 0.4), col, Vector3(e * (gh + w * 0.5), h * 0.5, s * (hz + 0.2)))
			Art.box(ctx.root, Vector3(w, 0.25, 0.6), cap, Vector3(e * (gh + w * 0.5), h + 0.12, s * (hz + 0.2)))
			var segs: int = 10
			for j: int in segs:
				var ang: float = (j + 0.5) * PI * 0.5 / segs
				var at := Vector3(e * (hx - cr + cos(ang) * (cr + 0.2)), h * 0.5, s * (hz - cr + sin(ang) * (cr + 0.2)))
				var seg: MeshInstance3D = Art.box(ctx.root, Vector3(0.4, h, cr * PI * 0.5 / segs + 0.15), col, at)
				seg.rotation.y = -ang * e * s
				var top: MeshInstance3D = Art.box(ctx.root, Vector3(0.6, 0.25, cr * PI * 0.5 / segs + 0.15), cap, at + Vector3(0, h * 0.5 + 0.12, 0))
				top.rotation.y = seg.rotation.y


## Posts, crossbar, net lines and the goal box's walls drawn as a frame. end: -1 the far goal (mint's), 1 red's.
func _goal_frame(end: float, col: Color) -> void:
	var a: Dictionary = cfg["arena"]
	var gw: float = _m(a["goal_half"])
	var gh: float = _m(a["goal_h"])
	var dep: float = _m(a["goal_depth"])
	var z: float = end * _m(a["half_z"])
	var t: float = _m(a["post_r"]) * 2.0
	var back: float = z + end * dep
	var mid: float = z + end * dep * 0.5
	Art.box(ctx.root, Vector3(gw * 2.0, 0.04, 0.5), col, Vector3(0, 0.03, z))
	Art.box(ctx.root, Vector3(gw * 2.0 + t, t, t), col, Vector3(0, gh, z))
	var cream := Color(str(cfg["look"]["rail"]))
	for s: int in [-1, 1]:
		Art.box(ctx.root, Vector3(t, gh, t), col, Vector3(s * gw, gh * 0.5, z))
		Art.box(ctx.root, Vector3(t * 0.6, gh, t * 0.6), cream, Vector3(s * gw, gh * 0.5, back))
		Art.box(ctx.root, Vector3(t * 0.4, t * 0.4, dep), cream, Vector3(s * gw, gh, mid))
		Art.box(ctx.root, Vector3(t * 0.4, t * 0.4, dep), cream, Vector3(s * gw, 0.05, mid))
	var cols: int = 12
	for i: int in cols + 1:
		var x: float = -gw + i * gw * 2.0 / cols
		Art.box(ctx.root, Vector3(0.08, gh, 0.08), cream, Vector3(x, gh * 0.5, back))
		Art.box(ctx.root, Vector3(0.08, 0.08, dep), cream, Vector3(x, gh, mid))
	for j: int in 6:
		var y: float = (j + 0.5) * gh / 6.0
		Art.box(ctx.root, Vector3(gw * 2.0, 0.08, 0.08), cream, Vector3(0, y, back))
		for s: int in [-1, 1]:
			Art.box(ctx.root, Vector3(0.08, 0.08, dep), cream, Vector3(s * gw, y, mid))
	# the goal box's floor, darker, so its mouth reads from midfield
	Art.box(ctx.root, Vector3(gw * 2.0, 0.03, dep), col.darkened(0.45), Vector3(0, 0.02, mid))


## Centre line, centre circle and the penalty boxes painted on the deck.
func _marks() -> void:
	var a: Dictionary = cfg["arena"]
	var hx: float = _m(a["half_x"])
	var hz: float = _m(a["half_z"])
	var line := Color(str(cfg["look"]["line"]))
	Art.box(ctx.root, Vector3(hx * 2.0, 0.03, 0.5), line, Vector3(0, 0.02, 0))
	for i: int in 48:
		var ang: float = TAU * i / 48.0
		var seg: MeshInstance3D = Art.box(ctx.root, Vector3(0.5, 0.03, 14.0 * TAU / 48.0 + 0.1), line, Vector3(cos(ang) * 14.0, 0.02, sin(ang) * 14.0))
		seg.rotation.y = -ang
	for e: int in [-1, 1]:
		var bz: float = e * (hz - 18.0)
		Art.box(ctx.root, Vector3(48.0, 0.03, 0.5), line, Vector3(0, 0.02, bz))
		for s: int in [-1, 1]:
			Art.box(ctx.root, Vector3(0.5, 0.03, 18.0), line, Vector3(s * 24.0, 0.02, e * (hz - 9.0)))


func add_car(k) -> void:
	k.visual = Art.build(k.team)
	k.visual.name = "Kart_" + k.id
	ctx.root.add_child(k.visual)
	var p = Pose.new()
	p.setup(k, k.visual, cfg)
	poses[k.id] = p


func add_pads(pads: Array) -> void:
	var gen: GDScript = ctx.load_script("gen/pads.gd")
	var pl: Dictionary = ctx.read_json("pads.json")
	for p: Dictionary in pads:
		var node: Node3D = gen.build_pad(bool(p["big"]), pl["look"])
		node.position = p["pos"]
		ctx.root.add_child(node)
		pad_nodes.append(node)


func add_ball() -> void:
	var r: float = g.law.ball_c["r"]
	ball_vis = Art.ball_visual(r)
	ball_vis.name = "Ball"
	ctx.root.add_child(ball_vis)
	ball_shadow = ball_vis.get_child(ball_vis.get_child_count() - 1)


## The pier, the painted tubs and the stitched ball (gen/pier/*), the scenery drawn at look.scenery_scale.
func dress() -> void:
	var batch: GDScript = ctx.load_script("gen/pier/batch.gd")
	var toys: GDScript = ctx.load_script("gen/pier/toys.gd")
	var scenery: GDScript = ctx.load_script("gen/pier/scenery.gd")
	var pavilion: GDScript = ctx.load_script("gen/pier/pavilion.gd")
	var root := Node3D.new()
	root.name = "Pier"
	root.scale = Vector3.ONE * float(look["scenery_scale"])
	ctx.root.add_child(root)
	var built: Dictionary = TLKit.build_layout(ctx.read_json("pier.json"), root)
	if not built["ok"]:
		push_error("pier.json does not build: %s" % "; ".join(built["errors"]))
	scenery.build(batch, root, look["scenery_deck"], look)
	var lit: Dictionary = scenery.build_lit(batch, root, look["scenery_deck"], look)
	lit.merge(pavilion.build(batch, root, look))
	for k in g.cars:
		toys.dress_kart(batch, k.visual, k.team == "red", look["colors"], look["driver"])
	ball_roll = toys.dress_ball(batch, ball_vis, float(g.law.ball_c["r"]), look["colors"])
	Art.self_ring(g.player.visual)
	(g.player.visual.get_node("Pole") as Node3D).visible = false     # the camera sits behind it: no flag in the view
	var c: Dictionary = look["colors"]
	var s: Dictionary = look["sky"]["steps"][0]
	for i: int in look["sky"]["band_tops"].size():
		_paint(lit.get("band%d" % i), s["bands"][i])
	for role: String in ["sea", "foam", "sun"]:
		_paint(lit.get(role), s[role])
	_paint(lit.get("mast"), c["lamp_off"])
	for role: String in ["hang", "pierlight"]:
		_paint(lit.get(role), c["warm"])
	_paint(lit.get("lantern"), c["lantern_off"])


func _paint(mi: Variant, col: String) -> void:
	if mi is MeshInstance3D:
		(mi as MeshInstance3D).material_override = TLStyle.flat_material(Color(col))


func kickoff() -> void:
	for id: String in poses:
		poses[id].reset()
	last_ball = g.ball["pos"]


func contact(e: Dictionary) -> void:
	var a = g.car_by_id(e["attacker"])
	var v = g.car_by_id(e["victim"])
	var at: Vector3 = (a.pos + v.pos) * 0.5 + Vector3(0, 0.8, 0)
	TLAudio.play("hit_metal", at)
	TLAudio.play("hit_rubber", at)
	if e["type"] == "demo":
		TLVfx.burst("debris", v.pos + Vector3(0, 0.6, 0), ctx.root, {"scale": 2.0})
		TLVfx.burst("smoke", v.pos + Vector3(0, 0.6, 0), ctx.root, {"scale": 2.0})
		TLAudio.play("break", v.pos)
	else:
		TLVfx.burst("sparks", at, ctx.root, {"scale": 1.4})
	poses[v.id].hit(e, (v.pos - a.pos).normalized())
	poses[a.id].hit_back(e)
	if a == g.player or v == g.player:
		var sh: Array = cfg["camera"]["shake_demo" if e["type"] == "demo" else "shake_bump"]
		ctx.cameras.shake(float(sh[0]), int(sh[1]))


func touch(t: Dictionary) -> void:
	var p: Vector3 = g.ball["pos"]
	var hard: bool = float(t["speed"]) > 25.0
	TLAudio.play("hit_rubber", p, 0.0 if hard else -8.0)
	if hard:
		TLAudio.play("hit_metal", p, -4.0)
		TLVfx.squash(ball_vis, 0.25, 12)


func goal(side: String) -> void:
	last_goal = {"team": side}
	var p: Vector3 = g.ball["pos"]
	for lane: int in [-1, 0, 1]:
		TLVfx.burst("confetti", Vector3(p.x + lane * 6.0, 1.0, p.z), ctx.root, {"scale": 3.0})
	TLVfx.burst("goal_flash", p, ctx.root, {"scale": 3.0})
	ctx.cameras.shake(float(cfg["camera"]["shake_goal"][0]), int(cfg["camera"]["shake_goal"][1]))


func tick(frame: int) -> void:
	for k in g.cars:
		poses[k.id].tick(frame)
	var p: Vector3 = g.ball["pos"]
	ball_vis.visible = not bool(g.ball.get("out", false))
	ball_vis.position = p
	ball_shadow.position = Vector3(0, -p.y + 0.03, 0)
	var move := Vector3(p.x - last_ball.x, 0, p.z - last_ball.z)
	last_ball = p
	var far: float = move.length()
	if ball_roll != null and far > 0.0005 and far < 3.0:
		var turn := Basis(Vector3.UP.cross(move / far).normalized(), far / float(g.law.ball_c["r"]))
		ball_roll.basis = (turn * ball_roll.basis).orthonormalized()
	for i: int in pad_nodes.size():
		var top: Node3D = pad_nodes[i].get_node_or_null("Top")
		if top != null:
			top.visible = int(g.pads[i]["timer"]) <= 0
