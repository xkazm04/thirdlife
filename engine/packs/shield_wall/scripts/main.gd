extends Node
## Shield wall: two against two in a walled ring (For Honor's Brawl: 2 v 2, no respawn, first to 3 rounds), on the house
## duel's melee core copied whole (engine/packs/duel: fighter.gd, contact.gd, feel.gd, brain.gd). You and your mate
## (the crew, blue) against two raiders. Every fighter carries a shield: the guard covers his front only, so the foe you
## turn your back on lands. Built by hand on the night of 29-30 Nov 2026 (lane G-shield, hockey's stair).
## Order inside a live frame: input -> locks -> each mind (a fighter in a hit-stop keeps his counters) -> every fighter
## advances and acts from his buffer -> contacts (every pair of foes, the locked pairs first) -> bodies move -> round
## checks. Drills (data/drills.json, the contact bots) fight one against one: the mate and the second raider are benched.

var ctx
var tune: Dictionary
var moves: Dictionary
var rivals: Dictionary
var drills: Dictionary = {}
var feel
var contact
var show
var lessons = null                     ## (the duel's sparring lessons are not ported: the brain asks for them)
var fighter_lib
var arms_lib = null
var you
var mate
var rival                              ## your lock (the HUD's right side, the camera's two-shot, the drills' rival)
var fighters: Array = []               ## the four in play: you, mate, the two raiders
var raiders: Array = []
var pool: Dictionary = {}              ## archetype key -> raider fighter (bodies out of the tree when not fighting)
var brains: Dictionary = {}            ## fighter id -> mind (brain.gd)
var match_rules: TLRules
var round_rules: TLRules
var wins: Dictionary = {"crew": 0, "raiders": 0}
var phase: String = "intro"            ## intro | fight | round_end | match_end
var phase_t: int = 0
var round_no: int = 1
var level: int = 0
var crowd_level: float = 0.0
var drill: Dictionary = {}
var drill_t: int = 0
var drill_release: int = -1
var drill_wait: Array = []
var lock_hold: int = 0                 ## frames a TAB lock is kept against the soft lock
var lock_switches: int = 0
var round_log: Array = []
var match_log: Array = []
var hitstop_frames: int = 0
var fight_frames: int = 0
var spacing: Dictionary = {}
var causes: Dictionary = {}
var cause_log: Array = []
var metrics: Dictionary = {}
var first_minute: Dictionary = {}
var lead_changes: int = 0
var last_ko = null
var fallen: Dictionary = {}            ## fighter id -> true once he is KO this round
var probe                              ## scripts/probe.gd: the eye's tests every frame
var locks                              ## scripts/locks.gd
var drill_kit                          ## scripts/drills.gd
var probe_on: bool = false             ## the eye's tests run (a bot presses the keyless action probe; a person never does)
var gym: bool = false                  ## the gym (step 1): you alone, nobody else in the tree


