extends Node
## Biplane duel (house game, rebuilt on the night of 29-30 Nov from the Create game v0.1.11; README.md).
## You against Vesper over the harvest valley: best of three rounds, a round ends when a plane is shot down or the clock
## runs out (more hull wins). Keys: ARROWS or W A S D steer (UP climbs), SPACE guns, SHIFT boost, CTRL brake, Q barrel
## roll, E loop, 1 2 3 the rival's level, R a new match. The order inside a frame: input -> minds -> flight -> bullets ->
## contact -> rounds -> camera -> HUD.

const DT := 1.0 / 60.0

var ctx
var tune: Dictionary
var world
var me
var rival
var pilot
var cam
var hud_art
var scenery
var fx: Node3D
var bullets: Array = []
var tracers: Array = []
var events: Array = []
var phase := "intro"
var phase_f := 0
var round_no := 0
var round_left := 0
var score := {"you": 0, "rival": 0}
var winner := ""
var level := 0
var drill := ""
var brain_on := true
var rival_guns_held := false   # a drill holds her trigger down (drill_behind)
var ram_at := -9999
var skid_at := {"you": -9999, "rival": -9999}
var stats := {"you": {}, "rival": {}}
var in_frame_f := 0
var fight_f := 0
var round_fight_f := 0
var rounds_f: Array = []   # each finished round's fighting frames (the tests' round length)


func _pack_setup(c) -> void:
	ctx = c
	tune = ctx.read_json("tune.json")
	var built: Dictionary = TLKit.build_layout(ctx.read_json("valley.json"), ctx.root)
	if not built["ok"]:
		push_error("valley.json does not build: %s" % "; ".join(built["errors"]))
	world = ctx.load_script("scripts/world.gd").new()
	world.setup(ctx.read_json("world.json"), float(tune["contact"]["ceiling"]))
	fx = Node3D.new()
	fx.name = "Fx"
	ctx.root.add_child(fx)
	var planes: GDScript = ctx.load_script("gen/planes.gd")
	var plane_script: GDScript = ctx.load_script("scripts/plane.gd")
	me = plane_script.new()
	rival = plane_script.new()
	me.side = "you"
	rival.side = "rival"
	for p in [me, rival]:
		p.tune = tune
		p.node = planes.build("me" if p == me else "vesper")
		ctx.root.add_child(p.node)
		TLVfx.trail(p.node, {"width": 0.15, "frames": 24, "color": Color(1, 1, 1, 0.5), "offset": Vector3(3.9, 0, 0)})
	scenery = ctx.load_script("scripts/scenery.gd").new()
	scenery.setup(ctx, world.data, [[me.node, "me"], [rival.node, "vesper"]])
	for i: int in 48:
		var b := BoxMesh.new()
		b.size = Vector3(0.18, 0.18, 2.6)
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.material_override = TLStyle.flat_material(Color(1.0, 0.9, 0.35))
		mi.visible = false
		fx.add_child(mi)
		tracers.append(mi)
	pilot = ctx.load_script("scripts/pilot.gd").new()
	cam = ctx.load_script("scripts/cam.gd").new()
	cam.setup(self)
	hud_art = ctx.load_script("scripts/hud.gd").new()
	hud_art.setup(self)
	var keys: Dictionary = {"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D], "up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
		"fire": [KEY_SPACE], "boost": [KEY_SHIFT], "brake": [KEY_CTRL], "roll": [KEY_Q], "loop": [KEY_E], "restart": [KEY_R],
		"level_1": [KEY_1], "level_2": [KEY_2], "level_3": [KEY_3]}
	for k: String in keys:
		ctx.input.declare(StringName(k), keys[k])
	# drills: no key; a test presses them to stage a scene (README.md, "Tests")
	for d: String in ["drill_gym", "drill_ahead", "drill_cross", "drill_tail", "drill_merge", "drill_ram", "drill_ground", "drill_down", "drill_behind", "drill_far"]:
		ctx.input.declare(StringName(d))
	# WP-10-05: the exe's pause card shows these from the live bindings and offers the three levels
	hud_art.hud.set_controls([[&"up", "climb"], [&"down", "dive"], [&"left", "turn left"], [&"right", "turn right"], [&"fire", "guns"],
		[&"boost", "boost"], [&"brake", "brake"], [&"roll", "roll"], [&"loop", "loop"], [&"restart", "new match"]])
	_offer_levels()
	_new_match()


