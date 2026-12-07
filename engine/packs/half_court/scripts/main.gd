extends Node
## Half-court 3 v 3 (house game). You are "you" (the green ring), with Mags and Dex against Crane, Pip and Moss.
## The game is the simulation (sim.gd); the bots are one brain (brain.gd); the view draws it (view.gd).
## Keys: W A S D move (W toward the hoop), Shift turbo, Space shoot / jump, Q pass / steal / call, Shift+Q shove,
## R a new match, 1 2 3 the rivals' level (ROOKIE, PRO, ALL-STAR). The legend at the bottom says what each key does now.
## WP-01-10, the first match: a fresh start is ROOKIE; 1 2 3 work at 0:0 in the first 10 s, in a drill and after the end;
## after a win below ALL-STAR Enter plays the next level; R held 45 frames during play starts the match again (a tap does
## nothing: an accident must not wipe a match); after the end R plays again at once.

var ctx
var tune: Dictionary
var sim
var view
var brain
var bots_for_you := false
var hold_r := 0                 # frames R has been held during play (-1: a restart happened; wait for the release)
const HOLD_RESTART_F := 45


func _pack_setup(c) -> void:
	ctx = c
	tune = ctx.read_json("tuning.json")
	sim = ctx.load_script("scripts/sim.gd").new()
	sim.setup(tune, ctx.rng)
	brain = ctx.load_script("scripts/brain.gd").new()
	brain.setup(sim, tune, int(ctx.seed))
	view = ctx.load_script("scripts/view.gd").new()
	view.setup(ctx, sim, tune)
	var keys := {"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"turbo": [KEY_SHIFT], "shoot": [KEY_SPACE], "pass": [KEY_Q, KEY_E], "rematch": [KEY_R],
		"level_1": [KEY_1], "level_2": [KEY_2], "level_3": [KEY_3], "next": [KEY_ENTER]}
	for k in keys:
		ctx.input.declare(StringName(k), keys[k], [MOUSE_BUTTON_LEFT] if k == "shoot" else ([MOUSE_BUTTON_RIGHT] if k == "pass" else []))
	# drills for the tests (no key: a test taps them on its first frames)
	for d in sim.DRILLS:
		ctx.input.declare(StringName("drill_" + d), [])
	ctx.input.declare(&"autopilot", [])
	ctx.input.declare(&"t_win", [])          # WP-01-10, for tests (no key): the match ends now, won by the crew
	# WP-10-04/05: the exe's pause card shows these from the live bindings and offers the three levels
	view.hud.set_controls([[[&"up", &"left", &"down", &"right"], "move"], [&"turbo", "turbo"],
		[&"shoot", "shoot, jump; with turbo at the rim: dunk"], [&"pass", "pass, call, steal; with turbo: shove"],
		[&"rematch", "play again after the match; hold during play: start again"], [&"next", "next level, after a win"]])
	ctx.offer_levels(_level_rows(), clampi(sim.level, 0, 2))


func _level_rows() -> Array:
	var rows: Array = []
	for i in 3:
		rows.append([String(tune["levels"][i]["name"]), StringName("level_%d" % (i + 1))])
	return rows


func _pack_start() -> void:
	ctx.info("tip off: %s" % String(tune["levels"][sim.level]["name"]))


func _human() -> Dictionary:
	var inp = ctx.input
	var v: Vector2 = inp.vector(&"left", &"right", &"up", &"down")
	return {"move": v, "turbo": inp.pressed(&"turbo"), "shoot": inp.pressed(&"shoot"), "pass": inp.pressed(&"pass")}


func _pack_tick(frame: int) -> void:
	var inp = ctx.input
	for d in sim.DRILLS:
		if inp.just_pressed(StringName("drill_" + d)):
			sim.set_drill(d)
	if inp.just_pressed(&"autopilot"):
		bots_for_you = true
	for i in 3:
		if inp.just_pressed(StringName("level_%d" % (i + 1))) and sim.levels_open():
			_new_match(i)
	if inp.just_pressed(&"next") and sim.over and sim.winner == "crew" and sim.level < 2:
		_new_match(sim.level + 1)
	if inp.just_pressed(&"rematch") and sim.over:
		_new_match(sim.level)
	if not inp.pressed(&"rematch"):
		hold_r = 0
	elif hold_r >= 0 and not sim.over and sim.drill == "":
		hold_r += 1
		if hold_r >= HOLD_RESTART_F:
			_new_match(sim.level)
	if inp.just_pressed(&"t_win") and not sim.over:
		sim._finish("crew", "staged")
	var intents := {}
	for p in sim.players:
		if p.id == "you" and not bots_for_you:
			intents[p.id] = _human()
		else:
			intents[p.id] = brain.decide(p)
	sim.step(frame, intents)
	view.tick(frame)


## A new match at level `lv` (the level keys, Enter after a win, R): the rivals' level, the score and the clock from zero.
func _new_match(lv: int) -> void:
	sim.level = clampi(lv, 0, 2)
	sim.restart()
	hold_r = -1
	ctx.offer_levels(_level_rows(), sim.level)


func _pack_state() -> Dictionary:
	var s: Dictionary = sim.snapshot()
	s["events"] = sim.events.duplicate(true)
	s["counts"] = sim.counts.duplicate()
	s["stats"] = sim.stats.duplicate(true)
	s["level"] = sim.level
	s["drill"] = sim.drill
	s["view"] = view.state()
	s["mind"] = brain.choices.duplicate()
	s["state"] = "over" if sim.over else "play"
	return s