func _pack_setup(c) -> void:
	ctx = c
	tune = ctx.read_json("tuning.json")
	moves = ctx.read_json("moves.json")
	rivals = ctx.read_json("rivals.json")
	drills = ctx.read_json("drills.json")
	var built: Dictionary = TLKit.build_layout(ctx.read_json("venue.json"), ctx.root)
	if not built["ok"]:
		push_error("venue.json does not build: %s" % "; ".join(built["errors"]))
	feel = ctx.load_script("scripts/feel.gd").new()
	feel.setup(ctx)
	fighter_lib = ctx.load_script("scripts/fighter.gd")
	contact = ctx.load_script("scripts/contact.gd").new()
	contact.setup(self)
	locks = ctx.load_script("scripts/locks.gd").new()
	locks.g = self
	drill_kit = ctx.load_script("scripts/drills.gd").new()
	drill_kit.g = self
	if ctx.root.has_meta(&"duel_arms"):
		arms_lib = ctx.load_script(str(ctx.root.get_meta(&"duel_arms")))
	for a: Array in [[&"up", [KEY_W]], [&"down", [KEY_S]], [&"left", [KEY_A]], [&"right", [KEY_D]], [&"roll", [KEY_SHIFT]],
			[&"bash", [KEY_E]], [&"lock", [KEY_TAB]], [&"restart", [KEY_R]], [&"view", [KEY_V]], [&"next", [KEY_ENTER]]]:
		ctx.input.declare(a[0], a[1])
	ctx.input.declare(&"light", [KEY_J], [MOUSE_BUTTON_LEFT])
	ctx.input.declare(&"heavy", [KEY_K], [MOUSE_BUTTON_RIGHT])
	ctx.input.declare(&"block", [KEY_SPACE, KEY_L])
	for d: Dictionary in drills["drills"]:
		ctx.input.declare(StringName("drill_" + str(d["id"])), [])
	for i in range(4):
		ctx.input.declare(StringName("level_%d" % i), [])
	ctx.input.declare(&"gym", [])
	ctx.input.declare(&"probe", [])          # the eye's tests (scripts/probe.gd) run from the frame a bot presses this
	for clip: String in ["strike", "strike_heavy", "body_check", "block", "roll"]:
		ctx.input.declare(StringName("scan_" + clip), [])   # the gym's clip scan (scripts/probe.gd scan)
	you = _make_fighter("you", tune["player"], "crew")
	mate = _make_fighter("mate", rivals["crew"]["mate"], "crew")
	for key: String in rivals["rivals"]:
		var conf: Dictionary = (rivals["rivals"][key] as Dictionary).duplicate(true)
		conf["key"] = key
		pool[key] = _make_fighter(key, conf, "raiders")
		ctx.root.remove_child(pool[key].body)
	level = clampi(int(tune["level"]), 0, rivals["levels"].size() - 1)
	match_rules = TLRules.create(tune["rules"])
	ctx.root.add_child(match_rules)
	_line_up()
	show = ctx.load_script("scripts/show.gd").new()
	show.setup(self)
	show.hud.set_controls([[[&"up", &"left", &"down", &"right"], "move"], [&"light", "light strike"], [&"heavy", "heavy strike (hold: red)"],
		[&"block", "shield (tap: parry)"], [&"roll", "roll"], [&"bash", "bash"], [&"lock", "change foe"], [&"view", "camera"],
		[&"restart", "new match"], [&"next", "next level, after a won match"]], {"strip": true, "rows_max": 8, "strip_rows": [[[&"up", &"left", &"down", &"right"], "move"],
		[&"light", "light"], [&"heavy", "heavy"], [&"block", "shield"], [&"roll", "roll"], [&"bash", "bash"], [&"lock", "foe"]]})   # WP-10-05: the card keeps every key, the strip the fight's (1.42)
	_offer_levels()
	probe = ctx.load_script("scripts/probe.gd").new()
	probe.setup(self)


func _make_fighter(fid: String, conf: Dictionary, side: String):
	var sc: float = float(conf.get("scale", 1.0))
	var body: TLBiped = TLBiped.create({"position": Vector3(0, 0.05, 0), "facing": 0.0, "name": "Fighter_" + fid, "body_scale": sc,
		"rig_params": {"colors": conf["colors"], "prop": "none", "headgear": "none", "backpack": false, "scale": sc, "expression": "focus"}})
	body.turn_rate = 0.0
	body.accel = float(tune["move"]["accel"])
	body.get_up_frames = int(moves["getup"]["frames"])
	ctx.root.add_child(body)
	if body.rig != null:                    # the rig's opt-in feel (engine/rigs/RIGS.md, G-shield): no pops, soles on the floor
		for k: String in tune["rig"]["params"]:
			body.rig.set_param(StringName(k), tune["rig"]["params"][k])
	var f = fighter_lib.new()
	f.setup(ctx, fid, body, conf, moves, tune, feel)
	f.side = side
	if arms_lib != null and body.rig != null:
		for k: String in conf.get("arms", []):
			var arm: Node3D = arms_lib.attach(body.rig, k)
			if arm != null and k == "shield":
				f.shield = arm
			if arm != null and f.tip == null and arm.has_node("Tip"):
				f.tip = arm.get_node("Tip")
	return f


