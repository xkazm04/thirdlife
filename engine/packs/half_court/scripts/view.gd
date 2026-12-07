extends RefCounted
## Half-court 3 v 3: what the player sees. Draws the simulation (sim.gd) every frame: the figures (TLRigs biped, driven
## here from the simulation's own speed and action), the ball, the hoop, the camera and the HUD. Reads the sim; never
## changes it. Also the visual defect checks, every frame, headless too: a foot under the court, two bodies through each
## other, a bone that changes length (a scale that is not 1), a pose that pops (a hand or a foot jumping in one frame).

var ctx
var sim
var tune: Dictionary
var rigs := {}
var gait_on := {}
var gait_v := {}
# an upper-body clip (a pass, a call) takes the legs from the gait above 0.8 m/s and its own legs below it, switching in
# one frame (TLRig): the speed told to the gait stays on the side it was on when the clip began, so a passer who slows
# through 0.8 m/s mid-pass keeps one pair of legs (no sole snap, no hand pop)
var upper_lock := {}
var told := {}
const UPPER_ONE_SHOTS := [&"hc_pass", &"hc_call"]
var lifted := {}
var limbs_now := {}
var measure := true             # the visual checks and the foot lift: off only headless with no bot (smoke, invariants idle)
var hud_cache := {}
const GAIT_ACCEL := 9.0
var last_act := {}
var ball_node: TLBall
var ball_hand: Node3D
var rim: Array = []
var board: Node3D
var board_at := Vector3.ZERO
var rim_shake := 0
var hud: TLHud
var ring: Node3D
var play_cam: Camera3D
var side_cam: Camera3D
var cam_x := 0.0
var cam_z := 0.0
var banner := ""
var banner_f := 0
var defects := {"foot_snap": 0, "foot_under": 0, "overlap": 0, "bone_scale": 0, "pop": 0, "frames": 0, "worst_pop": 0.0, "worst_foot": 0.0, "worst_overlap": 0.0}
var prev_sock := {}
var shown := {}
var seen_ev := -1
var legend_shown := ""
var arena


func setup(c, s, t: Dictionary) -> void:
	ctx = c
	sim = s
	tune = t
	measure = not ctx.headless or String(ctx.mode) == "bot"
	var court: Dictionary = tune["court"]
	TLKit.build_layout(ctx.read_json("venue.json"), ctx.root)
	arena = ctx.load_script("scripts/arena.gd").new()
	arena.setup(ctx, court)
	_court_lines()
	_hoop()
	var clips: Dictionary = ctx.read_json("clips.json")
	for p in sim.players:
		var rig: Node3D = TLRigs.build("biped", {"mode": "walk", "colors": {"top": "yellow" if p.team == "crew" else "cliff"}})
		rig.scale = Vector3.ONE * float(tune["body"]["scale"])
		rig.name = "Fig_" + p.id
		_teach(rig, clips)
		ctx.root.add_child(rig)
		rigs[p.id] = rig
		last_act[p.id] = ""
	ball_hand = Node3D.new()
	ball_hand.name = "BallHand"
	ctx.root.add_child(ball_hand)
	ball_node = TLBall.create({"radius": 0.12 * 1.3, "color": Color(1.0, 0.45, 0.05), "position": Vector3(0, 1, 8), "name": "Ball"})
	ctx.root.add_child(ball_node)
	ball_node.collision_layer = 0
	ball_node.collision_mask = 0
	ball_node.hold(ball_hand)
	ring = Node3D.new()
	ring.name = "YouRing"
	ctx.root.add_child(ring)
	for i in 16:
		var a := TAU * i / 16.0
		var seg := _paint_box(Vector3(TAU * 0.62 / 16.0 * 1.05, 0.012, 0.15), Vector3(cos(a) * 0.62, 0.025, sin(a) * 0.62), Color(0.62, 1.0, 0.66))
		seg.rotation.y = -a + PI * 0.5
		ring.add_child(seg)
	hud = TLHud.create()
	ctx.root.add_child(hud)
	# the house broadcast HUD (kernel 1.41, the owner's style of 7 Dec): one score bar top centre (sides in their jackets'
	# colours, the clock, the shot clock in the tab, the level chip), the keys of NOW in a strip, turbo only while it is
	# not full, the events as banners; nothing else on the court (docs/shifts/2026-12-07-day/lanes/fake/half_court-HUD.md)
	hud.score_bar([{"id": "crew", "name": "CREW", "color": "yellow"}, {"id": "quarry", "name": "QUARRY", "color": "cliff"}], {"clock": &"down"})
	_say("FIRST TO %d" % int(tune["rules"]["to"]), 180, {"place": &"top"})
	var cam: Dictionary = tune["camera"]
	play_cam = ctx.cameras.add_view(&"play", Vector3(0, float(cam["height"]), float(cam["distance"])), Vector3(0, float(cam["look_h"]), float(cam["look_z"])), float(cam["fov"]))
	side_cam = ctx.cameras.add_view(&"side", Vector3(9, 2.6, 6), Vector3(0, 1.4, 5), float(cam["side_fov"]))
	ctx.cameras.activate(&"play")


