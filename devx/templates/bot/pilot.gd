extends Node
## The ladder's player for {{name}} (written by `tl new ladder`; one file for every cell, engine/packs/README.md "Ladders").
## A cell (tests/bot_ladder_<level>_<hand>.gd) sets `level` and `hand_profile` in _init and inherits everything else, so
## every hand plays ONE plan: the hand changes the fingers, never the decisions. Rules of the house pilot:
## - Pick the level the way a person does: tap the level's key on frame 1 (LEVEL_ACTION; change it to your pack's).
## - `idle` presses nothing (no TLHand): the floor of the ladder.
## - Read only what a player sees (ctx.pack_state()); decide; hand the decision to the hand, never to ctx.input.
## - A moment you can see coming (the blade lands at frame F, the top of a jump) goes through hand.tap_at(action, F) or
##   hand.release_at(action, F) once, when you decide: never hand.tap() at F (a whole reaction late) and never an early
##   press by a guess of your own (the hand would react twice).
## - The pilot's own choices draw from `rng`, seeded from the seed and the level only, never from the hand's name.
## - ok is "played to the end and the hand acted", not "won" (contracts/PACK.md): tl ladder counts wins from `won`.

const LEVEL_ACTION := "level_%d"   # TODO: the action that picks level `level` (0 = the easiest), as a person picks it
var ctx
var hand: TLHand
var hand_profile := "regular"
var level := 0
var level_name := ""
var rng := RandomNumberGenerator.new()
var state: Dictionary = {}
var started := false
var done := false


func _bot_setup(c) -> void:
	ctx = c
	if hand_profile != "idle":
		hand = TLHand.create(ctx, hand_profile)
	rng.seed = hash("pilot|%d|%d" % [int(ctx.seed), level])


func _bot_tick(frame: int) -> void:
	state = ctx.pack_state()
	if not started:
		var key := StringName(LEVEL_ACTION % level)
		if frame == 1 and ctx.input.declared().has(String(key)):
			ctx.input.tap(key)                       # the level is picked before play, not part of the hand's work
		started = frame >= 1
		return
	if bool(state.get("over", false)):           # TODO: your pack's "the match is over" key
		done = true
	if hand == null:
		return
	if not done:
		_play(frame)
	hand.tick()                                   # last: the hand acts on what is due


## TODO: the plan. One plan for every hand; draws from `rng` only.
func _play(_frame: int) -> void:
	pass


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var h: Dictionary = hand.stats() if hand else {}
	var won := bool(state.get("won", false))       # TODO: your pack's result: did the player's side win?
	return {"ok": done and (hand == null or int(h.get("presses", 0)) > 0 or hand.is_perfect()),
		"summary": "%s x %s: %s in %d frames" % [level_name, hand_profile, "won" if won else "lost", ctx.frame],
		"won": won, "goals": int(state.get("goals", 0)), "against": int(state.get("against", 0)), "frames": int(ctx.frame),
		"taps_lost": int(h.get("taps_lost", 0)), "hand": hand_profile, "metrics": h}
