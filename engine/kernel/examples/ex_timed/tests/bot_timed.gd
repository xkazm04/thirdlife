extends Node
## Bot (WP-05-03): presses on each crossing of ex_timed through a TLHand of the profile `profile` (this file: perfect;
## bot_timed_<profile>.gd set another one). `mode`:
##   "at":    hand.tap_at(crossing) when a new crossing is announced (60 frames ahead)
##   "late":  hand.tap_at(crossing) only `late_warning` frames before it (a cue too late to time)
##   "plain": hand.tap() on the crossing frame (the pilots' old way: the press lands a whole reaction late)
## ok: all crossings were played and the hand pressed; under `perfect`, every press exact.

var profile: String = "perfect"
var mode: String = "at"
var late_warning: int = 3
var ctx
var hand: TLHand
var state: Dictionary = {}
var asked: int = -1                  # the crossing already handed to the hand
var done: bool = false


func _bot_setup(c) -> void:
	ctx = c
	hand = TLHand.create(ctx, profile)


func _bot_tick(frame: int) -> void:
	state = ctx.pack_state()
	var c: int = int(state.get("next_cross", -1))
	if c > asked:
		if mode == "at":
			hand.tap_at(&"press", c)
			asked = c
		elif mode == "late" and c - frame <= late_warning:
			hand.tap_at(&"press", c)
			asked = c
		elif mode == "plain" and frame == c:
			hand.tap(&"press")
			asked = c
	done = bool(state.get("over", false))
	hand.tick()


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var st: Dictionary = hand.stats()
	var p: int = int(state["presses"])
	var ok: bool = done and p > 0 and (p == 20 and int(state["max_abs"]) == 0 if hand.is_perfect() else true)
	return {"ok": ok, "summary": "%s, %s: %d presses of 20 crossings, %d exact; distance in frames: mean %.2f, largest %d, latest %d, earliest %d; hand: %d timed, %d late cues, %d taps lost" % [
			profile, mode, p, int(state["exact"]), float(state["sum_abs"]) / maxf(1.0, float(p)), int(state["max_abs"]), int(state["max_late"]),
			int(state["max_early"]), int(st["timed"]), int(st["timed_late"]), int(st["taps_lost"])],
		"profile": profile, "mode": mode, "presses": p, "exact": int(state["exact"]), "max_abs": int(state["max_abs"]),
		"max_late": int(state["max_late"]), "max_early": int(state["max_early"]), "mean_abs": snappedf(float(state["sum_abs"]) / maxf(1.0, float(p)), 0.01),
		"timed": int(st["timed"]), "timed_late": int(st["timed_late"]), "mean_timed_error_frames": st["mean_timed_error_frames"], "taps_lost": int(st["taps_lost"])}
