extends Node
## The hand-limited player (G-arsenal, night of 29-30 Nov 2026): one person's match through the pack's keys and the cursor
## only, every press through TLHand (kernel/api/tl_hand.gd: reaction, tap length, late release, lapses, an 8-way keyboard,
## a cursor that lags and misses). It perceives what the screen shows: every skater and the puck where they are drawn, the
## controls panel, the hint line and the trick plate. It decides like a hockey player: chase a loose puck; with the puck,
## skate at the net, pass when a rival closes and a mate is open, shoot inside SHOOT_M with a short wind-up; without it,
## get between the carrier and the own net and check or poke him in reach; a trick on F when the plate shows one.
## A subclass sets HAND (idle | newcomer | regular | sharp | perfect), LEVEL (rookie | pro | all_star) and VERBS (what it
## may press: the ablation's switch). The result carries the figures `tl ladder` reads (won, goals, against, passes,
## passes_reached, down_frames, shots) and the playtester's own counts (keys and their answers, takes, knockdowns).

var HAND: String = "newcomer"
var LEVEL: String = "rookie"
var VERBS: Array = ["sprint", "shoot", "pass", "check", "poke", "trick"]
var MAX_FRAMES: int = 36000
const SHOOT_M: float = 13.0

var ctx
var hand: TLHand
var cart: Dictionary = {}
var done: bool = false
var net_x: float = 41.0
var goal_w: float = 4.0
var shot_hold: int = 0
var shot_len: int = 0
var aim_pt := Vector2.ZERO
var think_at: int = 0
var plan: String = ""
var n: Dictionary = {"shots": 0, "passes": 0, "passes_reached": 0, "checks": 0, "pokes": 0, "tricks": 0, "carries": 0,
	"carry_frames": 0, "takes_against": 0, "down_frames": 0, "downs": 0, "first_touch": -1, "touches": 0, "goals_mine": 0,
	"f_presses": 0, "f_answered": 0, "sprint_frames": 0, "hits_landed": 0}
var was_carrier: int = -1
var was_down: bool = false
var pass_cool: int = -1000
var pass_out: int = -1          # the frame my pass left (waiting for a mate to take it)
var key_wait: Dictionary = {}   # key -> frame it went down, until the core answers
var answers: Dictionary = {}    # key -> [count, sum frames, worst, unanswered]
var hints: Array = []
var last_hint: String = ""
var ev: Dictionary = {}


func _bot_setup(c) -> void:
	ctx = c
	hand = TLHand.create(ctx, "perfect" if HAND == "idle" else HAND)
	var m: Variant = ctx.read_json("match.json")
	var c2: Variant = ctx.read_json(String((m as Dictionary).get("cartridge", "hockey.regular.cartridge.json"))) if m is Dictionary else null
	if c2 is Dictionary:
		cart = c2
	if cart.get("game") is Dictionary and (cart["game"] as Dictionary).get("rink") is Dictionary:
		var rk: Dictionary = cart["game"]["rink"]
		net_x = maxf(4.0, float(rk.get("length_m", 90.0)) * 0.5 - 4.0)
		goal_w = float(rk.get("goal_width_m", 4.0))


func _snap() -> Dictionary:
	var sn: Variant = ctx.root.get_meta(&"rink_snap", {})
	return sn if sn is Dictionary else {}


func _v(x: Variant) -> Vector2:
	return x if x is Vector2 else Vector2.ZERO


func _can(verb: String) -> bool:
	return VERBS.has(verb)


## The direction on W A S D in the camera's frame (W away from the lens), as TLHand.steer wants it (x right, y down).
func _steer(s: Dictionary, want: Vector2) -> void:
	if want.length() < 0.4:
		hand.steer(&"k_a", &"k_d", &"k_w", &"k_s", Vector2.ZERO)
		return
	var cy: float = deg_to_rad(float(s["cam_yaw"]))
	var w: Vector2 = want.normalized()
	var kx: float = w.dot(Vector2(-sin(cy), cos(cy)))
	var ky: float = w.dot(Vector2(cos(cy), sin(cy)))
	hand.steer(&"k_a", &"k_d", &"k_w", &"k_s", Vector2(kx, -ky))


func _button(action: StringName, on: bool) -> void:
	if on:
		hand.press(action)
	else:
		hand.release(action)