func _offer_levels() -> void:
	var rows: Array = []
	for k: int in 3:
		rows.append([String(tune["levels"][k]["name"]), StringName("level_%d" % (k + 1))])
	ctx.offer_levels(rows, clampi(level, 0, 2))


func _pack_start() -> void:
	pass


func _new_match() -> void:
	score = {"you": 0, "rival": 0}
	winner = ""
	round_no = 0
	drill = ""
	brain_on = true
	rival_guns_held = false
	stats = {"you": {}, "rival": {}}
	rounds_f = []
	_new_round()


func _new_round() -> void:
	round_no += 1
	var r: Dictionary = tune["round"]
	var alt: float = float(r["alt"])
	if round_no == 1:
		# the first round opens with her in front of your guns: the first thing to learn is SPACE
		me.place(Vector3(0, alt, 90), 0.0, float(tune["flight"]["cruise"]))
		rival.place(Vector3(0, alt + 4.0, 90 - float(r["first_gap"])), 0.0, float(tune["flight"]["cruise"]))
	else:
		var half: float = float(r["merge_gap"]) * 0.5
		me.place(Vector3(0, alt, half), 0.0, float(tune["flight"]["cruise"]))
		rival.place(Vector3(8, alt + 6.0, -half), PI, float(tune["flight"]["cruise"]))
	pilot.setup(tune["levels"][level], tune, world, ctx.rng)
	pilot.next_think = ctx.frame + int(tune["levels"][level]["think_f"])
	bullets.clear()
	phase = "intro"
	phase_f = 0
	round_fight_f = 0
	round_left = int(r["seconds"]) * 60
	cam.snap()
	_emit("round_start", "", "")


func _emit(type: String, by: String, on: String, extra: Dictionary = {}) -> void:
	var e: Dictionary = {"type": type, "f": int(ctx.frame), "by": by, "on": on}
	e.merge(extra)
	events.append(e)
	if events.size() > 200:
		events = events.slice(events.size() - 120)
	if by != "":
		var st: Dictionary = stats[by]
		st[type] = int(st.get(type, 0)) + 1


func _drills() -> void:
	var r: Dictionary = tune["round"]
	var alt: float = float(r["alt"])
	var cruise: float = float(tune["flight"]["cruise"])
	for d: String in ["drill_gym", "drill_ahead", "drill_cross", "drill_tail", "drill_merge", "drill_ram", "drill_ground", "drill_down", "drill_behind", "drill_far"]:
		if not ctx.input.just_pressed(StringName(d)):
			continue
		drill = d.substr(6)
		phase = "fight"
		phase_f = 0
		round_left = 60 * 600
		bullets.clear()
		brain_on = false
		rival_guns_held = false
		me.place(Vector3(0, 50, 60), 0.0, cruise)
		rival.place(Vector3(0, 50, -60), 0.0, cruise)
		match drill:
			"gym":
				me.place(Vector3(0, 35, 60), 0.0, cruise)
				rival.place(Vector3(0, -200, 0), 0.0, 0.0)
				rival.state = "parked"
				rival.node.visible = false
			"ahead":
				rival.place(Vector3(0, 50, 0), 0.0, cruise)
			"cross":
				rival.place(Vector3(-40, 50, -20), -PI * 0.5, cruise)
			"tail":
				rival.place(Vector3(0, 50, 85), 0.0, cruise)
				brain_on = true
			"merge":
				me.place(Vector3(0, 50, 110), 0.0, cruise)
				rival.place(Vector3(0, 50, -110), PI, cruise)
				brain_on = true
			"ram":
				rival.place(Vector3(0, 50, -40), PI, cruise)
			"ground":
				me.place(Vector3(0, 12, 60), 0.0, cruise)
				me.pitch = deg_to_rad(-30.0)
				rival.place(Vector3(0, -200, 0), 0.0, 0.0)
				rival.state = "parked"
			"down":
				rival.place(Vector3(0, 50, 0), 0.0, cruise)
				rival.hull = 2.0
			"behind":
				rival.place(Vector3(0, 50, 110), 0.0, cruise)
				rival_guns_held = true
			"far":
				rival.place(Vector3(0, 50, -150), 0.0, cruise)
		if drill != "gym":
			rival.node.visible = true
		cam.snap()
		_emit("drill", "", "", {"drill": drill})