# drawn only: out of the physics space
func _paint_box(size: Vector3, at: Vector3, color: Color) -> Node3D:
	var b := TLBodies.make(&"box", size, "asphalt", {"position": at, "color": color, "track": false, "layer": 0, "mask": 0})
	b.process_mode = Node.PROCESS_MODE_DISABLED
	return b


func _court_lines() -> void:
	var c: Dictionary = tune["court"]
	var w := float(c["half_w"])
	var depth := float(c["depth"])
	var chalk := Color(0.92, 0.9, 0.84)
	for x in [-w, w]:
		ctx.root.add_child(_paint_box(Vector3(0.08, 0.02, depth), Vector3(x, 0.004, depth * 0.5), chalk))
	for z in [0.0, depth]:
		ctx.root.add_child(_paint_box(Vector3(w * 2.0, 0.02, 0.08), Vector3(0, 0.004, z), chalk))
	var h: Array = c["hoop"]
	# the arc: 1 point inside, 2 outside (drawn solid, so a player can see which side he stands)
	for i in 41:
		var ang := -1.5 + 3.0 * i / 40.0
		var p := Vector3(sin(ang), 0, cos(ang)) * float(c["arc"]) + Vector3(0, 0.006, h[2])
		if absf(p.x) < w - 0.05:
			var seg := _paint_box(Vector3(0.56, 0.02, 0.08), p, chalk)
			seg.rotation.y = ang
			ctx.root.add_child(seg)


func _hoop() -> void:
	var h: Array = tune["court"]["hoop"]
	board = TLBodies.make(&"box", Vector3(1.8, 1.05, 0.08), "wood", {"position": Vector3(0, float(h[1]) + 0.35, float(tune["court"]["board_z"])), "color": Color(0.85, 0.85, 0.82), "layer": 0, "mask": 0})
	ctx.root.add_child(board)
	board_at = board.position
	ctx.root.add_child(TLBodies.make(&"cylinder", Vector2(0.09, 3.2), "steel", {"position": Vector3(0, 1.6, float(tune["court"]["board_z"]) - 0.3), "layer": 0, "mask": 0}))
	var r := float(tune["court"]["rim_r"])
	for i in 14:
		var a := TAU * i / 14.0
		var seg := _paint_box(Vector3(0.12, 0.035, 0.035), Vector3(cos(a) * r, float(h[1]), float(h[2]) + sin(a) * r), Color(0.95, 0.4, 0.1))
		seg.rotation.y = -a + PI * 0.5
		ctx.root.add_child(seg)
		rim.append(seg)
	# the net: four white cords under the rim
	for i in 6:
		var a2 := TAU * i / 6.0
		var cord := _paint_box(Vector3(0.025, 0.42, 0.025), Vector3(cos(a2) * r * 0.8, float(h[1]) - 0.22, float(h[2]) + sin(a2) * r * 0.8), Color(0.95, 0.95, 0.95))
		ctx.root.add_child(cord)


