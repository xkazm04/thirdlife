extends Node
## Rookies who bite (WP-05-07, E2): you pump-fake at your guard, a dozen times a level, and the rivals' minds count what
## they saw and what they did (pack_state "mind": fake_seen, bite). One match a level, ROOKIE, PRO, ALL-STAR in turn
## (drill_gym and the level key restart the match at that level). With the ball you walk at the nearest rival until he
## is within FAKE_AT_M, then stand and tap Space for TAP_F frames: on a cleared ball a release within shoot.fake_before_f is
## a fake (scripts/sim.gd). The next fake waits GAP_F frames, so a man who bit has landed and the next sample is a fresh
## one. A defender answers only a fake he sees within 1.9 m (scripts/brain.gd _bite), so a sagging ROOKIE guard (gap 1.9)
## is closed on first.
## Without the ball you call for it (Q on offence) now and then; the mates play their own game.
## ok: at every level at least SEEN_MIN fakes were seen by a rival, bites per fake seen at least 0.5 at ROOKIE and at
## most 0.25 at ALL-STAR (plan 05 T5; PRO is reported). Fewer fakes seen is unread, and unread is not a pass.

const LEVELS := ["ROOKIE", "PRO", "ALL-STAR"]
const RIVALS := ["crane", "pip", "moss"]
const FAKES := 24                   # fakes pressed a level
const TOTAL_F := 34000              # the three levels share the runner's 36000 frames
const SEG_F := 9000                 # a level ends here once it has SEEN_MIN + 4 samples; else it runs on into the shared budget
const MIN_SEG_F := 6000             # what is kept back for each level still to come
const GAP_F := 75                   # frames between two fakes (a man still in the air from the last one sees nothing: not a sample)
const FAKE_AT_M := 1.6              # inside the 1.9 m a defender jumps at (scripts/brain.gd _bite), outside steal.reach 1.25
const BACK_M := 1.35               # closer than this you step back (out of the guard's steal.reach 1.25)
const TAP_F := 6                    # a person's tap (TLHand regular: 5 to 8 frames); a fake since the 9-frame window of 7 Dec
const SEEN_MIN := 10                # at ROOKIE you seldom hold the ball (10 to 18 fakes in 11000 frames, seeds 1-3); with a true rate near 0.75, 10 samples fall under 0.5 by chance about 2 % of reshuffles
const BITE_MIN := {0: 0.5}
const BITE_MAX := {2: 0.25}

var ctx
var lvl := -1
var seg_f := 0
var start_f := -1
var next_f := 0
var pressed := 0
var base := {}
var rows: Array = []
var done := false


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if done:
		return
	if start_f < 0:
		start_f = frame
	var seen := 0
	if lvl >= 0 and not base.is_empty():
		seen = int(ctx.pack_state()["mind"].get("fake_seen", 0)) - int(base.get("fake_seen", 0))
	var later := LEVELS.size() - 1 - lvl
	var budget_out: bool = frame - start_f >= TOTAL_F - later * MIN_SEG_F
	var enough: bool = frame - seg_f >= SEG_F and seen >= SEEN_MIN + 4
	if lvl < 0 or budget_out or enough or (pressed >= FAKES and frame >= next_f):
		if lvl >= 0:
			_close()
		lvl += 1
		if lvl >= LEVELS.size():
			done = true
			ctx.input.release_all()
			return
		ctx.input.release_all()
		ctx.input.tap(&"drill_gym")
		ctx.input.tap(StringName("level_%d" % (lvl + 1)))
		seg_f = frame
		next_f = frame + 30
		pressed = 0
		base = {}
		return
	var s: Dictionary = ctx.pack_state()
	if base.is_empty():
		base = (s["mind"] as Dictionary).duplicate()
	if bool(s["over"]):
		# a match won or lost is not the end of the level's samples: the next match at the same level
		if frame >= next_f:
			ctx.input.tap(StringName("level_%d" % (lvl + 1)))
			next_f = frame + 30
		return
	var ps: Dictionary = s["players"]
	var you: Dictionary = ps["you"]
	var yp := Vector2(float(you["pos"][0]), float(you["pos"][1]))
	var mine: bool = String(s["owner"]) == "you" and String(s["ball_state"]) == "held"
	if not mine:
		ctx.input.set_axis(&"left", &"right", 0.0)
		ctx.input.set_axis(&"up", &"down", 0.0)
		if String(s["side"]) == "crew" and frame % 60 == 0:
			ctx.input.tap(&"pass")
		return
	var near := 99.0
	var at := yp
	for r in RIVALS:
		var rp := Vector2(float(ps[r]["pos"][0]), float(ps[r]["pos"][1]))
		if yp.distance_to(rp) < near:
			near = yp.distance_to(rp)
			at = rp
	# close in on the nearest rival (court x and z: A/D and W/S), and stand while a fake is being answered; a guard who
	# sits inside his reach (steal.reach 1.25) would take the ball after his tell, so step back out of it first
	var go := (at - yp).normalized() if near > FAKE_AT_M and frame >= next_f - 50 else Vector2.ZERO
	if near < BACK_M:
		go = (yp - at).normalized()
	ctx.input.set_axis(&"left", &"right", go.x)
	ctx.input.set_axis(&"up", &"down", go.y)
	if near < FAKE_AT_M and String(you["act"]) == "free" and bool(s["cleared"]) and frame >= next_f and pressed < FAKES:
		ctx.input.tap(&"shoot", TAP_F)
		pressed += 1
		next_f = frame + GAP_F


func _close() -> void:
	var st: Dictionary = ctx.pack_state()
	var m: Dictionary = st["mind"]
	var seen := int(m.get("fake_seen", 0)) - int(base.get("fake_seen", 0))
	var bites := int(m.get("bite", 0)) - int(base.get("bite", 0))
	rows.append({"level": LEVELS[lvl], "game_level": int(st["level"]), "pressed": pressed, "frames": ctx.frame - seg_f, "seen": seen, "bites": bites,
		"per_fake": snappedf(float(bites) / maxf(seen, 1.0), 0.01)})


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var fails: Array = []
	for i in rows.size():
		var r: Dictionary = rows[i]
		if int(r["game_level"]) != i:
			fails.append("%s: the game was at level %d" % [r["level"], r["game_level"]])
		elif int(r["seen"]) < SEEN_MIN:
			fails.append("%s: unread, %d fakes seen (at least %d)" % [r["level"], r["seen"], SEEN_MIN])
		elif BITE_MIN.has(i) and float(r["per_fake"]) < float(BITE_MIN[i]):
			fails.append("%s: bites per fake %.2f under %.2f" % [r["level"], r["per_fake"], BITE_MIN[i]])
		elif BITE_MAX.has(i) and float(r["per_fake"]) > float(BITE_MAX[i]):
			fails.append("%s: bites per fake %.2f over %.2f" % [r["level"], r["per_fake"], BITE_MAX[i]])
	if rows.size() < LEVELS.size():
		fails.append("only %d of %d levels read" % [rows.size(), LEVELS.size()])
	var line := ""
	for r in rows:
		line += "%s %d of %d fakes seen bitten (%d pressed); " % [r["level"], r["bites"], r["seen"], r["pressed"]]
	return {"ok": done and fails.is_empty(), "summary": "%sfails %s" % [line, str(fails)], "levels": rows, "fails": fails}