func _read_player() -> void:
	var i: Dictionary = me.intent
	i["turn"] = ctx.input.axis(&"left", &"right")
	i["pitch"] = ctx.input.axis(&"down", &"up")
	i["fire"] = ctx.input.pressed(&"fire")
	i["boost"] = ctx.input.pressed(&"boost")
	i["brake"] = ctx.input.pressed(&"brake")
	i["roll"] = ctx.input.just_pressed(&"roll")
	i["loop"] = ctx.input.just_pressed(&"loop")


func _pack_tick(f: int) -> void:
	for k: int in 3:
		if ctx.input.just_pressed(StringName("level_%d" % (k + 1))):
			level = k
			_offer_levels()
			_new_match()
	if ctx.input.just_pressed(&"restart") or (phase == "match_over" and phase_f > 90 and ctx.input.just_pressed(&"fire")):
		_new_match()
	_drills()
	phase_f += 1
	_read_player()
	if brain_on and rival.flying():
		var w: Dictionary = pilot.think(rival, me, f)
		for k: String in w:
			rival.intent[k] = w[k]
	else:
		for k: String in rival.intent:
			rival.intent[k] = 0.0 if k in ["turn", "pitch"] else false
		rival.intent["fire"] = rival_guns_held
	var guns_live: bool = phase == "fight"
	for p in [me, rival]:
		for e: Dictionary in p.tick(f):
			_emit(e["type"], e["by"], "")
		_bounds(p, f)
		if guns_live and p.flying() and bool(p.intent["fire"]) and p.verbs["guns"] and p.gun_cool == 0:
			_fire(p)
		if p.state == "falling":
			_fall(p)
	_bullets(f)
	_ram(f)
	_rounds(f)
	_stat_frame()
	for p in [me, rival]:
		p.draw(f)
	_draw_bullets()
	scenery.tick(f)
	cam.tick()
	hud_art.draw()
	if f % 9 == 0 and me.flying():
		TLAudio.play("engine", me.pos, -20.0 + 6.0 * clampf((me.speed - 20.0) / 26.0, 0.0, 1.0))


func _fire(p) -> void:
	var g: Dictionary = tune["guns"]
	p.gun_cool = int(g["every_f"])
	p.gun_left = not p.gun_left
	var muzzle: Vector3 = p.pos + p.forward() * float(g["muzzle_ahead"]) + p.right() * float(g["muzzle_side"]) * (-1.0 if p.gun_left else 1.0)
	bullets.append({"pos": muzzle, "vel": p.forward() * (p.speed + float(g["speed"])), "by": p.side, "life": int(g["life_f"])})
	p.counts["shots"] += 1
	if p == me and ctx.frame % 2 == 0:
		TLAudio.play("beep", p.pos, -16.0)


func _bullets(_f: int) -> void:
	var g: Dictionary = tune["guns"]
	var r: float = float(g["hit_r"])
	var keep: Array = []
	for b: Dictionary in bullets:
		var a: Vector3 = b["pos"]
		var step: Vector3 = (b["vel"] as Vector3) * DT
		var target = rival if b["by"] == "you" else me
		var shooter = me if b["by"] == "you" else rival
		var hit := false
		if target.flying():
			var t: float = clampf((target.pos - a).dot(step) / maxf(0.0001, step.length_squared()), 0.0, 1.0)
			if (a + step * t - target.pos).length() < r:
				hit = true
		if hit and target.dodging():
			target.counts["dodged"] += 1
			_emit("dodged", target.side, shooter.side)
			TLVfx.burst("sparks", target.pos + Vector3.UP, fx, {"scale": 0.6})
			hit = false
			b["by_dodge"] = true
		if hit:
			_hit(shooter, target, float(g["damage"]))
			continue
		b["pos"] = a + step
		b["life"] = int(b["life"]) - 1
		var p: Vector3 = b["pos"]
		if int(b["life"]) > 0 and p.y > world.top_at(p.x, p.z):
			keep.append(b)
	bullets = keep


func _hit(by, on, dmg: float) -> void:
	on.hull = maxf(0.0, on.hull - dmg)
	on.hit_f = ctx.frame
	on.wobble_f = int(tune["contact"]["hit_wobble_f"])
	on.wobble_dir = -on.wobble_dir
	by.counts["hits"] += 1
	_emit("hit", by.side, on.side, {"hull": on.hull})
	TLVfx.burst("sparks", on.pos, fx, {"scale": 0.8})
	TLAudio.play("hit_metal", on.pos, -6.0)
	if on.hull <= 0.0 and on.flying():
		_shot_down(on, by.side)


