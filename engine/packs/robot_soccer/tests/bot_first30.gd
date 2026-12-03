extends "support/ladder_hand.gd"
## The first 30 seconds (WP-01-04, night of 2 Dec 2026; modelled on arsenal_hockey's tests/bot_first30.gd): HOME's PLAY NOW
## at ROOKIE (the key-less level action on frame 0), then a newcomer's hand (TLHand newcomer: reacts in 14-23 f, a cursor that
## lags and misses, lapses) through the declared keys, by the ladder's brain (support/ladder_hand.gd), for 1,800 frames.
## Reported in frames: his first touch, his first kick that left his foot (a `shot` event of his), the first goal of his
## side, and how often the game's hint line said KICK IT IN. Held: the ball at his foot inside 600 frames, and the hint said at
## most three times. Only what main met on seeds 1-4 is held (WP-01-04 step 3): on main and with R1 alike the newcomer's first
## kick leaves inside 1,800 frames on seeds 1 and 3 only (seed 2: 18 kicks let go after the ball had left his foot; seed 4:
## none), so the first kick and the first goal are reported, not held (docs/design/ROBOT-SOCCER.md section 7).

const PLAY_FRAMES: int = 1800
const HINT: String = "KICK IT IN"

var first_touch: int = -1
var first_kick: int = -1
var first_goal: int = -1
var kick_events: int = 0
var hint_frames: int = 0
var first_hint: int = -1


func _init() -> void:
	level = "rookie"
	hand_profile = "newcomer"


func _bot_tick(frame: int) -> void:
	if frame >= PLAY_FRAMES and not done:
		done = true
		if hand != null:
			hand.release_all()
			hand.tick()
		return
	super._bot_tick(frame)
	if frame == 0 or done:
		return
	var s: Dictionary = ctx.pack_state()
	var human: int = int(s["human"])
	if first_touch < 0 and int(s["carrier"]) == human:
		first_touch = frame
	for ev: Array in ctx.root.get_meta(&"robot_events", []):
		if String(ev[0]) == "shot" and int(ev[1]) == human:
			kick_events += 1
			if first_kick < 0:
				first_kick = frame
	var score: Array = s["rink"]["score"]
	if first_goal < 0 and int(score[int(s["team"])]) > 0:
		first_goal = frame
	if str(ctx.root.get_meta(&"rink_hint", "")).begins_with(HINT):
		hint_frames += 1
		if first_hint < 0:
			first_hint = frame


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var s: Dictionary = ctx.pack_state()
	var score: Array = s["rink"]["score"]
	var team: int = int(s["team"])
	var ok: bool = done and first_touch > 0 and first_touch <= 600 and int(ctx.root.get_meta(&"kick_hints", 0)) <= 3
	r["ok"] = ok
	r["summary"] = "first 30 s at rookie (newcomer): first touch %s, first kick %s, first goal of his side %s; kicks released %d, kick events %d; score %d:%d; hint KICK IT IN %s (%d frames shown, %d times)" % [
		_fs(first_touch), _fs(first_kick), _fs(first_goal), shots, kick_events, int(score[team]), int(score[1 - team]),
		_fs(first_hint), hint_frames, int(ctx.root.get_meta(&"kick_hints", 0))]
	r["metrics"]["first30"] = {"first_touch": first_touch, "first_kick": first_kick, "first_goal": first_goal, "kicks_released": shots, "kick_events": kick_events,
		"hint_first": first_hint, "hint_frames": hint_frames, "hints": int(ctx.root.get_meta(&"kick_hints", 0))}
	return r


func _fs(f: int) -> String:
	return ("%d f (%.1f s)" % [f, f / 60.0]) if f > 0 else "none"