# ---------------------------------------------------------------------------------------- the pose clips (data/clips.json)
func _teach(rig, clips: Dictionary) -> void:
	var have: PackedStringArray = rig.clips()
	var want := {
		"hc_dribble": ["dribble_stand", 0.0, 29.99, true, true],
		"hc_dribble_run": ["dribble_run", 0.0, 29.99, true, true],
		"hc_shot": ["jump_shot", 0.0, 58.0, false, false],
		"hc_dunk": ["jump_shot", [[0.0, 16.0], [200.0, 260.0]], 0.0, false, false],
		"hc_layup": ["layup", 0.0, 42.0, false, false],
		"hc_pass": ["chest_pass", 0.0, 22.0, false, true],
		"hc_block": ["swat", 0.0, 21.0, false, false, 2.0],
		"hc_steal": ["ball_steal", 0.0, 24.0, false, false],
		"hc_call": ["call_hand", 0.0, 24.0, false, true],
		"hc_fake": ["shoulder_dip", 0.0, 24.0, false, false],
	}
	for id in want:
		if have.has(id):
			continue
		var w: Array = want[id]
		var src: Dictionary = clips[w[0]]
		# one segment [lo, hi], or several [[lo, hi], ...] laid end to end (the dunk: the set, then the arms over the rim)
		var segs: Array = w[1] if w[1] is Array else [[w[1], w[2]]]
		var keys: Array = []
		var at := 0.0
		for sg in segs:
			for k in src["keys"]:
				if float(k[0]) >= float(sg[0]) and float(k[0]) <= float(sg[1]):
					keys.append([at + float(k[0]) - float(sg[0]), k[1]])
			at += float(sg[1]) - float(sg[0]) + 4.0
		var lo := 0.0
		var hi: float = at - 4.0
		if keys.is_empty():
			continue
		var slow: float = float(w[5]) if w.size() > 5 else 1.0
		var fn := func(t: float) -> Dictionary: return _sample(keys, t * 60.0 / slow)
		rig.add_clip(id, (hi - lo) * slow / 60.0, bool(w[3]), fn, bool(w[4]), false)


static func _sample(keys: Array, f: float) -> Dictionary:
	var lo: Array = keys[0]
	var hi: Array = keys[keys.size() - 1]
	for k in keys:
		if float(k[0]) <= f:
			lo = k
		else:
			hi = k
			break
	var w := 0.0
	if float(hi[0]) > float(lo[0]):
		w = smoothstep(0.0, 1.0, clampf((f - float(lo[0])) / (float(hi[0]) - float(lo[0])), 0.0, 1.0))
	var out := {}
	var a: Dictionary = lo[1]
	var b: Dictionary = hi[1]
	for bone in a.keys() + b.keys():
		if out.has(bone):
			continue
		var va: Array = a.get(bone, [0, 0, 0])
		var vb: Array = b.get(bone, [0, 0, 0])
		out[bone] = Vector3(va[0], va[1], va[2]).lerp(Vector3(vb[0], vb[1], vb[2]), w)
	return out


func _play(rig, clip: String) -> void:
	if clip == "" or rig.clips().has(clip):
		rig.play(StringName(clip), 0.08)