func _shot_down(p, by: String) -> void:
	p.state = "falling"
	p.state_f = 0
	p.stall = false
	TLVfx.burst("nitro_flame", p.pos, fx, {"scale": 1.5})
	TLVfx.burst("smoke", p.pos, fx, {"scale": 2.0})
	TLAudio.play("break", p.pos, 0.0)
	ctx.cameras.shake(0.25, 20)
	_emit("shot_down", by, p.side)


## A falling plane: the last velocity, gravity, a corkscrew; it meets the ground or its time runs out.
func _fall(p) -> void:
	var c: Dictionary = tune["contact"]
	p.pitch = move_toward(p.pitch, deg_to_rad(-60.0), deg_to_rad(40.0) * DT)
	p.speed = move_toward(p.speed, 26.0, 10.0 * DT)
	p.pos += p.forward() * p.speed * DT
	if p.state_f % 4 == 0:
		TLVfx.burst("smoke", p.pos, fx, {"scale": 1.2})
	var top: float = world.top_at(p.pos.x, p.pos.z)
	# it reaches the ground inside fall_f frames however high it was hit
	var left: int = maxi(1, int(c["fall_f"]) - p.state_f)
	var drop: float = (p.pos.y - top - 0.8) / float(left)
	var dropped: float = -p.forward().y * p.speed * DT
	if drop > dropped:
		p.pos.y -= drop - dropped
	if p.pos.y <= top + 0.8 or p.state_f >= int(c["fall_f"]):
		p.pos.y = maxf(p.pos.y, top + 0.8)
		p.state = "down"
		p.state_f = 0
		TLVfx.burst("debris", p.pos, fx, {"scale": 2.5})
		TLVfx.burst("nitro_flame", p.pos, fx, {"scale": 3.0})
		TLAudio.play("break", p.pos, 4.0)
		ctx.cameras.shake(0.4, 30)
		_emit("crash", "", p.side)


## Ground, ceiling and the ring: a plane skids off the ground (damage, a wobble), the ceiling and the ring turn it back.
func _bounds(p, f: int) -> void:
	if not p.flying():
		return
	var c: Dictionary = tune["contact"]
	var top: float = world.top_at(p.pos.x, p.pos.z)
	if p.pos.y < top + float(c["floor"]):
		p.pos.y = top + float(c["floor"])
		p.pitch = maxf(p.pitch, deg_to_rad(12.0)) if p.state != "loop" else p.pitch
		if f - int(skid_at[p.side]) > int(c["skid_again_f"]):
			skid_at[p.side] = f
			p.hull = maxf(0.0, p.hull - float(c["skid_damage"]))
			p.wobble_f = int(c["ram_wobble_f"])
			p.counts["skids"] += 1
			TLVfx.burst("dust", p.pos, fx, {"scale": 1.5})
			if p == me:
				ctx.cameras.shake(0.12, 12)
			_emit("skid", "", p.side, {"hull": p.hull})
			if p.hull <= 0.0:
				_shot_down(p, "rival" if p == me else "you")
	# the ceiling: the last 12 m push the nose down to level, the top holds
	if p.pos.y > world.ceiling - 12.0 and p.state != "loop" and p.pitch > 0.0:
		p.pitch = move_toward(p.pitch, 0.0, deg_to_rad(90.0) * DT)
	if p.pos.y > world.ceiling:
		p.pos.y = world.ceiling
	var flat := Vector2(p.pos.x, p.pos.z)
	var soft: float = float(c["ring_soft"])
	if flat.length() > soft:
		# the wind turns you home: a yaw toward the middle that grows to the ring
		var home: float = atan2(p.pos.x, p.pos.z)
		var push: float = clampf((flat.length() - soft) / (world.radius - soft), 0.0, 1.0)
		var d: float = wrapf(home - p.yaw, -PI, PI)
		p.yaw += signf(d) * minf(absf(d), deg_to_rad(120.0) * push * DT)
		if flat.length() > world.radius:
			var back: Vector2 = flat.limit_length(world.radius)
			p.pos.x = back.x
			p.pos.z = back.y


