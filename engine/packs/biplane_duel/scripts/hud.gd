extends RefCounted
## The screen (day of 7 Dec 2026, on the broadcast kit of kernel API 1.41; 1.42 polish: the strip keeps the keys of now): the score bar top centre (YOU | score |
## clock | score | VESPER, both hulls as the side meters, the round and the level under the clock), ENERGY and SPEED as
## status rows bottom right, the key strip bottom left, one banner at a time for what happens. Drawn on the world, as
## aiming aids: the gun cross, a box on Vesper with her distance and the lead ring (where to aim so the bullets meet
## her), an edge arrow when she is out of the picture, HIT over her. Drawing only.

const ORANGE := Color(1.0, 0.55, 0.1)
const BLUE := Color(0.3, 0.55, 1.0)

var game
var hud: TLHud
var layer: TLHudLayer
var _shown := ""                     # the banner pushed now ("" = none)
var _keys := ""                      # the strip's context now: "fly" or "over" ("" = not set yet)


func setup(g) -> void:
	game = g
	hud = TLHud.create()
	game.ctx.root.add_child(hud)
	layer = hud.add_layer(&"duel")
	hud.score_bar([{"id": "you", "name": "YOU", "color": ORANGE}, {"id": "rival", "name": "VESPER", "color": BLUE}], {"clock": &"down"})


const FLY_ROWS := [[[&"left", &"right", &"up", &"down"], "steer, up climbs"], [&"fire", "guns"], [&"boost", "boost"], [&"roll", "roll"],
	[&"loop", "loop"], [&"brake", "brake"]]


## The keys (kit 1.42): the exe's pause card lists every one; the strip the keys of now: the flying keys, and once the
## match is over the key that starts the next. Called again when that changes (the strip's 1,200 frames run on).
func controls() -> void:
	var over: bool = game.phase == "match_over"
	_keys = "over" if over else "fly"
	var all: Array = FLY_ROWS.duplicate()
	all.append([&"restart", "new match"])
	hud.set_controls(all, {"strip": true, "rows_max": 7, "strip_rows": [[&"restart", "fly again"]] if over else FLY_ROWS})


func _screen(world: Vector3) -> Vector2:
	var v: Vector3 = layer.camera_local(world)
	if v.z > -0.5:
		return Vector2.INF
	var half: Vector2 = layer.extent() * 0.5
	var tv: float = tan(deg_to_rad(float(game.tune["camera"]["fov"])) * 0.5)
	var at: Vector2 = Vector2(v.x, -v.y) * (half.y / (-v.z * tv))
	if absf(at.x) > half.x or absf(at.y) > half.y:
		return Vector2.INF
	return half + at


func _txt(at: Vector2, s: String, pt: int, color: Color, align := Vector2(0.5, 0.5), face := "black") -> void:
	layer.text(at, s, pt, color, {"face": face, "align": align, "outline": 6 if pt >= 30 else 3})


func draw() -> void:
	layer.clear()
	var me = game.me
	var rv = game.rival
	var f: int = int(game.ctx.frame)
	hud.set_score(&"you", int(game.score["you"]))
	hud.set_score(&"rival", int(game.score["rival"]))
	if game.drill != "":
		hud.set_clock_text("PRACT")
	else:
		hud.set_clock_frames(maxi(0, int(game.round_left)), &"down")
	hud.set_period("R%d" % maxi(1, int(game.round_no)))
	hud.set_level(str(game.tune["levels"][game.level]["name"]))
	hud.set_meter(&"you", clampf(me.hull / 100.0, 0.0, 1.0))
	hud.set_meter(&"rival", clampf(rv.hull / 100.0, 0.0, 1.0))
	if _keys != ("over" if game.phase == "match_over" else "fly"):
		controls()
	var refused: bool = me.refused != "" and f - int(me.refused_f) < 50
	var energy: Dictionary = {"label": "ENERGY", "value": str(int(me.energy)), "frac": clampf(me.energy / 100.0, 0.0, 1.0)}
	if refused:
		energy["color"] = Color(1.0, 0.25, 0.2)    # a move it could not pay for: red at once
	else:
		energy["warn"] = true                      # it runs out: green, yellow under 30 %, red under 10 % (kit 1.42)
	hud.set_status(&"energy", energy)
	hud.set_status(&"speed", {"label": "KM/H", "value": str(int(round(me.speed * 3.6)))})
	_banners(refused, f)
	_cross()
	_mark()
	if f - int(rv.hit_f) < 10 and rv.flying():
		var at: Vector2 = _screen(rv.pos)
		if at != Vector2.INF:
			_txt(at + Vector2(0, -60), "HIT", 18, ORANGE)