## The level's two raiders join the ring; the rest of the pool leaves it. Everyone's mind is made new.
func _line_up() -> void:
	var lv: Dictionary = rivals["levels"][level]
	for f in raiders:
		_bench(f, true)
	raiders = []
	for key: String in lv["raiders"]:
		raiders.append(pool[key])
	fighters = [you, mate] + raiders
	for f in fighters:
		_bench(f, false)
	brains = {}
	var mb = ctx.load_script("scripts/brain.gd").new()
	brains["mate"] = mb
	for f in raiders:
		brains[f.id] = ctx.load_script("scripts/brain.gd").new()
	locks.lock_all(true)
	mb.setup(self, mate, mate.foe, mate.cfg, rivals["tiers"][str(rivals["crew"]["mate_tier"])])
	for f in raiders:
		var tier: String = str(lv["tier"])
		f.cfg["tier_id"] = tier
		brains[f.id].setup(self, f, f.foe, f.cfg, rivals["tiers"][tier])
	rival = you.foe


func _bench(f, on: bool) -> void:
	f.in_play = not on
	if on:
		feel.clear(f)
		feel.leave(f)
		if f.body.is_inside_tree():
			ctx.root.remove_child(f.body)
	else:
		if not f.body.is_inside_tree():
			ctx.root.add_child(f.body)
		feel.join(f)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for f in pool.values():
			if is_instance_valid(f.body) and not f.body.is_inside_tree():
				f.body.free()
		for f in [you, mate]:
			if f != null and is_instance_valid(f.body) and not f.body.is_inside_tree():
				f.body.free()


func level_name() -> String:
	return str(rivals["levels"][level]["name"])



func _pack_start() -> void:
	match_rules.start()
	_start_round()


func _spot(f) -> Array:
	var key: String = f.id if f.side == "crew" else "r%d" % (raiders.find(f) + 1)
	return tune["spots"][key]


func _start_round() -> void:
	if round_rules != null:
		ctx.root.remove_child(round_rules)
		round_rules.queue_free()
	round_rules = TLRules.create({"sides": tune["rules"]["sides"], "time_limit_seconds": int(tune["rounds"]["seconds"])})
	ctx.root.add_child(round_rules)
	for f in fighters:
		if not gym:
			_bench(f, false)
		feel.clear(f)
		f.reset_round()
		var s: Array = _spot(f)
		f.body.place(Vector3(float(s[0]), 0.05, float(s[1])), float(s[2]))
		f.facing = float(s[2])
		f.foe = null
	locks.lock_all(true)
	for id: String in brains:
		brains[id].reset_round()
	causes = {}
	last_ko = null
	fallen = {}
	phase = "intro"
	phase_t = 0
	show.snap_camera()
	if probe != null:
		probe.cut()
	show.banner("ROUND %d" % round_no if round_no > 1 else "%s\nTWO AGAINST TWO" % level_name(), int(tune["rounds"]["intro_frames"]), "", &"centre", 3,
		"LEVEL %d · %s" % [level + 1, level_name()] + ("  ·  TWO AGAINST TWO" if round_no == 1 else ""), "ROUND %d" % round_no)   # the bar's title fits; the level's name in the sub


## --- frames ---------------------------------------------------------------------------------------------------------
func _pack_tick(frame: int) -> void:
	_meta_input()
	phase_t += 1
	match phase:
		"intro":
			_idle_bodies()
			if phase_t >= int(tune["rounds"]["intro_frames"]):
				phase = "fight"
				phase_t = 0
				round_rules.start()
				show.banner("FIGHT!", 30, "", &"top", 3)
				if round_no == 1:
					show.hint_left = maxi(show.hint_left, int(tune["hand_hint"]))   # the keys stay on screen through the first fight
		"fight":
			_fight(frame)
		"round_end":
			_idle_bodies(true)
			if phase_t >= int(tune["rounds"]["end_frames"]):
				_after_round()
		"match_end":
			_idle_bodies(true)
	show.tick()
	if probe_on:
		probe.tick()