# ---------------------------------------------------------------------------------------- every frame
func tick(frame: int) -> void:
	var bodies: Array = []
	for p in sim.all_players:
		var rig: Node3D = rigs[p.id]
		if not sim.players.has(p):
			rig.visible = false
			continue
		rig.visible = true
		rig.position = Vector3(p.pos.x, p.y, p.pos.y)
		rig.rotation.y = p.face
		# the gait sees a walk only once it is one (above 0.7 m/s, kept down to 0.3): a body shuffling on its spot stands
		var moving: bool = p.vel.length() > (0.3 if gait_on.get(p.id, false) else 0.7)
		gait_on[p.id] = moving
		var want3 := Vector3(p.vel.x, 0, p.vel.y) if moving else Vector3.ZERO
		# the gait is told a speed in the figure's own frame that ramps (GAIT_ACCEL): the arms and the lean swing up and
		# settle instead of snapping, also while the figure turns
		var want_local: Vector3 = rig.basis.orthonormalized().inverse() * want3
		var local: Vector3 = gait_v.get(p.id, Vector3.ZERO)
		local = local.move_toward(want_local, GAIT_ACCEL / 60.0)
		gait_v[p.id] = local
		var grounded: bool = p.y <= 0.02
		# the pose is drawing only (never in the state): a headless run with no bot skips it (ctx.headless, API.md section 2)
		if rig.clip in UPPER_ONE_SHOTS:
			if not upper_lock.has(p.id):
				upper_lock[p.id] = (told.get(p.id, Vector3.ZERO) as Vector3).length() > 0.8
			if upper_lock[p.id] and local.length() < 0.85:
				local = (local.normalized() if local.length() > 0.01 else Vector3(0, 0, -1)) * 0.85
			elif not upper_lock[p.id] and local.length() > 0.75:
				local = local.normalized() * 0.75
		else:
			upper_lock.erase(p.id)
		told[p.id] = local
		if p.stop == 0 and measure:
			rig.set_locomotion(local, grounded)
			rig.tick(frame)
		_clip_for(p, rig)
		# the feet stay on the court: a crouching clip that would push a sole under it lifts the figure instead
		# the limbs are read for the foot lift (drawn) and the checks (tests): a headless run with no bot needs neither
		if not measure:
			bodies.append([p.id, rig.position])
			continue
		var limbs := _limbs(p.id, rig)
		limbs_now[p.id] = limbs
		var low := minf(limbs["LeftFoot"].y, limbs["RightFoot"].y) * float(tune["body"]["scale"])
		var lift: float = maxf(maxf(0.0, -(low + p.y)), float(lifted.get(p.id, 0.0)) - 0.015)
		lifted[p.id] = lift
		rig.position.y = p.y + lift
		bodies.append([p.id, rig.position])
	# the ball
	ball_hand.position = sim.ball
	ball_node.visible = sim.ball_state != "none"
	# the ring under you
	var you = sim.p_of("you")
	ring.position = Vector3(you.pos.x, 0, you.pos.y)
	_rim_and_events(frame)
	arena.tick(frame, sim.clock / 60.0, bodies)
	_hud(frame)
	_camera()
	if measure:
		_checks()


func _clip_for(p, rig) -> void:
	var key: String = p.act
	var mine: bool = sim.owner == p.id and sim.ball_state == "held"
	if p.act == "free" and mine:
		key = "dribble_run" if p.vel.length() > 1.0 else "dribble"
	if p.act == "down":
		key = "down_back" if p.data.get("fell_back", false) else "down_front"
	if p.act == "getup":
		key = "getup_back" if p.data.get("fell_back", false) else "getup_front"
	if key == last_act[p.id]:
		return
	last_act[p.id] = key
	match key:
		"dribble":
			_play(rig, "hc_dribble")
		"dribble_run":
			_play(rig, "hc_dribble_run")
		"gather", "air_shot":
			if rig.clip != &"hc_shot":
				_play(rig, "hc_shot")
		"layup":
			_play(rig, "hc_layup")
		"dunk_gather", "dunk":
			if rig.clip != &"hc_dunk":
				_play(rig, "hc_dunk")
		"crouch", "jump":
			if rig.clip != &"hc_block":
				_play(rig, "hc_block")
		"pass":
			_play(rig, "hc_pass")
		"steal":
			_play(rig, "hc_steal")
		"fake":
			_play(rig, "hc_fake")
		"shove":
			_play(rig, "body_check")
		"down_front":
			_play(rig, "fall_front")
		"down_back":
			_play(rig, "fall_back")
		"getup_front":
			_play(rig, "get_up_front")
		"getup_back":
			_play(rig, "get_up_back")
		"stagger":
			_play(rig, "hit_front")
		_:
			_play(rig, "")


