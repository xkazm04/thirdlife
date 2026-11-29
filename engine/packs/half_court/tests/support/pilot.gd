extends Node
## A player for the ladder and the mechanic matrix: it reads only what a player sees (pack_state: where everybody stands,
## what each is doing, the ball, the score and the clocks, the legend) and plays YOU through a TLHand (perfect, sharp,
## regular, newcomer: the hand adds a person's reaction, tap length, late release and lapses), or not at all (idle).
## What it knows is what a player learns in a few possessions: take it past the arc after a change; shoot when open and
## let go at the top; drive with turbo and dunk when the lane opens; pass when a mate is more open; call for it when open;
## on defence stay between your man and the rim, reach when he stands, shove when you have turbo, jump with his shot.
## `verbs` takes verbs away (the matrix); its own choices draw from its own seeded generator (never ctx.rng).

var ctx
var hand: TLHand
var hand_profile := "regular"
var level := 1
var verbs := {"shoot": true, "pass": true, "steal": true, "shove": true, "jump": true, "turbo": true, "dunk": true, "call": true}
var rng := RandomNumberGenerator.new()
var done := false
var started := false
var hold := 0
var next_think := 0
var shot_at := -1
var release_at := -1
var jumped_for := {}
var turbo_until := -1           # a shove or a dunk wants turbo held until its key has landed
var dunk_until := -1
var stats := {"shots": 0, "passes": 0, "steals": 0, "shoves": 0, "jumps": 0, "dunks": 0, "calls": 0}
const HOOP := Vector2(0.0, 1.575)
const LATE := {"perfect": 0, "sharp": 1, "regular": 4, "newcomer": 7}
const ARC := 6.75


func _bot_setup(c) -> void:
	ctx = c
	if hand_profile != "idle":
		hand = TLHand.create(ctx, hand_profile)
	rng.seed = int(ctx.seed) * 7919 + level * 31 + hand_profile.length()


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
	if hand == null:
		return
	_play(s, frame)
	hand.tick()


func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func _steer(to: Vector2, me: Vector2, near := 0.35) -> void:
	var d := to - me
	# the screen's up is the hoop's way (-z): W A S D steer in the court's own x and z
	hand.steer(&"left", &"right", &"up", &"down", d.normalized() if d.length() > near else Vector2.ZERO)