func _meta_input() -> void:
	var inp = ctx.input
	if inp.just_pressed(&"view"):
		show.next_view()
	if inp.just_pressed(&"restart") or (phase == "match_end" and inp.just_pressed(&"next")):
		var advance: bool = phase == "match_end" and match_rules.winner == "crew" and inp.just_pressed(&"next")
		_restart_match(mini(level + 1, rivals["levels"].size() - 1) if advance else level)
	for i in range(rivals["levels"].size()):
		if inp.just_pressed(StringName("level_%d" % i)):
			_restart_match(i)
	if inp.just_pressed(&"probe"):
		probe_on = true
	if inp.just_pressed(&"gym"):
		_start_gym()
	for clip: String in ["strike", "strike_heavy", "body_check", "block", "roll"]:
		if gym and inp.just_pressed(StringName("scan_" + clip)):
			probe.scan(clip)
	for d: Dictionary in drills["drills"]:
		if inp.just_pressed(StringName("drill_" + str(d["id"]))):
			drill_kit.start(d)


func _restart_match(lv: int) -> void:
	var was: bool = gym or drill.size() > 0 or fighters.size() != 4
	gym = false
	if lv != level or was:
		level = lv
		_line_up()
		_offer_levels()
	wins = {"crew": 0, "raiders": 0}
	ctx.root.remove_child(match_rules)
	match_rules.queue_free()
	match_rules = TLRules.create(tune["rules"])
	ctx.root.add_child(match_rules)
	match_rules.start()
	round_no = 1
	round_log = []
	cause_log = []
	metrics = {}
	first_minute = {}
	lead_changes = 0
	drill = {}
	_start_round()


## The gym (stair step 1): you alone in the ring under the play camera; nobody else is in the tree.
func _start_gym() -> void:
	gym = true
	drill = {}
	for f in fighters:
		if f != you:
			_bench(f, true)
	fighters = [you]
	brains = {}
	_start_round()
	phase = "fight"
	round_rules.start()
	show.banner("", 1)
	probe.reset()


func _read_player() -> void:
	var inp = ctx.input
	you.walk = Vector2(inp.axis(&"left", &"right"), inp.axis(&"down", &"up"))
	you.block_held = inp.pressed(&"block")
	you.heavy_held = inp.pressed(&"heavy")
	if inp.just_pressed(&"block"):
		you.press("block")
	for a0: StringName in [&"light", &"heavy", &"bash", &"block", &"roll", &"up", &"down", &"left", &"right"]:
		if probe_on and inp.just_pressed(a0) and you.can_act() and feel.stop_left(you) == 0:
			probe.pressed(String(a0))
	for a: StringName in [&"light", &"heavy", &"bash"]:
		if inp.just_pressed(a):
			you.press(String(a))
			if you.can_act():
				metrics["press_f"] = ctx.frame
	if inp.just_pressed(&"roll"):
		var fwd: Vector3 = you.to_foe()
		var right := Vector3(-fwd.z, 0.0, fwd.x)
		var dir: Vector3 = right * you.walk.x + fwd * you.walk.y
		you.roll_dir = dir.normalized() if dir.length() > 0.2 else -fwd
		you.press("roll")