## One banner for what matters most now: what stops play in the centre, what happens in flight low, small calls on top.
func _banners(refused: bool, _f: int) -> void:
	var me = game.me
	var rv = game.rival
	if game.phase == "match_over":
		var won: bool = game.winner == "you"
		_want("match", "YOU WIN THE MATCH" if won else "VESPER WINS THE MATCH", {"sub": "SPACE or R  fly again    1 2 3  another level",
			"place": &"centre", "priority": 4, "frames": 0, "side": &"you" if won else &"rival"})
	elif game.phase == "round_over":
		var w: String = ""
		for i: int in range(game.events.size() - 1, -1, -1):
			if game.events[i]["type"] == "round_over":
				w = game.events[i]["by"]
				break
		var opts: Dictionary = {"sub": "YOU %d : %d VESPER" % [int(game.score["you"]), int(game.score["rival"])], "place": &"centre", "priority": 3, "frames": 0}
		if w != "":
			opts["side"] = &"you" if w == "you" else &"rival"
		_want("round", "YOU TAKE THE ROUND" if w == "you" else ("VESPER TAKES THE ROUND" if w == "rival" else "DRAW"), opts)
	elif game.phase == "intro":
		_want("intro%d" % game.round_no, "ROUND %d" % game.round_no, {"sub": ("first to 2  ·  put the cross on her and hold SPACE" if game.round_no == 1
			else "head on: turn after you pass her"), "place": &"centre", "priority": 3, "frames": 0})
	elif rv.state == "falling":
		_want("down", "SHOT DOWN!", {"place": &"lower", "priority": 2, "frames": 0, "side": &"you"})
	elif me.state == "falling":
		_want("hit", "YOU ARE HIT!", {"place": &"lower", "priority": 2, "frames": 0, "side": &"rival"})
	elif game.phase == "fight" and game.drill == "" and rv.flying() and (me.pos - rv.pos).length() < 60.0 \
			and rv.forward().angle_to(me.pos - rv.pos) < deg_to_rad(15.0):
		_want("tail", "ON YOUR TAIL!", {"sub": "Q roll    E loop    or turn hard", "place": &"lower", "priority": 2, "frames": 0, "side": &"rival"})
	elif refused:
		_want("energy", "NOT ENOUGH ENERGY", {"sub": "for a %s" % str(me.refused), "place": &"lower", "frames": 0})
	elif me.stall:
		_want("stall", "STALL", {"sub": "nose down", "place": &"lower", "frames": 0})
	elif game.phase == "fight" and game.drill == "" and Vector2(me.pos.x, me.pos.z).length() > float(game.tune["contact"]["ring_soft"]):
		_want("edge", "EDGE OF THE VALLEY", {"place": &"top", "frames": 0})
	elif me.state != "fly" and (int(me.buffered["roll"]) > 0 or int(me.buffered["loop"]) > 0):
		_want("queued", "%s QUEUED" % ("ROLL" if int(me.buffered["roll"]) > 0 else "LOOP"), {"place": &"top", "frames": 0})
	else:
		_want("", "", {})


## One banner for one moment: a new moment clears what is shown at once (no queue behind an old one).
func _want(key: String, text: String, opts: Dictionary) -> void:
	if key == _shown:
		return
	_shown = key
	hud.clear_banners()
	if text != "":
		hud.banner(text, opts)


func _cross() -> void:
	var me = game.me
	if not me.flying():
		return
	var at: Vector2 = _screen(me.pos + me.forward() * float(game.tune["hud"]["cross_m"]))
	if at == Vector2.INF:
		return
	for arm: Vector2 in [Vector2(18, 0), Vector2(0, 18)]:
		layer.line(at - arm, at + arm, Color(0.05, 0.05, 0.1, 0.8), 6.0)
		layer.line(at - arm, at + arm, Color.WHITE, 3.0)


## Vesper: a box round her and the lead ring ahead of her; off the picture, an arrow on the edge toward her.
func _mark() -> void:
	var rv = game.rival
	if rv.state == "parked" or rv.state == "down":
		return
	var at: Vector2 = _screen(rv.pos)
	var me = game.me
	var d: float = (rv.pos - me.pos).length()
	if at != Vector2.INF:
		var s: float = clampf(900.0 / maxf(1.0, d), 18.0, 70.0)
		layer.box(at - Vector2(s, s), Vector2(s * 2.0, s * 2.0), Color(0, 0, 0, 0), 4.0, BLUE, 3.0)
		_txt(at + Vector2(0, s + 14), "%d m" % int(d), 16, Color.WHITE, Vector2(0.5, 0.5), "bold")
		if d < 160.0 and rv.flying():
			var lead: Vector3 = _lead(me, rv)
			var la: Vector2 = _screen(lead)
			if la != Vector2.INF:
				var ok: bool = me.forward().angle_to(lead - me.pos) < deg_to_rad(4.0)
				layer.ring(Rect2(la - Vector2(16, 16), Vector2(32, 32)), Color(1.0, 0.25, 0.2) if ok else Color(1, 1, 1, 0.9), 0.18)
		return
	var v: Vector3 = layer.camera_local(rv.pos)
	var dir: Vector2 = Vector2(v.x, -v.y + maxf(0.0, v.z))
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.DOWN
	var half: Vector2 = layer.extent() * 0.5
	var room: Vector2 = half - Vector2(70, 90)
	var p: Vector2 = half + dir * minf(room.x / maxf(0.001, absf(dir.x)), room.y / maxf(0.001, absf(dir.y)))
	var wide: Vector2 = dir.orthogonal() * 22.0
	layer.polygon(PackedVector2Array([p + dir * 30.0, p - dir * 12.0 + wide, p - dir * 12.0 - wide]), BLUE)
	_txt(p - dir * 50.0, "%d m" % int(d), 16, Color.WHITE, Vector2(0.5, 0.5), "bold")


## The perfect lead: where she will be when your bullets get there.
func _lead(me, rv) -> Vector3:
	var g: Dictionary = game.tune["guns"]
	var t: float = (rv.pos - me.pos).length() / (float(g["speed"]) + me.speed)
	var p: Vector3 = rv.pos + rv.velocity() * t
	t = (p - me.pos).length() / (float(g["speed"]) + me.speed)
	return rv.pos + rv.velocity() * t
