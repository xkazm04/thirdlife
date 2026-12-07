extends "support/pilot.gd"
## Step 5, the player's first match: a newcomer's hand from frame 0 at the rookie level, the whole match to the final
## whistle, R for a new one. Every frame the HUD is read against the game (a HUD that lies is a failed test), through
## the broadcast kit's read-back (TLHud.broadcast_state, 7 Dec): the scores in the bar, the clock, the boost row, the
## banner's countdown, GOAL and the end card; the key strip (drive first) is up in the first 20 s.
## The first 30 seconds: the countdown reads 3 2 1, the kart moves within a second of GO, p1 touches the ball.

var hud = null
var lies: Array = []
var checked: int = 0
var seen_count: Dictionary = {}
var keys_up_f: int = 0
var go_f: int = -1
var first_move_f: int = -1
var first_touch_f: int = -1
var end_card: bool = false
var restarted: bool = false
var start_p := Vector2.ZERO


func _init() -> void:
	rung = "rookie"
	hand_profile = "newcomer"


func _hud():
	if hud == null:
		for n: Node in ctx.root.get_children():
			if n.has_method("broadcast_state"):
				hud = n
	return hud


func _lie(what: String) -> void:
	if lies.size() < 12:
		lies.append("f%d %s" % [ctx.frame, what])


func _bot_tick(frame: int) -> void:
	super._bot_tick(frame)
	var s: Dictionary = ctx.pack_state()
	var h = _hud()
	if s.is_empty() or h == null or not started:
		return
	if frame <= 1:
		return
	checked += 1
	var sc: Dictionary = s["scores"]
	var b: Dictionary = h.broadcast_state()
	var bs: Dictionary = b["score"]
	if int(bs.get("red", -1)) != int(sc["red"]):
		_lie("red score reads %s, is %d" % [str(bs.get("red")), sc["red"]])
	if int(bs.get("mint", -1)) != int(sc["mint"]):
		_lie("mint score reads %s, is %d" % [str(bs.get("mint")), sc["mint"]])
	var me: Dictionary = s["cars"][0]
	if not (b["status"] as Array).has("boost"):
		_lie("no boost row (status %s), boost is %d" % [str(b["status"]), int(me["boost"])])
	# the HUD was written in the last tick, before the clock counted that frame: it may show the frame before
	var left: int = int(ceilf(float(s["time_left_s"])))
	var before: int = int(ceilf(float(s["time_left_s"]) + 1.0 / 60.0))
	var clock: String = str(b["clock"])
	if frame > 1 and left > 0 and clock != "%d:%02d" % [left / 60, left % 60] and clock != "%d:%02d" % [before / 60, before % 60]:
		_lie("clock reads '%s', %d s left" % [clock, left])
	var banner: String = str(b["banner"])
	if s["phase"] == "countdown" and int(s["match_index"]) <= 1:
		seen_count[banner] = true
	if s["phase"] == "goal" and banner != "GOAL":
		_lie("a goal, the banner reads '%s'" % banner)
	if s["phase"] == "over":
		if not (banner.ends_with(" WINS") or banner == "DRAW"):
			_lie("the end, the banner reads '%s'" % banner)
		else:
			end_card = true
	var strip: Array = b["strip"]
	if not strip.is_empty() and str((strip[0] as Array)[1]) == "drive" and float(b["strip_alpha"]) >= 1.0:
		keys_up_f += 1
	if s["phase"] == "live" and go_f < 0:
		go_f = frame
		start_p = Vector2(me["x"], me["z"])
	if go_f >= 0 and first_move_f < 0 and Vector2(me["x"], me["z"]).distance_to(start_p) > 0.5:
		first_move_f = frame - go_f
	if first_touch_f < 0 and touches > 0:
		first_touch_f = frame - go_f


func _bot_done() -> bool:
	return over


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var counted: bool = seen_count.has("3") and seen_count.has("2") and seen_count.has("1")
	var ok: bool = over and lies.is_empty() and counted and keys_up_f >= 900 and first_move_f >= 0 and first_move_f <= 60 \
		and first_touch_f >= 0 and first_touch_f <= 1800 and end_card
	r["ok"] = ok
	r["first_30s"] = {"countdown_3_2_1": counted, "keys_line_frames": keys_up_f, "moves_after_go_f": first_move_f,
		"first_touch_after_go_f": first_touch_f}
	r["hud_frames_checked"] = checked
	r["lies"] = lies
	r["summary"] = "%s; HUD lies %d over %d frames; first move %d f after GO, first touch %d f; end card %s" % [r["summary"], lies.size(),
		checked, first_move_f, first_touch_f, end_card]
	return r