func _fight(frame: int) -> void:
	_read_player()
	locks.lock_all()
	contact.watch_walls(fighters)
	var held: Array = []
	for f in fighters:
		held.append(feel.stop_left(f) > 0)
	if not held.has(false):
		hitstop_frames += 1
	if drill.is_empty() or bool(drill.get("mind", false)):
		for i in range(fighters.size()):
			var f = fighters[i]
			if brains.has(f.id) and not held[i] and f.foe != null and f.st != "KO":
				brains[f.id].tick(frame)
			elif brains.has(f.id) and (f.foe == null or f.st == "KO"):
				f.walk = Vector2.ZERO
				f.block_held = false
	if not drill.is_empty():
		drill_kit.rival_tick()
	fight_frames += 1
	if you.foe != null:
		var gap: float = you.dist()
		spacing["frames"] = int(spacing.get("frames", 0)) + 1
		spacing["sum"] = float(spacing.get("sum", 0.0)) + gap
		if gap < 1.3:
			spacing["close"] = int(spacing.get("close", 0)) + 1
		spacing["min"] = minf(float(spacing.get("min", 99.0)), gap)
	for i in range(fighters.size()):
		if not held[i]:
			fighters[i].advance(frame)
	for i in range(fighters.size()):
		if not held[i]:
			fighters[i].try_act()
	contact.decide_all(fighters)
	for f in fighters:
		if f.st == "KO" and f.body.down_frames_left() < 60:
			feel.down(f, int(tune["rounds"]["ko_lie"]), Vector3.ZERO)   # he lies on while the round runs (the kernel's lie is kept short: a round restart does not stand him up)
	for f in fighters:
		if f.st == "KO" and not fallen.has(f.id):
			fallen[f.id] = true                        # out for the round: he lies where he fell, nobody pushes him along
			last_ko = f
			feel.leave(f)
	for i in range(fighters.size()):
		if not held[i]:
			fighters[i].drive()
	_drain_events()
	_round_checks()


func _drain_events() -> void:
	for f in fighters:
		for e: Array in f.events:
			if f == you and str(e[0]) == "windup" and metrics.has("press_f"):
				metrics["feedback_f"] = maxi(int(metrics.get("feedback_f", 0)), ctx.frame - int(metrics["press_f"]))
				metrics.erase("press_f")
			show.on_event(f, e)
		f.events = []


## Every hit you take is filed under a cause (the duel's rule): a hit from the foe you were not facing is "flank".
func note_hit(att, def, d0: String, mv: String, dmg: float) -> void:
	if att == you:
		metrics["hit_min"] = minf(float(metrics.get("hit_min", 1000.0)), dmg)
		metrics["hit_max"] = maxf(float(metrics.get("hit_max", 0.0)), dmg)
		return
	if def != you:
		return
	var id: String = mv
	if att != you.foe:
		id = "flank"
	elif d0 == "WINDUP":
		id = "traded"
	elif d0 == "RECOVERY" and you.whiffed:
		id = "whiff"
	elif d0 == "PARRY_WHIFF":
		id = "early_parry"
	elif d0 in ["GUARDBROKEN", "WALLSPLAT"]:
		id = "guard_broken"
	elif d0 == "ROLL" or d0 == "DODGE":
		id = "roll_end"
	var c: Array = causes.get(id, [0, 0.0])
	causes[id] = [int(c[0]) + 1, float(c[1]) + dmg]


func _loss_line() -> String:
	var top: String = ""
	for k: String in causes:
		if top == "" or float(causes[k][1]) > float(causes[top][1]):
			top = k
	if top == "":
		return ""
	var tips: Dictionary = ctx.read_json("causes.json")
	var t: Dictionary = tips["causes"].get(top, tips["causes"]["light"])
	cause_log.append([round_no, top, int(causes[top][0]), snappedf(float(causes[top][1]), 0.1), causes.duplicate(true)])
	return "WHAT BEAT YOU: %s (%d hits, %d damage)\n%s" % [str(t["name"]), int(causes[top][0]), roundi(float(causes[top][1])), str(t["answer"])]


