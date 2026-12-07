extends Node
## The pump fake is a person's verb (7 Dec, the owner's yes): with the ball, Space let go within shoot.fake_before_f (9)
## frames of the press is a fake; held longer, it is a shot (a release before the take-off at gather_f is an early one).
## Each trial stands you alone with the ball (drill_ball, cleared) and presses Space for N frames through the input, as
## a finger does: a person's quickest deliberate tap is 4 to 9 frames (engine/kernel/API.md, TLHand).
## ok: 4, 6 and 9 frames fake; 10, 12 and 20 frames shoot; nothing else happens on any trial (no dead key).

const TAPS := [4, 6, 9, 10, 12, 20]
const FAKE := {4: true, 6: true, 9: true, 10: false, 12: false, 20: false}
const TRIAL_F := 90

var ctx
var i := -1
var t0 := 0
var seen := {}
var rows: Array = []
var done := false


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if done or frame < 2:
		return
	if i < 0 or frame - t0 >= TRIAL_F:
		if i >= 0:
			_close()
		i += 1
		if i >= TAPS.size():
			done = true
			return
		ctx.input.tap(&"drill_ball")
		t0 = frame
		seen = {}
		return
	if frame - t0 == 4:
		ctx.input.tap(&"shoot", int(TAPS[i]))
	var s: Dictionary = ctx.pack_state()
	for e in s["events"]:
		if String(e["by"]) != "you" or int(e["frame"]) < t0 + 4:
			continue
		var k: String = e["kind"]
		if k in ["fake", "takeoff", "dead_key"]:
			seen["%s#%d" % [k, int(e["frame"])]] = true


func _close() -> void:
	var n := int(TAPS[i])
	var count := {"fake": 0, "takeoff": 0, "dead_key": 0}
	for key in seen:
		var kind: String = String(key).get_slice("#", 0)
		count[kind] = int(count[kind]) + 1
	rows.append({"tap_f": n, "fake": int(count["fake"]) > 0, "shot": int(count["takeoff"]) > 0, "dead_key": int(count["dead_key"])})


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var fails: Array = []
	var line := ""
	for r in rows:
		var n := int(r["tap_f"])
		var want_fake: bool = FAKE[n]
		line += "%d f: %s; " % [n, "fake" if r["fake"] else ("shot" if r["shot"] else "nothing")]
		if bool(r["fake"]) != want_fake or bool(r["shot"]) == want_fake or int(r["dead_key"]) > 0:
			fails.append("%d frames: fake %s, shot %s, dead keys %d (want %s)" % [n, r["fake"], r["shot"], r["dead_key"], "a fake" if want_fake else "a shot"])
	if rows.size() < TAPS.size():
		fails.append("only %d of %d trials" % [rows.size(), TAPS.size()])
	return {"ok": done and fails.is_empty(), "summary": "%sfails %s" % [line, str(fails)], "trials": rows, "fails": fails}
