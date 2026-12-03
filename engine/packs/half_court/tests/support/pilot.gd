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
var top_at := -1                # the frame the pilot let go of the shot at (hand.release_at, WP-05-03): the top of the jump
var jumped_for := {}
var turbo_until := -1           # a shove or a dunk wants turbo held until its key has landed
var dunk_until := -1
var diary := {"first_touch_s": -1.0, "with_ball_s": 0.0, "dry_max_s": 0.0, "stolen": 0, "stripped": 0, "cut": 0, "blocked": 0,
	"clock_out": 0, "dead_keys": 0, "fakes": 0, "shot_frames": [],
	"team_shots": {"crew": [0, 0, 0.0], "quarry": [0, 0, 0.0]}, "timing": {}, "blocks_on": {"crew": 0, "quarry": 0}, "passes_to_you": 0,
	"poss": {"crew": {}, "quarry": {}}, "oreb": {"crew": 0, "quarry": 0}, "poss_s": {"crew": 0.0, "quarry": 0.0}, "first_shot_s": {"crew": [], "quarry": []}}
var _poss_team := ""
var _poss_f := 0
var _poss_shot := false
var _dry := 0
var _seen := {}
var stats := {"shots": 0, "passes": 0, "steals": 0, "shoves": 0, "jumps": 0, "dunks": 0, "calls": 0}
const HOOP := Vector2(0.0, 1.575)
const GATHER_F := 12            # data/tuning.json shoot.gather_f: frames of the gather before the jump
const APEX_F := 18              # data/tuning.json shoot.apex_f: frames from the takeoff to the top
const ARC := 6.75


func _bot_setup(c) -> void:
	ctx = c
	if hand_profile != "idle":
		hand = TLHand.create(ctx, hand_profile)
	# one stream of pilot draws for every hand (WP-05-04a): the hand's name no longer seeds it. 7 is the stream regular and
	# perfect had (both names have 7 letters), so the perfect cells keep their hashes.
	rng.seed = int(ctx.seed) * 7919 + level * 31 + 7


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
	_diary(s, frame)
	if hand == null:
		return
	_play(s, frame)
	hand.tick()


func _diary(s: Dictionary, f: int) -> void:
	if s["owner"] == "you":
		var dd := _v(s["players"]["you"]["pos"]).distance_to(HOOP)
		diary["min_d"] = snappedf(minf(float(diary.get("min_d", 99.0)), dd), 0.01)
		_dry = 0
		diary["with_ball_s"] = float(diary["with_ball_s"]) + 1.0 / 60.0
		if float(diary["first_touch_s"]) < 0.0:
			diary["first_touch_s"] = snappedf(f / 60.0, 0.1)
	else:
		_dry += 1
		diary["dry_max_s"] = maxf(float(diary["dry_max_s"]), snappedf(_dry / 60.0, 0.1))
	for e in s["events"]:
		var key := "%s|%d|%s|%s" % [e["kind"], e["frame"], e["by"], e["on"]]
		if _seen.has(key):
			continue
		_seen[key] = true
		var k: String = e["kind"]
		# the possessions: who gets the ball and how, how long each side holds it, the offensive rebounds, the time to a first shot
		if k == "possession" or (k == "pickup" and String(e["data"].get("how", "")) == "rebound"):
			var pt: String = "quarry" if String(e["by"]) in ["crane", "pip", "moss"] else "crew"
			if k == "possession":
				if _poss_team != "":
					diary["poss_s"][_poss_team] = snappedf(float(diary["poss_s"][_poss_team]) + (int(e["frame"]) - _poss_f) / 60.0, 0.1)
				var how: String = String(e["data"].get("how", ""))
				diary["poss"][pt][how] = int(diary["poss"][pt].get(how, 0)) + 1
				_poss_team = pt
				_poss_f = int(e["frame"])
				_poss_shot = false
			elif pt == _poss_team:
				diary["oreb"][pt] += 1
		if k == "shot" and not _poss_shot and _poss_team != "":
			_poss_shot = true
			(diary["first_shot_s"][_poss_team] as Array).append(snappedf((int(e["frame"]) - _poss_f) / 60.0, 0.1))
		# every shot of both sides: count, makes, summed odds (what each side's shooting is worth), and the timings drawn
		if k == "shot":
			var tm: String = "quarry" if String(e["by"]) in ["crane", "pip", "moss"] else "crew"
			var ts: Array = diary["team_shots"][tm]
			ts[0] += 1
			ts[1] += 1 if bool(e["data"]["make"]) else 0
			ts[2] = snappedf(float(ts[2]) + float(e["data"]["odds"]), 0.01)
			var tk: String = "%s:%s" % [tm, e["data"]["timing"]]
			diary["timing"][tk] = int(diary["timing"].get(tk, 0)) + 1
		if k == "block":
			var bt: String = "quarry" if String(e["on"]) in ["crane", "pip", "moss"] else "crew"
			diary["blocks_on"][bt] += 1
		if k == "pass" and String(e["on"]) == "you":
			diary["passes_to_you"] += 1
		if String(e["on"]) == "you":
			if k == "steal": diary["stolen"] += 1
			if k == "strip": diary["stripped"] += 1
			if k == "intercept" or k == "tip": diary["cut"] += 1
			if k == "block": diary["blocked"] += 1
		if String(e["by"]) == "you":
			if k == "dead_key": diary["dead_keys"] += 1
			if k == "fake": diary["fakes"] += 1
			if k == "shot": (diary["shot_frames"] as Array).append([snappedf(f / 60.0, 0.1), e["data"]["timing"], e["data"]["make"], e["data"]["odds"], e["data"]["dist"], _nearest_foe(s)])
		if k == "shot_clock" and String(e["data"].get("team", "")) == "crew" and String(e["by"]) == "you":
			diary["clock_out"] += 1