func _rim_and_events(frame: int) -> void:
	for ev in sim.events:
		if int(ev["frame"]) < frame or shown.has(ev.hash()):
			continue
		if String(ev["kind"]) in ["drill", "match_start"]:
			prev_sock.clear()
			hud.clear_banners()
			if String(ev["kind"]) == "match_start":
				_say("FIRST TO %d" % int(tune["rules"]["to"]), 180, {"place": &"top"})
		shown[ev.hash()] = true
		var by = sim.p_of(String(ev["by"]))
		var at = Vector3(by.pos.x, 0, by.pos.y) if by else sim.ball
		arena.on_event(ev, at)
		match String(ev["kind"]):
			"make":
				# a basket stops play (the inbound): a centre banner in the scorer's colour, the score under it
				var side := String(by.team) if by else "crew"
				var sc: Dictionary = sim.score
				_say("SLAM!" if ev["data"].get("dunk", false) else "+%d" % int(ev["data"]["pts"]), 90, {"place": &"centre", "side": side,
					"priority": 3 if ev["data"].get("dunk", false) else 2, "sub": "%s %d : %d" % [side.to_upper(), int(sc[side]), int(sc[sim.other(side)])]})
				if ev["data"].get("dunk", false):
					rim_shake = 30
					ctx.cameras.shake(0.14, 14)
					TLVfx.burst("sparks", sim.hoop(), ctx.root, {"scale": 1.0})
					TLAudio.play("hit_metal", sim.hoop())
				TLAudio.play("cheer", sim.hoop(), -10.0)
			"block":
				_say("BLOCKED!", 60, {})
				ctx.cameras.shake(0.1, 10)
				TLAudio.play("hit_wood", sim.ball)
				TLVfx.burst("sparks", sim.ball, ctx.root, {"scale": 0.7})
			"steal", "intercept":
				_say("STEAL!", 45, {})
				TLAudio.play("hit_wood", sim.ball, -6.0)
			"shove":
				ctx.cameras.shake(0.12, 10)
				TLAudio.play("hit_wood", at, -3.0)
			"rim":
				rim_shake = 14
				TLAudio.play("hit_metal", sim.hoop(), -8.0)
			"bump":
				TLAudio.play("hit_wood", at, -10.0)
			"shot_clock":
				_say("SHOT CLOCK", 60, {"priority": 2})
			"out":
				_say("OUT", 45, {"priority": 2})
			"match_end":
				var w := String(ev["data"]["winner"])
				_say("%s WINS" % w.to_upper(), 0, {"place": &"centre", "side": w, "priority": 3,
					"sub": "%d : %d" % [int(sim.score[w]), int(sim.score[sim.other(w)])]})
			"sudden":
				_say("NEXT BASKET WINS", 0, {"place": &"top"})            # WP-01-10: a tie at the horn says what happens
	if shown.size() > 400:
		shown.clear()
	if rim_shake > 0:
		rim_shake -= 1
		var amp := 0.05 * rim_shake / 30.0 * (1.0 if rim_shake % 4 < 2 else -1.0)
		var y: float = float(tune["court"]["hoop"][1]) + amp
		for seg in rim:
			seg.position.y = y
		board.position = board_at + Vector3(amp * 0.6, amp * 0.3, 0)


# an event in words: the kit's banner (place, side, priority; frames 0 = held until a higher one or a new match), and the
# same words in view.state()["banner"] while they show (held ones as long as 600 frames, as before)
func _say(text: String, frames: int, opts: Dictionary) -> void:
	banner = text
	banner_f = frames if frames > 0 else 600
	opts["frames"] = frames
	hud.banner(text, opts)