## The key's answer: from the frame the key went down (the raw devices the pack sent) to the frame the core shows it.
func _answer_watch(s: Dictionary, me: Dictionary) -> void:
	var raw: Dictionary = s.get("raw", {})
	var down: Array = raw.get("Down", [])
	var f: int = int(ctx.frame)
	var got: Dictionary = {
		"LeftMouseButton": int(me.get("ChargeFrames", 0)) > 0 or bool(me.get("bShotThisFrame", false)) or bool(me.get("bLiftThisFrame", false)) or int(me.get("CrossHoldFrames", 0)) > 0 or bool(me.get("bContactCross", false)) or int(me.get("LiftWindupLeft", 0)) > 0,
		"RightMouseButton": int(me.get("PassChargeFrames", 0)) > 0 or bool(me.get("bPassThisFrame", false)) or int(me.get("CheckWindupLeft", 0)) > 0 or int(me.get("CheckWindow", 0)) > 0 or bool(me.get("bCheckThisFrame", false)),
		"SpaceBar": bool(me.get("bPokeThisFrame", false)) or int(me.get("PokeWindow", 0)) > 0 or bool(me.get("bDekeThisFrame", false)) or int(me.get("DekeFrames", 0)) > 0,
		"F": bool(me.get("bAbilityThisFrame", false)) or String(me.get("AbilityArmed", "")) != "",
		"LeftShift": bool(me.get("bSprinting", false)),
	}
	for k: String in got:
		var is_down: bool = down.has(k)
		if is_down and not key_wait.has(k):
			key_wait[k] = f
		if key_wait.has(k) and (got[k] or not is_down):
			var dt: int = f - int(key_wait[k])
			var a: Array = answers.get(k, [0, 0, 0, 0])
			if got[k]:
				a[0] += 1
				a[1] += dt
				a[2] = maxi(a[2], dt)
			else:
				a[3] += 1          # released before the core showed anything
			answers[k] = a
			key_wait.erase(k)
		elif not is_down:
			key_wait.erase(k)