func first_minute_note(kind: String, att, def, d0: String) -> void:
	if round_no != 1 or round_rules == null or round_rules.total_frames > 3600 or not drill.is_empty():
		return
	var k: String = ""
	if def == you and kind.find("block") >= 0:
		k = "blocked"
	elif def == you and kind.find("parried") >= 0:
		k = "parried"
	elif att == you and d0 in ["REBOUND", "PARRIED", "GUARDBROKEN", "WALLSPLAT", "STAGGER", "BROKEN", "TAUNT", "TELL"]:
		k = "punished"
	elif att == you and kind.begins_with("bash"):
		k = "bashed"
	elif def == you and (kind.begins_with("hit") or kind == "ko" or kind == "knockdown"):
		k = "hit_taken"
	elif att == you and (kind.begins_with("hit") or kind == "ko"):
		k = "hit_landed"
	if k != "":
		first_minute[k] = int(first_minute.get(k, 0)) + 1


func crowd(_f, why: String) -> void:
	crowd_level = minf(12.0, crowd_level + float(tune["crowd"].get(why, 1)))


func _side_alive(side: String) -> Array:
	var out: Array = []
	for f in fighters:
		if f.side == side and f.in_play and f.st != "KO":
			out.append(f)
	return out


func _side_share(side: String) -> float:
	var hp: float = 0.0
	var mx: float = 0.0
	for f in fighters:
		if f.side == side and f.in_play:
			hp += maxf(f.hp, 0.0)
			mx += f.hp_max
	return hp / maxf(mx, 1.0)


func _round_checks() -> void:
	if gym:
		return
	var winner: String = ""
	var reason: String = ""
	var crew_up: int = _side_alive("crew").size()
	var raid_up: int = _side_alive("raiders").size()
	if raid_up == 0:
		winner = "crew"
		reason = "ko"
	elif crew_up == 0:
		winner = "raiders"
		reason = "ko"
	elif round_rules.is_over():
		var d: float = _side_share("crew") - _side_share("raiders")
		if crew_up != raid_up:
			d = float(crew_up - raid_up)
		winner = "crew" if d > 0.0 else ("raiders" if d < 0.0 else "")
		reason = "time"
	if reason == "":
		return
	round_rules.finish(winner, reason)
	if reason == "ko" and last_ko != null and tune["ko"]["frames"] > 0:
		show.ko_moment(last_ko)
	round_log.append([winner, reason, round_rules.total_frames, snappedf(you.hp, 0.1), snappedf(mate.hp, 0.1),
		snappedf(_side_share("crew"), 0.001), snappedf(_side_share("raiders"), 0.001), crew_up, raid_up])
	var why: String = ""
	if winner == "raiders":
		why = _loss_line()
	if winner != "":
		wins[winner] = int(wins[winner]) + 1
		match_rules.add_score(winner)
	phase = "round_end"
	phase_t = 0
	var word: String = "ROUND TO THE CREW" if winner == "crew" else ("ROUND TO THE RAIDERS" if winner == "raiders" else "DRAW")
	show.banner(("TIME - " if reason == "time" else "") + word, 120, "yellow" if winner == "crew" else "hazard_red", &"centre", 4, show.say(why))
	if why != "":
		show.cue(why, int(tune["rounds"]["end_frames"]) + int(tune["rounds"]["intro_frames"]), "", "", false)   # the round banner says it
	TLAudio.play(&"cheer" if winner == "crew" else &"horn")
	if not drill.is_empty():
		drill = {}


func _after_round() -> void:
	if match_rules.is_over() or round_no >= int(tune["rounds"]["max_rounds"]):
		phase = "match_end"
		phase_t = 0
		if not match_rules.is_over():
			match_rules.finish(match_rules.leader(), "rounds")
		match_log.append([level, match_rules.winner, wins.duplicate(), round_log.duplicate()])
		var won: bool = match_rules.winner == "crew"
		show.banner(("THE CREW WINS %d-%d" % [wins["crew"], wins["raiders"]] if won else "THE RAIDERS WIN %d-%d" % [wins["raiders"], wins["crew"]])
			+ "\nR: again%s" % ("    ENTER: next level" if won and level < rivals["levels"].size() - 1 else ""), 0, "yellow" if won else "hazard_red", &"centre", 5)
		return
	round_no += 1
	_start_round()