func legend() -> String:
	# the meaning each key has NOW (a context key never hides what it does)
	var you = sim.p_of("you")
	if sim.over:
		if sim.winner == "crew" and sim.level < 2:     # WP-01-10: a win offers the next level
			return "ENTER: NEXT LEVEL (%s)   R: PLAY AGAIN   1 2 3: LEVEL" % String(tune["levels"][sim.level + 1]["name"])
		return "R: PLAY AGAIN   1 2 3: LEVEL"
	if sim.owner == "you" and sim.ball_state == "held":
		if not sim.cleared:
			return "TAKE IT PAST THE ARC    Q: PASS    SHIFT: TURBO"
		return "SPACE: SHOOT (let go at top; tap = fake)    SHIFT+SPACE near the rim: DUNK    Q: PASS"
	if sim.side == you.team:
		return "W A S D: MOVE    Q: CALL FOR THE BALL    SPACE: JUMP    SHIFT: TURBO"
	return "SPACE: JUMP TO BLOCK    Q: STEAL    SHIFT+Q: SHOVE    SHIFT: TURBO"


func _hud(frame: int) -> void:
	var sc: Dictionary = sim.score
	if _changed(&"crew", int(sc["crew"])):
		hud.set_score(&"crew", int(sc["crew"]))
	if _changed(&"quarry", int(sc["quarry"])):
		hud.set_score(&"quarry", int(sc["quarry"]))
	var left := maxi(0, int(float(tune["rules"]["time_s"]) * 60.0) - sim.clock) / 60
	if _changed(&"clock", left):
		hud.set_clock_frames(left * 60, &"down")
	# the shot clock in the tab under the clock while a side has the ball; nothing between possessions
	var shot := ceili(maxf(0.0, sim.shot_clock) / 60.0)
	var period: String = "SHOT %d" % shot if sim.ball_state in ["held", "pass"] else ""
	if _changed(&"period", period):
		hud.set_period(period)
	var lv := String(tune["levels"][clampi(sim.level, 0, 2)]["name"])
	if _changed(&"level", lv):
		hud.set_level(lv)
	# turbo only while the bar is not full (hidden until it matters)
	var e: float = sim.p_of("you").energy
	var t: float = snappedf(e, 0.05) if e < 0.995 else -1.0
	if _changed(&"turbo", t):
		hud.set_status(&"turbo", {"label": "TURBO", "frac": t} if t >= 0.0 else {})
	# the keys of NOW: the strip's rows are re-called when the meaning of a key changes (legend() names the context; the
	# level keys are a row while they work); view.state()["legend"] keeps the one-line words the tests read
	var l := legend()
	var open: bool = sim.levels_open() and sim.drill == "" and not sim.over
	var moved := _changed(&"legend", l)
	if _changed(&"open", open) or moved:
		legend_shown = l
		# until the kit keeps the card's full list apart from the strip's current rows (hudkit polish, 7 Dec), the full
		# key list goes to both: the pause card must name every key (selftest 894); _strip_rows() is kept for that round
		hud.set_controls(_full_rows(open), {"strip": true, "rows_max": 6})
	if banner_f > 0:
		banner_f -= 1
		if banner_f == 0:
			banner = ""


func _changed(id: StringName, v: Variant) -> bool:
	if hud_cache.has(id) and hud_cache[id] == v:
		return false
	hud_cache[id] = v
	return true


# every key of the game (the pause card names them all); the level keys first while they work
func _full_rows(levels_open: bool) -> Array:
	var rows: Array = [[[&"level_1", &"level_2", &"level_3"], "level"]] if levels_open else []
	rows.append_array([[[&"up", &"left", &"down", &"right"], "move"], [&"shoot", "shoot, tap: fake; jump"], [[&"turbo", &"shoot"], "dunk"],
		[&"pass", "pass, call, steal"], [[&"turbo", &"pass"], "shove"], [&"turbo", "turbo"], [&"rematch", "play again"], [&"next", "next level"]])
	return rows