func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.tap(StringName("level_" + LEVEL))
		return
	var s: Dictionary = ctx.pack_state()
	if frame >= MAX_FRAMES or bool(s.get("over", false)):
		done = true
		ctx.input.release_all()
		return
	var sn: Dictionary = _snap()
	if sn.is_empty() or not sn.has("Skaters") or HAND == "idle":
		return
	var sk: Array = sn.get("Skaters", [])
	var hi: int = int(sn.get("HumanIndex", 0))
	var meS: Dictionary = sk[hi]
	var team: int = int(meS["Team"])
	var me: Vector2 = _v(meS["Pos"])
	var puck: Vector2 = _v(sn["Puck"]["Pos"])
	var pv: Vector2 = _v(sn["Puck"]["Vel"])
	var carrier: int = int(sn.get("Carrier", -1))
	var net := Vector2(net_x if team == 0 else -net_x, 0.0)
	var own := -net
	_answer_watch(s, meS)
	_count(sn, hi, team, frame)
	var h: String = str(ctx.root.get_meta(&"rink_hint", ""))
	if h != last_hint:
		if h != "" and hints.size() < 30:
			hints.append("%d %s" % [frame, h])
		last_hint = h
	var down: bool = bool(meS.get("IsDown", false))
	if down:
		n["down_frames"] += 1
	var rivals: Array = []
	var mates: Array = []
	for i: int in sk.size():
		if i == hi:
			continue
		var o: Dictionary = sk[i]
		if bool(o.get("InBox", false)):
			continue
		if int(o["Team"]) == team:
			mates.append(i)
		else:
			rivals.append(i)
	var want: Vector2 = Vector2.ZERO
	var sprint: bool = false
	var lmb: bool = false
	var rmb_tap: bool = false
	var space_tap: bool = false
	var f_tap: bool = false
	var aim: Vector2 = puck
	var phase: int = int(sn.get("Phase", 0))
	var near_rival: float = 1e9
	for r: int in rivals:
		near_rival = minf(near_rival, me.distance_to(_v(sk[r]["Pos"])))
	var trick: String = String(meS.get("AbilityArmed", ""))
	var slot: int = int(meS.get("AbilitySlot", -1))
	var charges: int = int(meS.get("AbilityCharges", -1))
	var trick_ready: bool = slot >= 0 and charges != 0 and int(meS.get("AbilityReadyFrame", 0)) <= int(sn.get("Frame", 0))
	var kind: String = _trick_kind(slot) if trick_ready else ""
	if phase == 3:                                       # a faceoff: still, then the left button at the drop
		aim = net
		lmb = int(sn.get("FaceoffCountdown", 0)) <= 2 and _can("shoot")
	elif carrier == hi:
		n["carry_frames"] += 1
		var d_net: float = me.distance_to(net)
		want = net - me
		sprint = _can("sprint") and d_net > 22.0 and near_rival > 4.0
		# a pass: a rival closing within 3.5 m and a mate open further up the ice
		var best: int = -1
		var best_score: float = -1e9
		for m: int in mates:
			var mp: Vector2 = _v(sk[m]["Pos"])
			if bool(sk[m].get("IsDown", false)):
				continue
			var open: float = 1e9
			for r: int in rivals:
				open = minf(open, _seg_dist(_v(sk[r]["Pos"]), me, mp))
			var up: float = (mp - me).dot((net - me).normalized())
			var dist: float = me.distance_to(mp)
			if open > 2.5 and dist > 5.0 and dist < 28.0:
				var score: float = open + up * 0.3 - absf(dist - 14.0) * 0.1
				if score > best_score:
					best_score = score
					best = m
		if shot_hold > 0:
			lmb = true
			aim = aim_pt
			shot_hold -= 1
		elif kind == "shotgun" and d_net < 24.0 and _can("trick"):
			f_tap = true
		elif kind == "shield" and near_rival < 4.0 and _can("trick"):
			f_tap = true
		elif _can("shoot") and d_net < SHOOT_M and absf(me.y) < goal_w * 3.0 + 4.0 and (me.x * signf(net.x)) < absf(net.x):
			aim_pt = net + Vector2(0.0, (goal_w * 0.3) * (1.0 if me.y < 0.0 else -1.0))
			aim = aim_pt
			shot_len = 12 + (int(frame) % 13) + (20 if trick == "shotgun" else 0)
			shot_hold = shot_len
			lmb = true
			n["shots"] += 1
		elif _can("pass") and best >= 0 and near_rival < 3.0 and d_net > 8.0 and frame - pass_cool > 45:
			aim = _v(sk[best]["Pos"]) + _v(sk[best]["Vel"]) * 0.3
			rmb_tap = true
			pass_cool = frame
		elif false:
			aim_pt = net + Vector2(0.0, (goal_w * 0.3) * (1.0 if me.y < 0.0 else -1.0))
			aim = aim_pt
			shot_len = 12 + (int(frame) % 13) + (20 if trick == "shotgun" else 0)
			shot_hold = shot_len
			lmb = true
			n["shots"] += 1
		else:
			aim = net
	else:
		shot_hold = 0
		if carrier >= 0 and int(sk[carrier]["Team"]) != team:
			var cp: Vector2 = _v(sk[carrier]["Pos"])
			var gap: Vector2 = cp + (own - cp).normalized() * 1.2
			want = gap - me if me.distance_to(cp) > 3.0 else cp - me
			sprint = _can("sprint") and me.distance_to(cp) > 6.0
			aim = cp
			if kind == "hip_check" and me.distance_to(cp) < 7.0 and _can("trick"):
				f_tap = true
			elif kind == "slow_puck" and cp.distance_to(own) < 25.0 and _can("trick"):
				f_tap = true
			elif me.distance_to(cp) < 2.6:
				var closing: float = (_v(meS["Vel"]) - _v(sk[carrier]["Vel"])).dot((cp - me).normalized())
				if _can("check") and (closing > 3.0 or not _can("poke")) and frame % 3 == 0:
					rmb_tap = true
				elif _can("poke") and frame % 3 == 1:
					space_tap = true
		elif carrier >= 0:
			var cp2: Vector2 = _v(sk[carrier]["Pos"])                 # a mate carries: get open ahead and wide
			var spot := cp2 + (net - cp2).normalized() * 9.0 + Vector2(0.0, -6.0 if cp2.y > 0.0 else 6.0)
			want = spot - me
			aim = puck
		else:
			var lead: Vector2 = puck + pv * clampf(me.distance_to(puck) / 14.0, 0.0, 0.6)
			want = lead - me
			sprint = _can("sprint") and me.distance_to(puck) > 10.0
			aim = puck
	if want.length() < 0.6:
		want = Vector2.ZERO
	_steer(s, want)
	_button(&"k_shift", sprint)
	if sprint:
		n["sprint_frames"] += 1
	_button(&"m_left", lmb)
	if rmb_tap:
		hand.tap(&"m_right", 3)
		if carrier == hi:
			n["passes"] += 1
			pass_out = frame
		else:
			n["checks"] += 1
	if space_tap:
		hand.tap(&"k_space", 2)
		n["pokes"] += 1
	if f_tap and frame - int(n.get("f_last", -1000)) > 40:
		hand.tap(&"k_f", 2)
		n["f_presses"] += 1
		n["f_last"] = frame
	hand.set_aim(&"aim", Vector3(aim.x, 0.0, aim.y))
	hand.tick()