# the nearest rival to you, in metres, as the screen shows it now (for the diary: how open a shot was at the release)
func _nearest_foe(s: Dictionary) -> float:
	var me := _v(s["players"]["you"]["pos"])
	var near := 99.0
	for id in ["crane", "pip", "moss"]:
		near = minf(near, _v(s["players"][id]["pos"]).distance_to(me))
	return snappedf(near, 0.01)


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
	# a shot under way: a player sees the top of the jump coming from the gather and times his let-go to it once, through
	# the hand (hand.release_at: the hand adds a person's error around the moment, never a whole reaction)
	if shot_at >= 0:
		var act: String = ps["you"]["act"]
		if top_at < 0 and act in ["gather", "air_shot"]:
			var af := int(ps["you"]["af"])
			top_at = f + (GATHER_F + APEX_F - af if act == "gather" else APEX_F - af)
			hand.release_at(&"shoot", top_at)
		if top_at >= 0 and f >= top_at:
			shot_at = -1                # the let-go is the hand's now; play goes on from the next frame
			top_at = -1
		elif f >= release_at or (f > shot_at + 30 and act in ["free", "land", "fake", "layup", "dunk", "dunk_gather"]):
			hand.release(&"shoot")      # the safety releases: the clock, or the act ended without a top
			shot_at = -1
			top_at = -1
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
			# take it back just past the arc, where his shot rule (inside ARC + 0.8) lets him shoot it
			_steer(HOOP + (me - HOOP).normalized() * (ARC + 0.6), me, 0.2)
			return
		hold += 1
		if String(my["act"]) != "free":
			return
		var clock := int(s["shot_clock"])
		# drive and dunk: turbo when the lane opens near the rim
		var lane := _lane(me, HOOP, ps, foes)
		# near the rim with the bar, an NBA Jam player goes up (Shift + Space) whoever stands there: the risk is a rejection
		if verbs["dunk"] and verbs["turbo"] and d < 4.0 and d > 1.0 and float(my["energy"]) > 0.25:
			hand.press(&"turbo")
			_steer(HOOP, me, 0.1)
			hand.tap(&"shoot", 6)
			dunk_until = f + 40
			stats["dunks"] += 1
			hold = 0
			return
		# the open lane is worth more than the open jumper (a dunk goes in 97 %, a jumper 38-55 %): a player learns to take
		# it with turbo from outside, so he arrives under 4 m with the bar still held (his dunk rule above then fires)
		if verbs["dunk"] and verbs["turbo"] and d >= 4.0 and d < ARC + 1.5 and lane > 1.2 and float(my["energy"]) > 0.5 and hold > 10 and clock > 150:
			hand.press(&"turbo")
			_steer(HOOP, me)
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
	# his shot: jump with him, once the ball is really going up (a player learns that a flick of 3 frames is a pump fake)
	var going_up: bool = String(man["act"]) in ["air_shot", "dunk_gather", "dunk", "layup"] or (String(man["act"]) == "gather" and int(man["af"]) >= 4)
	if verbs["jump"] and going_up and dist < 1.9:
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


func _by_player(s: Dictionary) -> Dictionary:
	var out := {}
	for id in s["stats"]:
		var x: Dictionary = s["stats"][id]
		out[id] = "shots %d makes %d steals %d shoves %d blocks %d passes %d" % [int(x.get("shot", 0)), int(x.get("make", 0)), int(x.get("steal", 0)), int(x.get("shove", 0)), int(x.get("block", 0)), int(x.get("pass", 0))]
	return out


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
		"you": st, "intents": stats, "diary": diary, "by_player": _by_player(s), "taps_lost": int(hs.get("taps_lost", 0)), "hand": hs}