# the strip's rows for the context legend() names: [action or [actions], what it does now]
func _strip_rows(levels_open: bool) -> Array:
	var you = sim.p_of("you")
	var move := [&"up", &"left", &"down", &"right"]
	var lv := [&"level_1", &"level_2", &"level_3"]
	var rows: Array = []
	if sim.over:
		if sim.winner == "crew" and sim.level < 2:
			rows.append([&"next", "next level: %s" % String(tune["levels"][sim.level + 1]["name"])])
		rows.append_array([[&"rematch", "play again"], [lv, "level"]])
	elif sim.owner == "you" and sim.ball_state == "held":
		if not sim.cleared:
			rows.append_array([[move, "past the arc"], [&"pass", "pass"], [&"turbo", "turbo"]])
		else:
			rows.append_array([[&"shoot", "shoot, tap: fake"], [[&"turbo", &"shoot"], "dunk"], [&"pass", "pass"]])
	elif sim.side == you.team:
		rows.append_array([[move, "move"], [&"pass", "call for the ball"], [&"shoot", "jump"], [&"turbo", "turbo"]])
	else:
		rows.append_array([[&"shoot", "jump to block"], [&"pass", "steal"], [[&"turbo", &"pass"], "shove"], [&"turbo", "turbo"]])
	if levels_open:
		rows.append([lv, "level"])
	return rows


func _camera() -> void:
	# the broadcast view keeps its angle and slides after the play: across with you and the ball, and in depth so that
	# you are never under the camera's lower edge (the first possession starts at the top of the court)
	var cam: Dictionary = tune["camera"]
	var you = sim.p_of("you")
	var lim := float(cam["slide_max"])
	var want := clampf((you.pos.x + sim.ball.x) * 0.5 * float(cam["slide"]) * 2.0, -lim, lim)
	cam_x = lerpf(cam_x, want, 1.0 / float(cam["lag_f"]))
	var want_z := clampf(maxf(you.pos.y, sim.ball.z) - float(cam["keep_z"]), 0.0, float(cam["slide_z_max"]))
	cam_z = lerpf(cam_z, want_z, 1.0 / float(cam["lag_f"]))
	play_cam.look_at_from_position(Vector3(cam_x, float(cam["height"]), float(cam["distance"]) + cam_z), Vector3(cam_x, float(cam["look_h"]), float(cam["look_z"]) + cam_z))
	var mid := Vector3((you.pos.x + sim.ball.x) * 0.5, 0, (you.pos.y + sim.ball.z) * 0.5)
	side_cam.look_at_from_position(mid + Vector3(float(cam["side_dist"]), float(cam["side_h"]), 0), mid + Vector3(0, 1.4, 0))