func _trick_kind(slot: int) -> String:
	if slot < 0:
		return ""
	var ab: Array = (cart.get("game", {}) as Dictionary).get("abilities", [])
	return String((ab[slot] as Dictionary).get("kind", "")) if slot < ab.size() else ""


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(1e-6, ab.length_squared()), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _count(sn: Dictionary, hi: int, team: int, frame: int) -> void:
	var carrier: int = int(sn.get("Carrier", -1))
	var sk: Array = sn["Skaters"]
	if carrier == hi and was_carrier != hi:
		n["carries"] += 1
		if int(n["first_touch"]) < 0:
			n["first_touch"] = frame
	if was_carrier == hi and carrier >= 0 and carrier != hi and int(sk[carrier]["Team"]) != team:
		n["takes_against"] += 1
	if pass_out >= 0 and carrier >= 0 and carrier != hi:
		if int(sk[carrier]["Team"]) == team:
			n["passes_reached"] += 1
		pass_out = -1
	if pass_out >= 0 and frame - pass_out > 150:
		pass_out = -1
	was_carrier = carrier
	var d: bool = bool(sk[hi].get("IsDown", false))
	if d and not was_down:
		n["downs"] += 1
	was_down = d
	for e: Dictionary in sn.get("Events", []):
		var nm: String = str(e.get("Name", ""))
		var who: int = int(e.get("Who", -1))
		var side: String = "me" if who == hi else ("mate" if who >= 0 and who < sk.size() and int(sk[who]["Team"]) == team else "rival")
		var key: String = nm + ":" + side
		ev[key] = int(ev.get(key, 0)) + 1
	for e: Dictionary in sn.get("EffectEvents", []):
		if str(e.get("Name", "")) == "effect_start":
			var who2: int = int(e.get("Who", -1))
			var side2: String = "me" if who2 == hi else ("mate" if who2 >= 0 and who2 < sk.size() and int(sk[who2]["Team"]) == team else "rival")
			var key2: String = "fx:" + str(e.get("Kind", "")) + ":" + side2
			ev[key2] = int(ev.get(key2, 0)) + 1


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var score: Array = s["rink"]["score"]
	var team: int = int(s.get("team", 0))
	var gf: int = int(score[team])
	var ga: int = int(score[1 - team])
	var ans: Dictionary = {}
	for k: String in answers:
		var a: Array = answers[k]
		ans[k] = {"n": a[0], "mean_f": snappedf(float(a[1]) / maxf(1.0, float(a[0])), 0.1), "worst_f": a[2], "unanswered": a[3]}
	var r: Dictionary = {"ok": done, "won": gf > ga, "goals": gf, "against": ga, "frames": int(ctx.frame), "passes": n["passes"],
		"passes_reached": n["passes_reached"], "down_frames": n["down_frames"], "shots": n["shots"], "taps_lost": int(hand.stats().get("taps_lost", 0)),
		"hand": HAND, "level": LEVEL, "verbs": VERBS, "counts": n, "answers": ans, "events": ev, "hints": hints, "hand_stats": hand.stats()}
	r["summary"] = "%s at %s: %d:%d %s, shots %d, passes %d (reached %d), carries %d, takes against %d, downs %d (%d f), first touch %d" % [HAND,
		LEVEL, gf, ga, "won" if gf > ga else "lost/drawn", n["shots"], n["passes"], n["passes_reached"], n["carries"], n["takes_against"], n["downs"], n["down_frames"], n["first_touch"]]
	return r
