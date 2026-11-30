extends RefCounted
## The screen: score and clock on top, your hull, energy and speed bottom left, Vesper's hull top right, the gun cross,
## a box on Vesper with the lead ring (where to aim so the bullets meet her), an edge arrow when she is out of the
## picture, the big words of the round, and every key named at the bottom, always. Drawing only.

const ORANGE := Color(1.0, 0.55, 0.1)
const BLUE := Color(0.3, 0.55, 1.0)
const INK := Color(0.07, 0.08, 0.12, 0.8)

var game
var hud: TLHud
var layer: TLHudLayer
var shown := {}


func setup(g) -> void:
	game = g
	hud = TLHud.create()
	game.ctx.root.add_child(hud)
	layer = hud.add_layer(&"duel")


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
	var ext: Vector2 = layer.extent()
	var f: int = int(game.ctx.frame)
	# top: score, round, clock, level
	layer.box(Vector2(ext.x * 0.5 - 250, 14), Vector2(500, 64), INK, 8.0)
	var secs: int = int(ceil(maxf(0.0, float(game.round_left)) / 60.0))
	_txt(Vector2(ext.x * 0.5 - 150, 46), "YOU %d" % game.score["you"], 22, ORANGE)
	_txt(Vector2(ext.x * 0.5, 36), "%d:%02d" % [secs / 60, secs % 60] if game.drill == "" else "PRACTICE", 22, Color.WHITE)
	_txt(Vector2(ext.x * 0.5, 62), "ROUND %d  -  %s  -  FIRST TO 2" % [game.round_no, game.tune["levels"][game.level]["name"]], 11, Color(0.85, 0.85, 0.9), Vector2(0.5, 0.5), "bold")
	_txt(Vector2(ext.x * 0.5 + 150, 46), "%d VESPER" % game.score["rival"], 22, BLUE)
	# you: hull, energy, speed
	layer.box(Vector2(28, 880), Vector2(420, 150), INK, 8.0)
	_bar("hull", Vector2(48, 914), Vector2(380, 20), me.hull, ORANGE, "HULL")
	var refused: bool = me.refused != "" and f - int(me.refused_f) < 50
	_bar("energy", Vector2(48, 958), Vector2(380, 16), me.energy, Color(1.0, 0.25, 0.2) if refused else Color(0.3, 0.9, 0.55), "ENERGY  (boost, roll 25, loop 35)" if not refused else "NOT ENOUGH ENERGY FOR %s" % me.refused.to_upper())
	var spd: String = "SPEED %d" % int(round(me.speed * 3.6))
	_txt(Vector2(48, 1004), spd + " km/h", 14, Color.WHITE, Vector2(0, 0.5), "bold")
	if me.stall:
		_txt(Vector2(300, 1004), "STALL: NOSE DOWN", 14, Color(1.0, 0.3, 0.2), Vector2(0, 0.5))
	# Vesper's hull
	layer.box(Vector2(ext.x - 448, 96), Vector2(420, 64), INK, 8.0)
	_bar("vhull", Vector2(ext.x - 428, 130), Vector2(380, 18), rv.hull, BLUE, "VESPER")
	_cross()
	_mark()
	_words(ext, f)
	# the keys, always
	var keys: String = "ARROWS / WASD steer (UP climbs)    SPACE guns    SHIFT boost    CTRL brake    Q roll    E loop    1 2 3 level    R restart"
	layer.box(Vector2(ext.x * 0.5 - 700, ext.y - 46), Vector2(1400, 36), INK, 6.0)
	_txt(Vector2(ext.x * 0.5, ext.y - 28), keys, 12, Color.WHITE, Vector2(0.5, 0.5), "bold")
	for v: String in ["roll", "loop"]:
		if int(me.buffered[v]) > 0 and me.state != "fly":
			_txt(Vector2(ext.x * 0.5, ext.y - 70), "%s QUEUED" % v.to_upper(), 14, Color(1, 0.9, 0.4))