func _play(s: Dictionary, f: int) -> void:
	var ps: Dictionary = s["players"]
	var me := _v(ps["you"]["pos"])
	var my: Dictionary = ps["you"]
	var mine: bool = s["owner"] == "you" and s["ball_state"] == "held"
	var ball := Vector2(float(s["ball"][0]), float(s["ball"][2]))
	var foes := ["crane", "pip", "moss"]
	var mates := ["mags", "dex"]
	# a shot under way: let go at the top (30 frames after the press; the hand adds its own lateness)
	if shot_at >= 0:
		# a player lets go when he sees the top of the jump coming: early by the lateness his hand will add
		var act: String = ps["you"]["act"]
		if (act == "air_shot" and int(ps["you"]["af"]) >= 18 - LATE.get(hand_profile, 0)) or f >= release_at or (f > shot_at + 30 and act in ["free", "land", "fake", "layup", "dunk", "dunk_gather"]):
			hand.release(&"shoot")
			shot_at = -1
		return
	if f < dunk_until and mine:
		hand.press(&"turbo")
		_steer(HOOP, me, 0.1)
		return
	if mine:
		hand.release(&"pass")
		var d := me.distance_to(HOOP)
		var near := 99.0
		for id in foes:
			near = minf(near, _v(ps[id]["pos"]).distance_to(me))
		if not bool(s["cleared"]):
			hand.release(&"turbo")
			_steer(HOOP + (me - HOOP).normalized() * (ARC + 1.0), me, 0.2)
			return
		hold += 1
		if String(my["act"]) != "free":
			return
		var clock := int(s["shot_clock"])
		# drive and dunk: turbo when the lane opens near the rim
		var lane := _lane(me, HOOP, ps, foes)
		var beaten := true
		for id in foes:
			var fp := _v(ps[id]["pos"])
			if fp.distance_to(HOOP) < d and fp.distance_to(me) < 2.6:
				beaten = false
		if verbs["dunk"] and verbs["turbo"] and d < 4.0 and d > 1.0 and (lane > 0.9 or beaten) and float(my["energy"]) > 0.25:
			hand.press(&"turbo")
			_steer(HOOP, me, 0.1)
			hand.tap(&"shoot", 6)
			dunk_until = f + 40
			stats["dunks"] += 1
			hold = 0
			return
		if verbs["shoot"] and ((near > 1.7 and d < ARC + 0.8 and hold > 40) or clock < 150 or hold > 300):
			hand.release(&"turbo")
			_steer(me, me)
			hand.press(&"shoot")
			shot_at = f
			release_at = f + 60
			stats["shots"] += 1
			hold = 0
			return
		if verbs["pass"] and near < 1.4 and hold > 25:
			var best := ""
			var bv := 1.5
			for id in mates:
				var mp := _v(ps[id]["pos"])
				var open := 99.0
				for o in foes:
					open = minf(open, _v(ps[o]["pos"]).distance_to(mp))
				if open > bv and _lane(me, mp, ps, foes) > 0.8:
					bv = open
					best = id
			if best != "":
				_steer(_v(ps[best]["pos"]), me, 0.0)
				hand.tap(&"pass", 5)
				stats["passes"] += 1
				hold = 0
				return
		# work toward the rim when the lane is open, else to a spot away from the defender
		if lane > 1.2 and d > 2.0:
			if verbs["turbo"] and float(my["energy"]) > 0.4:
				hand.press(&"turbo")
			_steer(HOOP, me)
		else:
			hand.release(&"turbo")
			var away := Vector2.ZERO
			for id in foes:
				var fp := _v(ps[id]["pos"])
				if fp.distance_to(me) < 2.5:
					away += (me - fp).normalized()
			var spot := me + away.normalized() * 1.5 if away.length() > 0.1 else HOOP + (me - HOOP).normalized() * 5.0
			_steer(spot, me)
		return
	hold = 0
	hand.release(&"shoot")
	var side: String = s["side"]
	if s["ball_state"] in ["loose", "shot"]:
		# the rebound: get under it, go up when it comes down in reach
		var b := Vector3(float(s["ball"][0]), float(s["ball"][1]), float(s["ball"][2]))
		var target := ball if s["ball_state"] == "loose" else HOOP + (me - HOOP).normalized() * 1.5
		var mates_nearer := 0
		for id in mates:
			if _v(ps[id]["pos"]).distance_to(target) < me.distance_to(target):
				mates_nearer += 1
		_steer(target if mates_nearer < 2 else me, me)
		if verbs["jump"] and s["ball_state"] == "loose" and ball.distance_to(me) < 1.0 and b.y > 2.0 and b.y < 3.2 and String(my["act"]) == "free" and rng.randf() < 0.3:
			hand.tap(&"shoot", 6)
			stats["jumps"] += 1
		return
	if side == "crew":
		# off the ball: a spot away from my mates; call for it when open
		hand.release(&"turbo")
		var spots := [Vector2(-5.6, 2.2), Vector2(5.6, 2.2), Vector2(-4.6, 7.0), Vector2(4.6, 7.0), Vector2(0, 8.6)]
		var best_s: Vector2 = spots[0]
		var best_v := -99.0
		for sp in spots:
			var v := 0.0
			for id in mates:
				v += minf(sp.distance_to(_v(ps[id]["pos"])), 6.0)
			v -= sp.distance_to(me) * 0.3
			if v > best_v:
				best_v = v
				best_s = sp
		_steer(best_s, me)
		var open := 99.0
		for o in foes:
			open = minf(open, _v(ps[o]["pos"]).distance_to(me))
		if verbs["call"] and open > 2.0 and f >= next_think and String(s["owner"]) != "" and String(s["owner"]) != "you":
			next_think = f + 90
			hand.tap(&"pass", 5)
			stats["calls"] += 1
		return
	# defence: my man is Crane; stand between him and the rim
	var mark := _v(ps["crane"]["pos"])
	var carrier: String = s["owner"]
	var man: Dictionary = ps["crane"]
	if carrier != "" and carrier != "crane" and _v(ps[carrier]["pos"]).distance_to(me) < 2.2:
		mark = _v(ps[carrier]["pos"])
		man = ps[carrier]
	var gap := 1.1 if carrier == "crane" else 2.0
	_steer(mark + (HOOP - mark).normalized() * gap, me, 0.25)
	var dist := mark.distance_to(me)
	# his shot: jump with him
	if verbs["jump"] and String(man["act"]) in ["gather", "air_shot", "dunk_gather", "dunk", "layup"] and dist < 1.9:
		var key := "%s%d" % [carrier, f - int(man["af"])]
		if not jumped_for.has(key) and String(my["act"]) == "free":
			jumped_for[key] = true
			hand.tap(&"shoot", 6)
			stats["jumps"] += 1
		return
	if carrier != "" and dist < 1.3 and String(my["act"]) == "free" and f >= next_think:
		next_think = f + 45
		if verbs["shove"] and verbs["turbo"] and float(my["energy"]) > 0.5 and rng.randf() < 0.25:
			hand.press(&"turbo")
			hand.tap(&"pass", 5)
			turbo_until = f + 40
			stats["shoves"] += 1
		elif verbs["steal"] and rng.randf() < 0.5 and f >= turbo_until:
			hand.release(&"turbo")
			hand.tap(&"pass", 5)
			stats["steals"] += 1
	elif f >= turbo_until:
		hand.release(&"turbo")


func _lane(a: Vector2, b: Vector2, ps: Dictionary, foes: Array) -> float:
	var seg := b - a
	var near := 99.0
	for id in foes:
		var o := _v(ps[id]["pos"])
		var t := clampf((o - a).dot(seg) / maxf(seg.length_squared(), 0.01), 0.0, 1.0)
		near = minf(near, (a + seg * t).distance_to(o))
	return near


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var st: Dictionary = s["stats"]["you"]
	var hs: Dictionary = hand.stats() if hand else {}
	var won: bool = String(s["winner"]) == "crew"
	# a lost match is a sample, not a failure: ok is a match played to its end by the hand (or by nobody, for idle)
	var ok: bool = done and (hand == null or int(hs.get("intents", 0)) > 0)
	return {"ok": ok, "summary": "%s hand at %s: %s %s in %d frames; you: shots %d makes %d passes %d steals %d shoves %d blocks %d dunks %d; hand %s" % [hand_profile, ["ROOKIE", "PRO", "ALL-STAR"][level], String(s["winner"]), str(s["score"]), ctx.frame,
		int(st.get("shot", 0)), int(st.get("make", 0)), int(st.get("pass", 0)), int(st.get("steal", 0)), int(st.get("shove", 0)), int(st.get("block", 0)), int(st.get("dunk", 0)), str(stats)],
		"won": won, "goals": int(s["score"]["crew"]), "against": int(s["score"]["quarry"]), "frames": ctx.frame, "shots": int(st.get("shot", 0)), "passes": int(st.get("pass", 0)),
		"you": st, "intents": stats, "taps_lost": int(hs.get("taps_lost", 0)), "hand": hs}