func _idle_bodies(winner_cheers: bool = false) -> void:
	for f in fighters:
		f.walk = Vector2.ZERO
		f.block_held = false
		if winner_cheers and f.slide_i < f.slide_n:
			f.drive()
			continue
		if feel.owns_body(f):
			continue
		f.body.move(Vector3.ZERO)
		f.body.velocity.x = 0.0
		f.body.velocity.z = 0.0
		if winner_cheers and phase_t == 30 and f.st != "KO" and f.rig != null and round_log.size() > 0 and str(round_log[-1][0]) == f.side:
			f.body.play_clip(&"cheer")
			f.anim_clip = &""


func _snap(f) -> Dictionary:
	var s: Dictionary = f.snapshot()
	s["id"] = f.id
	s["side"] = f.side
	s["foe"] = f.foe.id if f.foe != null else ""
	s["in_play"] = f.in_play
	return s


## What the screen says now (show.gd): the banner, the cue, whether the key line is up; counts of each shown.
func _screen() -> Dictionary:
	if show == null:
		return {}
	var out: Dictionary = show.shown.duplicate()
	out["keys"] = show.hint_left > 0
	return out


func _pack_state() -> Dictionary:
	var lst: Array = []
	for f in fighters:
		lst.append(_snap(f))
	var b = brains.get(rival.id) if rival != null else null
	return {"phase": phase, "phase_t": phase_t, "round": round_no, "level": level, "rival_key": rival.id if rival != null else "",
		"wins": wins.duplicate(), "match": match_rules.snapshot(), "winner": match_rules.winner, "you": _snap(you), "rival": _snap(rival) if rival != null else {},
		"mate": _snap(mate), "fighters": lst, "gym": gym,
		"clock": round_rules.clock_text() if round_rules != null else "", "round_frames": round_rules.total_frames if round_rules != null else 0,
		"kinds": contact.kinds.duplicate(), "failures": contact.failures, "fail_log": contact.fail_log.duplicate(true), "log": contact.log.duplicate(true),
		"drill": str(drill.get("id", "")), "stops": feel.stops, "lead_changes": lead_changes, "crowd": snappedf(crowd_level, 0.01),
		"rounds": round_log.duplicate(true), "matches": match_log.size(), "lock_switches": lock_switches,
		"rival_passive_max": b.passive_max if b != null else 0, "rival_attacks": b.attacks if b != null else 0,
		"you_counts": you.counts.duplicate(), "mate_counts": mate.counts.duplicate(), "rival_counts": rival.counts.duplicate() if rival != null else {},
		"raider_counts": raiders.map(func(f): return [f.id, f.counts.duplicate(), brains[f.id].choices.duplicate() if brains.has(f.id) else {}]),
		"first_minute": first_minute.duplicate(), "causes": causes.duplicate(true), "loss_causes": cause_log.duplicate(true),
		"spacing": {"mean": snappedf(float(spacing.get("sum", 0.0)) / maxf(1.0, float(spacing.get("frames", 1))), 0.01),
			"close_share": snappedf(float(spacing.get("close", 0)) / maxf(1.0, float(spacing.get("frames", 1))), 0.001), "min": snappedf(float(spacing.get("min", 0.0)), 0.01)},
		"metrics_feed": metrics.duplicate(), "probe": probe.snapshot() if probe != null else {},
		"screen": _screen()}


func _offer_levels() -> void:   # WP-10-05: the levels of data/rivals.json on the exe's pause card (key-less level_0..3)
	ctx.offer_levels(range(rivals["levels"].size()).map(func(i: int) -> Array: return ["%d · %s" % [i + 1, str(rivals["levels"][i]["name"])], StringName("level_%d" % i)]), level)