# ---------------------------------------------------------------------------------------- the visual defect checks
func _checks() -> void:
	defects["frames"] += 1
	var r := float(tune["body"]["radius"])
	var ps: Array = sim.players
	for i in ps.size():
		for j in range(i + 1, ps.size()):
			var a = ps[i]
			var b = ps[j]
			var gap: float = a.pos.distance_to(b.pos) - 2.0 * r
			if gap < -0.02:
				defects["overlap"] += 1
				_where("overlap", a, rigs[a.id], gap, b.id + ":" + b.act)
				defects["worst_overlap"] = minf(float(defects["worst_overlap"]), snappedf(gap, 0.001))
	for p in ps:
		var rig: Node3D = rigs[p.id]
		if not rig.scale.is_equal_approx(Vector3.ONE * float(tune["body"]["scale"])):
			defects["bone_scale"] += 1
		# the pose as drawn this frame (after the foot lift), from the limbs read once in tick()
		var now: Dictionary = limbs_now.get(p.id, {})
		if now.is_empty():
			continue
		for s in ["LeftFoot", "RightFoot"]:
			var g: Vector3 = rig.global_transform * now[s]
			if g.y < -0.03:
				defects["foot_under"] += 1
				_where("foot_under", p, rig, g.y)
				defects["worst_foot"] = minf(float(defects["worst_foot"]), snappedf(g.y, 0.001))
		# a pop is a limb whose motion changes at once: the second difference of its place over three frames
		var before: Dictionary = prev_sock.get(p.id, {})
		var before2: Dictionary = prev_sock.get(p.id + "#2", {})
		for s in now:
			if before.has(s) and before2.has(s):
				var jerk: float = (now[s] - before[s] * 2.0 + before2[s]).length() * float(tune["body"]["scale"])
				if jerk > POP:
					# a sole that steps fast is the kernel gait's footstep planner (reported as foot_snap, not gated here)
					var kind: String = "foot_snap" if String(s).ends_with("Foot") else "pop"
					defects[kind] = int(defects.get(kind, 0)) + 1
					_where(kind, p, rig, jerk, s)
				defects["worst_pop"] = maxf(float(defects["worst_pop"]), snappedf(jerk, 0.001))
		prev_sock[p.id + "#2"] = before
		prev_sock[p.id] = now


# the limbs straight from the skeleton (a bone attachment updates a frame late, which reads as a pop that is not there):
# the soles, the hands and the head in the rig's own space
var skel := {}
## a pop: a limb's speed changing by more than POP metres a frame within one frame (27 m/s). The kernel biped's own gait
## reaches 0.2-0.43 when it starts and stops (measured, PROOF step 1): that is the rig's, reported, not hidden here.
const POP := 0.45
const LIMBS := {"LeftFoot": Vector3(-0.11, 0.0, 0.0), "RightFoot": Vector3(0.11, 0.0, 0.0), "LeftHand": Vector3(-0.29, 0.845, -0.03), "RightHand": Vector3(0.29, 0.845, -0.03), "Head": Vector3(0, 1.75, 0)}

func _limbs(id: String, rig: Node3D) -> Dictionary:
	if not skel.has(id):
		var sk: Skeleton3D = rig.find_child("Skeleton3D", true, false) as Skeleton3D
		var idx := {}
		for b in LIMBS:
			var i := sk.find_bone(b)
			idx[b] = [i, LIMBS[b] - sk.get_bone_global_rest(i).origin]
		skel[id] = {"sk": sk, "idx": idx}
	var e: Dictionary = skel[id]
	var sk2: Skeleton3D = e["sk"]
	var rel: Transform3D = rig.global_transform.affine_inverse() * sk2.global_transform
	var out := {}
	for b in LIMBS:
		var it: Array = e["idx"][b]
		out[b] = rel * (sk2.get_bone_global_pose(int(it[0])) * Vector3(it[1]))
	return out


func _where(kind: String, p, rig, v: float, limb: String = "") -> void:
	var w: Array = defects.get("where", [])
	var n := 0
	for x in w:
		if x[0] == kind:
			n += 1
	if n < 40:
		w.append([kind, sim.frame, p.id, p.act, String(rig.clip), snappedf(v, 0.001), limb, snappedf(p.vel.length(), 0.01)])
	defects["where"] = w


func state() -> Dictionary:
	var figs := {}
	for p in sim.players:
		var rig: Node3D = rigs[p.id]
		var h: Node3D = rig.socket(&"hand_r")
		var hl: Vector3 = rig.to_local(h.global_position) if h else Vector3.ZERO
		figs[p.id] = {"clip": String(rig.clip), "hand": [snappedf(hl.x, 0.001), snappedf(hl.y, 0.001), snappedf(hl.z, 0.001)]}
	return {"defects": defects.duplicate(), "legend": legend_shown, "banner": banner if banner_f > 0 else "", "figs": figs}
