extends Node
## A whole match through a person's hand. The mind is the game's own pilot (scripts/pilot.gd) at a player's settings,
## reading only what the screen shows (both planes, the lead ring); its wants go to the keys through TLHand, so the
## profile (newcomer, regular, sharp, perfect) sets how late and how roughly they are pressed. "idle" presses nothing.
## `verbs` takes verbs away (the ablation matrix): a verb switched off is never pressed.

var ctx
var hand: TLHand
var hand_profile := "regular"
var level := 0
var verbs := {"steer": true, "guns": true, "boost": true, "brake": true, "roll": true, "loop": true}
var done := false
var started := false
var mind
var me
var foe
var world
var rng := RandomNumberGenerator.new()
var pressed := {}
var first_hit_f := -1
var first_taken_f := -1
var presses := {"guns": 0, "boost": 0, "brake": 0, "roll": 0, "loop": 0}
const MIND := {"name": "PLAYER", "think_f": 8, "aim_err_deg": 1.5, "track": true, "stick": 1.0, "lead": 1.0, "fire_cone_deg": 5.0, "fire_range": 100,
	"burst_f": 60, "rest_f": 15, "roll_chance": 0.6, "loop_chance": 0.3, "tail_cone_deg": 30.0, "boost": true, "brake": true, "defend_range": 55, "react_tail_f": 10, "defend_max_f": 200, "reverse_f": 90}


func _bot_setup(c) -> void:
	ctx = c
	if hand_profile != "idle":
		hand = TLHand.create(ctx, hand_profile)
	# one stream of pilot draws for every hand (WP-05-04c): the hand's name no longer seeds it; 7 is the stream regular and
	# perfect had (both names have 7 letters), so the perfect cells keep their hashes
	rng.seed = int(ctx.seed) * 7919 + level * 31 + 7
	var tune: Dictionary = ctx.read_json("tune.json")
	world = ctx.load_script("scripts/world.gd").new()
	world.setup(ctx.read_json("world.json"), float(tune["contact"]["ceiling"]))
	mind = ctx.load_script("scripts/pilot.gd").new()
	mind.setup(MIND, tune, world, rng)
	var ps: GDScript = ctx.load_script("scripts/plane.gd")
	me = ps.new()
	foe = ps.new()
	me.tune = tune
	foe.tune = tune


func _fill(p, d: Dictionary) -> void:
	p.pos = Vector3(float(d["pos"][0]), float(d["pos"][1]), float(d["pos"][2]))
	p.yaw = float(d["yaw"])
	p.pitch = float(d["pitch"])
	p.speed = float(d["speed"])
	p.state = String(d["state"])
	p.stall = bool(d["stall"])
	p.energy = float(d["energy"])
	p.gun_cool = int(d["gun_cool"])


func _bot_tick(frame: int) -> void:
	var s: Dictionary = ctx.pack_state()
	if not started:
		if frame == 1:
			ctx.input.tap(StringName("level_%d" % (level + 1)))
			started = true
		return
	if bool(s["over"]):
		done = true
		if hand:
			hand.release_all()
			hand.tick()
		return
	if first_hit_f < 0 and int(s["you"]["counts"]["hits"]) > 0:
		first_hit_f = frame
	if first_taken_f < 0 and int(s["rival"]["counts"]["hits"]) > 0:
		first_taken_f = frame
	if hand == null:
		return
	_fill(me, s["you"])
	_fill(foe, s["rival"])
	var w: Dictionary = mind.think(me, foe, frame)
	var turn: float = float(w["turn"]) if verbs["steer"] else 0.0
	var pit: float = float(w["pitch"]) if verbs["steer"] else 0.0
	hand.set_axis(&"left", &"right", turn)
	hand.set_axis(&"down", &"up", pit)
	_hold(&"fire", "guns", bool(w["fire"]) and s["phase"] == "fight")
	_hold(&"boost", "boost", bool(w["boost"]))
	_hold(&"brake", "brake", bool(w["brake"]))
	for v: String in ["roll", "loop"]:
		if bool(w[v]) and verbs[v]:
			hand.tap(StringName(v), 4)
			presses[v] += 1
	hand.tick()


func _hold(action: StringName, verb: String, want: bool) -> void:
	var on: bool = want and verbs[verb]
	if on and not pressed.get(action, false):
		hand.press(action)
		presses[verb] += 1
	elif not on and pressed.get(action, false):
		hand.release(action)
	pressed[action] = on


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var hs: Dictionary = hand.stats() if hand else {}
	var won: bool = String(s["winner"]) == "you"
	var you: Dictionary = s["you"]["counts"]
	var rv: Dictionary = s["rival"]["counts"]
	var ok: bool = done and (hand == null or int(hs.get("intents", 0)) > 0)
	var acc: float = float(you["hits"]) / maxf(1.0, float(you["shots"]))
	return {"ok": ok, "summary": "%s hand at %s: %s %d-%d in %d frames; you hits %d/%d (%.0f %%), rolls %d loops %d dodged %d; Vesper hits %d/%d rolls %d loops %d boost %d brake %d; rounds %s s; on screen %.0f %% of the fight" % [hand_profile, s["level_name"], String(s["winner"]), int(s["score"]["you"]), int(s["score"]["rival"]), ctx.frame,
		int(you["hits"]), int(you["shots"]), acc * 100.0, int(you["rolls"]), int(you["loops"]), int(you["dodged"]), int(rv["hits"]), int(rv["shots"]), int(rv["rolls"]), int(rv["loops"]), int(rv["boost_f"]), int(rv["brake_f"]),
		str((s["rounds_f"] as Array).map(func(x): return int(round(float(x) / 60.0)))), 100.0 * float(s["in_frame_f"]) / maxf(1.0, float(s["fight_f"]))],
		"won": won, "shots": int(you["shots"]), "goals": int(s["score"]["you"]), "against": int(s["score"]["rival"]), "frames": ctx.frame,
		"metrics": {"first_hit_s": snappedf(float(first_hit_f) / 60.0, 0.1), "first_taken_s": snappedf(float(first_taken_f) / 60.0, 0.1), "rounds_s": (s["rounds_f"] as Array).map(func(x): return snappedf(float(x) / 60.0, 0.1)), "you": you, "rival": rv, "presses": presses, "in_frame_share": float(s["in_frame_f"]) / maxf(1.0, float(s["fight_f"])), "taps_lost": int(hs.get("taps_lost", 0))},
		"hand": hs}