func _words(ext: Vector2, f: int) -> void:
	var big := ""
	var color := Color.WHITE
	var small := ""
	if game.phase == "intro":
		big = "ROUND %d" % game.round_no
		small = "Vesper is ahead: put the cross on her and hold SPACE" if game.round_no == 1 else "Head on! Turn after you pass her"
	elif game.phase == "round_over":
		var w: String = ""
		for i: int in range(game.events.size() - 1, -1, -1):
			if game.events[i]["type"] == "round_over":
				w = game.events[i]["by"]
				break
		big = "YOU TAKE THE ROUND" if w == "you" else ("VESPER TAKES THE ROUND" if w == "rival" else "DRAW")
		color = ORANGE if w == "you" else BLUE
	elif game.phase == "match_over":
		big = "YOU WIN THE MATCH" if game.winner == "you" else "VESPER WINS THE MATCH"
		color = ORANGE if game.winner == "you" else BLUE
		small = "SPACE or R: fly again    1 2 3: another level"
	elif game.rival.state == "falling":
		big = "SHOT DOWN!"
		color = ORANGE
	elif game.me.state == "falling":
		big = "YOU ARE HIT!"
		color = BLUE
	if big != "":
		_txt(Vector2(ext.x * 0.5, ext.y * 0.3), big, 48, color)
	if small != "":
		_txt(Vector2(ext.x * 0.5, ext.y * 0.3 + 64), small, 16, Color.WHITE, Vector2(0.5, 0.5), "bold")
	if game.phase == "fight" and game.drill == "":
		var me = game.me
		var rel: Vector3 = me.pos - game.rival.pos
		if game.rival.flying() and rel.length() < 60.0 and game.rival.forward().angle_to(rel) < deg_to_rad(15.0):
			_txt(Vector2(ext.x * 0.5, ext.y * 0.78), "ON YOUR TAIL!  Q roll   E loop   or turn hard", 16, Color(1.0, 0.35, 0.25))
		var flat := Vector2(me.pos.x, me.pos.z)
		if flat.length() > float(game.tune["contact"]["ring_soft"]):
			_txt(Vector2(ext.x * 0.5, ext.y * 0.72), "EDGE OF THE VALLEY: TURNING YOU BACK", 14, Color(1, 0.9, 0.4))
	if f - int(game.rival.hit_f) < 10 and game.rival.flying():
		var at: Vector2 = _screen(game.rival.pos)
		if at != Vector2.INF:
			_txt(at + Vector2(0, -60), "HIT", 18, ORANGE)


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
		_txt(at + Vector2(0, s + 14), "%d m" % int(d), 11, Color.WHITE, Vector2(0.5, 0.5), "bold")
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
	_txt(p - dir * 50.0, "VESPER %d m" % int(d), 12, Color.WHITE, Vector2(0.5, 0.5), "bold")


## The perfect lead: where she will be when your bullets get there.
func _lead(me, rv) -> Vector3:
	var g: Dictionary = game.tune["guns"]
	var t: float = (rv.pos - me.pos).length() / (float(g["speed"]) + me.speed)
	var p: Vector3 = rv.pos + rv.velocity() * t
	t = (p - me.pos).length() / (float(g["speed"]) + me.speed)
	return rv.pos + rv.velocity() * t


func _bar(id: String, at: Vector2, size: Vector2, v: float, color: Color, label: String) -> void:
	var was: float = maxf(v, float(shown.get(id, v)) - 0.4)
	shown[id] = was
	layer.box(at, size, Color(0.25, 0.26, 0.32))
	layer.box(at, Vector2(size.x * clampf(was, 0.0, 100.0) * 0.01, size.y), Color(1, 1, 1))
	layer.box(at, Vector2(size.x * clampf(v, 0.0, 100.0) * 0.01, size.y), color)
	layer.text(at + Vector2(0, -3), label, 11, Color.WHITE, {"face": "bold_condensed", "align": Vector2(0, 1)})