## Two planes closer than ram_dist: both jolt, lose hull and are pushed apart (once per ram_again_f).
func _ram(f: int) -> void:
	if not me.flying() or not rival.flying():
		return
	var c: Dictionary = tune["contact"]
	var d: Vector3 = rival.pos - me.pos
	var need: float = float(c["ram_dist"])
	if d.length() >= need:
		return
	# slid round each other across their closing line, so a head-on pair flies past instead of pressing together
	var vr: Vector3 = rival.velocity() - me.velocity()
	var track: Vector3 = vr.normalized() if vr.length() > 1.0 else Vector3.ZERO
	var along: float = d.dot(track)
	var across: Vector3 = d - track * along
	if across.length() < 0.5:
		across = Vector3.UP - track * track.y
	var to: Vector3 = track * along + across.normalized() * sqrt(maxf(0.0, need * need - along * along))
	if track == Vector3.ZERO or to.length() < need - 0.01:
		to = (d.normalized() if d.length() > 0.01 else Vector3.UP) * need
	var shift: Vector3 = (to - d) * 0.5
	me.pos -= shift
	rival.pos += shift
	if f - ram_at > int(c["ram_again_f"]):
		ram_at = f
		for p in [me, rival]:
			p.hull = maxf(0.0, p.hull - float(c["ram_damage"]))
			p.wobble_f = int(c["ram_wobble_f"])
			p.counts["rams"] += 1
		TLVfx.burst("debris", (me.pos + rival.pos) * 0.5, fx, {"scale": 1.0})
		TLAudio.play("hit_metal", me.pos, 0.0)
		ctx.cameras.shake(0.3, 18)
		_emit("ram", "", "")
		for p in [me, rival]:
			if p.hull <= 0.0:
				_shot_down(p, "")


func _rounds(_f: int) -> void:
	var r: Dictionary = tune["round"]
	if drill != "":
		return
	if phase == "intro":
		if phase_f >= int(r["intro_f"]):
			phase = "fight"
			phase_f = 0
			_emit("fight", "", "")
		return
	if phase == "fight":
		round_left -= 1
		fight_f += 1
		round_fight_f += 1
		var down: bool = me.state == "down" or rival.state == "down"
		if down or round_left <= 0:
			var w: String = ""
			if rival.state == "down" and me.state != "down":
				w = "you"
			elif me.state == "down" and rival.state != "down":
				w = "rival"
			elif round_left <= 0:
				w = "you" if me.hull > rival.hull else ("rival" if rival.hull > me.hull else "")
			if w != "":
				score[w] += 1
			_emit("round_over", w, "", {"round": round_no})
			rounds_f.append(round_fight_f)
			phase = "round_over"
			phase_f = 0
			if w != "" and score[w] >= int(r["wins"]):
				phase = "match_over"
				winner = w
				_emit("match_over", w, "")
		return
	if phase == "round_over" and phase_f >= int(r["over_f"]):
		_new_round()


func _stat_frame() -> void:
	if phase == "fight" and cam.rival_in_frame:
		in_frame_f += 1


func _draw_bullets() -> void:
	for i: int in tracers.size():
		var mi: MeshInstance3D = tracers[i]
		if i < bullets.size():
			var b: Dictionary = bullets[i]
			var v: Vector3 = b["vel"]
			mi.visible = true
			mi.transform = Transform3D(Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT), b["pos"])
		else:
			mi.visible = false


func _plane_state(p) -> Dictionary:
	var fw: Vector3 = p.forward()
	return {"pos": [p.pos.x, p.pos.y, p.pos.z], "fwd": [fw.x, fw.y, fw.z], "yaw": p.yaw, "pitch": p.pitch, "bank": p.bank, "speed": p.speed,
		"hull": p.hull, "energy": p.energy, "state": p.state, "state_f": p.state_f, "stall": p.stall, "dodging": p.dodging(),
		"gun_cool": p.gun_cool, "wobble_f": p.wobble_f, "hit_f": p.hit_f, "buffered": p.buffered.duplicate(), "refused": p.refused,
		"refused_f": p.refused_f, "counts": p.counts.duplicate(), "turn_rate": p.turn_rate(p.speed)}


func _pack_state() -> Dictionary:
	return {"phase": phase, "phase_f": phase_f, "round": round_no, "round_left_f": round_left, "score": score.duplicate(), "winner": winner,
		"over": phase == "match_over", "level": level, "level_name": String(tune["levels"][level]["name"]), "drill": drill,
		"you": _plane_state(me), "rival": _plane_state(rival), "bullets": bullets.size(), "events": events.slice(maxi(0, events.size() - 40)),
		"stats": stats.duplicate(true), "cam": cam.state(), "in_frame_f": in_frame_f, "fight_f": fight_f, "rounds_f": rounds_f.duplicate(), "brain": pilot.plan}
