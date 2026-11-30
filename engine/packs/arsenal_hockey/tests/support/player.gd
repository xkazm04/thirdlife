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
var VERBS: Array = ["sprint", "shoot", "pass", "check", "lift", "poke", "trick"]
var MAX_FRAMES: int = 36000
const SHOOT_M: float = 17.0
## A newcomer shoots sooner and quicker (a snap from 22 m, a 6-11 frame wind-up) and gives the puck back to the nearest mate
## when a man is on him: what a person new to the game does with a puck he cannot keep (step 4: a newcomer who held it lost it).
func shoot_m() -> float:
	return 22.0 if HAND == "newcomer" else SHOOT_M

var ctx
var hand: TLHand
var cart: Dictionary = {}
var was_lmb: bool = false
var fo_was_phase: int = -1
var fo_tapped: bool = false
var shot_wait: int = -1
var done: bool = false
var net_x: float = 41.0
var goal_w: float = 4.0
var shot_hold: int = 0
## Step 5 (30 Nov): frames the left button stays up after a shot's hold. Without it the player decided the next shot on
## the frame the last hold ended, so the button never came up: one press held for seconds (seed 1 of the first 30 s: a
## 224-frame carry to the crease with the button down, no shot), counted as 46 "wind-ups" a match at rookie.
var shot_rest: int = 0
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
	var a: float = atan2(w.dot(Vector2(-sin(cy), cos(cy))), w.dot(Vector2(cos(cy), sin(cy))))
	# a person holds W while the target is roughly ahead (the lens turns with him: W+D held for long walks him in a
	# circle), adds a side key for a real turn, and pulls back (S) for what is behind him
	var x: float = 0.0
	var y: float = 0.0
	var ad: float = absf(rad_to_deg(a))
	if ad <= 25.0:
		y = -1.0
	elif ad <= 80.0:
		y = -1.0
		x = signf(a)
	elif ad <= 125.0:
		x = signf(a)
	else:
		y = 1.0
	hand.steer(&"k_a", &"k_d", &"k_w", &"k_s", Vector2(x, y))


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
		# a poke pressed in its cooldown is the pack's to keep (main.gd POKE_BUFFER, 8 frames): it answers late, after the release
		var late_ok: bool = k == "SpaceBar" and key_wait.has(k) and not is_down and not got[k] and f - int(key_wait[k]) <= 12
		if late_ok:
			continue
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
	if sn.is_empty() or not sn.has("Skaters"):
		return
	_diagnose(sn, frame)
	if HAND == "idle":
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
	var praw: Array = (s.get("raw", {}) as Dictionary).get("Pressed", [])
	if praw.has("LeftMouseButton") and carrier == hi:
		n["windups"] = int(n.get("windups", 0)) + 1      # a real press of the left button with the puck on his stick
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
	var lift_tap: bool = false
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
	# A faceoff: a tap of the left button for the drop (hokej's own hand taps it). Step 4 (30 Nov): the player used to hold the
	# button from the countdown on, and a won draw's release fired a shot from centre ice (42 m; seed 1's carries log: all three
	# won draws). A person decides on the countdown's last frame and his reaction carries the press past the drop; the perfect
	# hand has no reaction (TLHand presses at once) and a press inside the countdown loses the draw (JamSim StepFaceoff, "early"),
	# so it decides on the drop itself.
	var drop: bool = fo_was_phase == 3 and phase != 3
	fo_was_phase = phase
	if phase != 3:
		fo_tapped = false
	if HAND == "perfect" and drop and carrier < 0 and _can("shoot"):
		hand.tap(&"m_left", 2)
	if phase == 3:
		aim = net
		if HAND != "perfect" and int(sn.get("FaceoffCountdown", 0)) <= 1 and not fo_tapped and _can("shoot"):
			hand.tap(&"m_left", 2)
			fo_tapped = true
	elif carrier == hi:
		n["carry_frames"] += 1
		var d_net: float = me.distance_to(net)
		want = net - me
		# thirdjam's novice never sprints (PlaytesterProfile: SprintPct 0): the sprinting carrier's puck rides at full reach and his
		# shield is shorter (skater.sprint.carry_bonus, stick.sweep_sprint_shield_mult)
		sprint = _can("sprint") and d_net > 22.0 and near_rival > 4.0 and HAND != "newcomer"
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
		if shot_rest > 0:
			shot_rest -= 1                                  # the button let go: a person's finger comes up before the next shot
		if shot_hold > 0:
			lmb = true
			aim = aim_pt
			shot_hold -= 1
			if shot_hold == 0:
				shot_rest = {"newcomer": 24, "regular": 12, "sharp": 8}.get(HAND, 4)
		elif kind == "shotgun" and d_net < 24.0 and _can("trick"):
			f_tap = true
		elif kind == "shield" and near_rival < 4.0 and _can("trick"):
			f_tap = true
		elif _can("shoot") and shot_rest == 0 and d_net < shoot_m() and absf(me.y) < goal_w * 3.0 + 4.0 and (me.x * signf(net.x)) < absf(net.x):
			aim_pt = net + Vector2(0.0, (goal_w * 0.3) * (1.0 if me.y < 0.0 else -1.0))
			aim = aim_pt
			shot_len = (6 + (int(frame) % 6) if HAND == "newcomer" else 16 + (int(frame) % 15)) + (20 if trick == "shotgun" else 0)
			shot_hold = shot_len
			lmb = true
			n["shots"] += 1
		elif _can("pass") and best >= 0 and near_rival < 3.0 and d_net > 8.0 and frame - pass_cool > 45:
			aim = _v(sk[best]["Pos"]) + _v(sk[best]["Vel"]) * 0.3
			rmb_tap = true
			pass_cool = frame
		elif HAND == "newcomer" and _can("pass") and near_rival < 2.5 and frame - pass_cool > 45 and mates.size() > 0:
			# a newcomer under pressure gives the puck back to the nearest mate standing, whatever his lane
			var near_m: int = -1
			var near_d: float = 1e9
			for m2: int in mates:
				if not bool(sk[m2].get("IsDown", false)) and me.distance_to(_v(sk[m2]["Pos"])) < near_d:
					near_d = me.distance_to(_v(sk[m2]["Pos"]))
					near_m = m2
			if near_m >= 0 and near_d < 25.0:
				aim = _v(sk[near_m]["Pos"])
				rmb_tap = true
				pass_cool = frame
		else:
			# the stick where the mouse holds it (thirdjam's playtester, JamPlaytester.cpp "Look"): where he skates, bent away from the
			# nearest rival inside the class's pressure distance (newcomer 3 m, regular 4, sharper 5)
			var look: Vector2 = (net - me).normalized()
			var press_m: float = 3.0 if HAND == "newcomer" else (4.0 if HAND == "regular" else 5.0)
			var nr: int = -1
			for r2: int in rivals:
				if nr < 0 or me.distance_to(_v(sk[r2]["Pos"])) < me.distance_to(_v(sk[nr]["Pos"])):
					nr = r2
			if nr >= 0 and near_rival < press_m and near_rival > 1e-3:
				look = (look + (me - _v(sk[nr]["Pos"])).normalized() * 0.8).normalized()
			aim = me + look * 6.0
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
				var in_front: bool = _v(sk[carrier]["Vel"]).dot(me - cp) > 0.0     # he skates towards me
				if _can("check") and closing > 4.0 and frame % 4 == 0:
					rmb_tap = true
				elif _can("lift") and me.distance_to(cp) < 1.9 and frame % 4 == 1:
					lift_tap = true
				elif _can("poke") and in_front and frame % 4 == 2:
					space_tap = true
		elif carrier >= 0:
			# a mate carries: thirdjam's support spot (JamPlaytester.cpp, bMateCarries): 12 m ahead of him, on the far side of the ice
			# (8 m off the middle), never in his lane to the net. Step 4 (29 Nov, 23:25): the old spot, 9 m ahead toward the net, stood in the
			# carrier's shooting lane: the brain passed to him instead (mates' shots 2.8 a match with the idle hand, 1.2 with the newcomer)
			var cp2: Vector2 = _v(sk[carrier]["Pos"])
			var sg: float = signf(net.x)
			var spot := Vector2(clampf(cp2.x * sg + 12.0, -absf(net.x) + 6.0, absf(net.x) - 6.0) * sg, (-8.0 if cp2.y >= 0.0 else 8.0))
			want = spot - me
			if want.length() < 2.0:
				want = want * 0.0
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
	if lmb:
		hand.press(&"m_left")
	elif was_lmb:
		hand.release(&"m_left")
		if carrier == hi:
			shot_wait = frame                            # a shot was let go: the core should show it within a few frames
	was_lmb = lmb
	if rmb_tap:
		hand.tap(&"m_right", 3)
		if carrier == hi:
			n["passes"] += 1
			pass_out = frame
		else:
			n["checks"] += 1
	if lift_tap and carrier != hi:
		hand.tap(&"m_left", 2)
		n["lifts"] = int(n.get("lifts", 0)) + 1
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
	var carried_before: bool = was_carrier == hi        # a shot of his own leaves his blade (a faceoff draw is not one)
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
	if shot_wait >= 0 and frame - shot_wait > 20:
		n["shots_refused"] = int(n.get("shots_refused", 0)) + 1   # the button let go with the puck, and no shot left
		shot_wait = -1
	for e: Dictionary in sn.get("Events", []):
		var nm: String = str(e.get("Name", ""))
		var who: int = int(e.get("Who", -1))
		if nm == "shot" and who == hi:
			shot_wait = -1
			if carried_before:
				n["shot_events"] = int(n.get("shot_events", 0)) + 1
			if carried_before and int(n.get("first_shot", -1)) < 0:
				n["first_shot"] = frame
		if nm == "goal" and int(n.get("first_goal", -1)) < 0:
			n["first_goal"] = frame
		var side: String = "me" if who == hi else ("mate" if who >= 0 and who < sk.size() and int(sk[who]["Team"]) == team else "rival")
		var key: String = nm + ":" + side
		ev[key] = int(ev.get(key, 0)) + 1
	for e: Dictionary in sn.get("EffectEvents", []):
		if str(e.get("Name", "")) == "effect_start":
			var who2: int = int(e.get("Who", -1))
			var side2: String = "me" if who2 == hi else ("mate" if who2 >= 0 and who2 < sk.size() and int(sk[who2]["Team"]) == team else "rival")
			var key2: String = "fx:" + str(e.get("Kind", "")) + ":" + side2
			ev[key2] = int(ev.get(key2, 0)) + 1


## Where the puck is and how it changes hands, for every hand (idle too): the team's share of play, how the human loses
## the puck (the event on that frame or the two before), what becomes of mates' passes to him.
var diag: Dictionary = {"play_f": 0, "f_me": 0, "f_mates": 0, "f_rivals": 0, "f_loose": 0, "lost_poke": 0, "lost_lift": 0, "lost_check": 0,
	"lost_body": 0, "lost_after_pass": 0, "lost_after_shot": 0, "lost_other": 0, "mate_lost": 0, "to_me_passes": 0, "to_me_caught": 0,
	"my_carry_f": 0, "goals_for": 0, "goals_against": 0, "shots_team": 0, "shots_rivals": 0}
var d_was_carrier: int = -1
var d_recent: Array = []          # [frame, name, who, kind] of the last few frames
var d_my_last: String = ""        # what the human last did with the puck: "pass" | "shot" | ""
var d_pass_to_me: int = -1
func _diagnose(sn: Dictionary, frame: int) -> void:
	var sk: Array = sn["Skaters"]
	var hi: int = int(sn["HumanIndex"])
	var team: int = int(sk[hi]["Team"])
	var c: int = int(sn.get("Carrier", -1))
	for e: Dictionary in sn.get("Events", []):
		var nm: String = str(e.get("Name", ""))
		var who: int = int(e.get("Who", -1))
		var side_mine: bool = who >= 0 and who < sk.size() and int(sk[who]["Team"]) == team
		d_recent.append([frame, nm, who, str(e.get("Kind", ""))])
		if nm == "pass" and who == hi:
			d_my_last = "pass"
		elif nm == "shot" and who == hi:
			d_my_last = "shot"
		elif nm == "pass" and side_mine and str(e.get("Kind", "")) == "to_%d" % hi:
			diag["to_me_passes"] += 1
			d_pass_to_me = frame
		elif nm == "goal":
			diag["goals_for" if side_mine else "goals_against"] += 1
		elif nm == "shot":
			diag["shots_team" if side_mine else "shots_rivals"] += 1
	d_recent = d_recent.filter(func(x: Array) -> bool: return frame - int(x[0]) <= 2)
	if int(sn.get("Phase", 0)) == 0:
		diag["play_f"] += 1
		if c < 0:
			diag["f_loose"] += 1
		elif c == hi:
			diag["f_me"] += 1
		elif int(sk[c]["Team"]) == team:
			diag["f_mates"] += 1
		else:
			diag["f_rivals"] += 1
	if c == hi:
		d_my_last = ""
		if d_pass_to_me >= 0:
			diag["to_me_caught"] += 1
			d_pass_to_me = -1
	if d_pass_to_me >= 0 and frame - d_pass_to_me > 120:
		d_pass_to_me = -1
	if d_was_carrier >= 0 and c >= 0 and c != d_was_carrier and int(sk[c]["Team"]) != team and int(sk[d_was_carrier]["Team"]) == team:
		if d_was_carrier != hi:
			diag["mate_lost"] += 1
		else:
			var why: String = "lost_other"
			for x: Array in d_recent:
				if int(x[2]) == c:
					if String(x[1]) == "poke":
						why = "lost_poke"
					elif String(x[1]) == "lift":
						why = "lost_lift"
					elif String(x[1]) == "check":
						why = "lost_check"
					elif String(x[1]) == "possess" and String(x[3]) == "body":
						why = "lost_body"
			diag[why] += 1
	# the puck taken off him after it was loose: his own pass or shot that went to a rival
	if c >= 0 and d_was_carrier < 0 and int(sk[c]["Team"]) != team and d_my_last != "":
		diag["lost_after_" + d_my_last] += 1
		d_my_last = ""
	if c >= 0 and int(sk[c]["Team"]) == team and c != hi:
		d_my_last = ""
	_carry_log(sn, frame, hi, team, c)
	d_was_carrier = c


## Every carry of the human's, for reading one match (step 4's question: why touching the keys loses to standing still):
## when it began and how, where (metres to the rival net, nearest rival), how long, and how it ended (shot, pass, taken by
## a poke / lift / check / body, or loose). The first 80 go in the result as "carries_log".
var c_open: Dictionary = {}
var c_log: Array = []
func _carry_log(sn: Dictionary, frame: int, hi: int, team: int, c: int) -> void:
	var sk: Array = sn["Skaters"]
	var me: Vector2 = _v(sk[hi]["Pos"])
	var net := Vector2(net_x if team == 0 else -net_x, 0.0)
	var near: float = 1e9
	for i: int in sk.size():
		if int(sk[i]["Team"]) != team and not bool(sk[i].get("InBox", false)):
			near = minf(near, me.distance_to(_v(sk[i]["Pos"])))
	if c == hi and d_was_carrier != hi:
		var how: String = "loose"
		for x: Array in d_recent:
			if String(x[1]) == "possess" and int(x[2]) == hi:
				how = "possess:" + String(x[3])
			elif String(x[1]) == "faceoff":
				how = "faceoff"
		c_open = {"at": frame, "how": how, "net0": snappedf(me.distance_to(net), 0.1), "near0": snappedf(near, 0.1), "mates0": int(diag["f_mates"])}
	elif c != hi and d_was_carrier == hi and not c_open.is_empty():
		var end: String = "loose"
		for x: Array in d_recent:
			if int(x[2]) == hi and (String(x[1]) == "shot" or String(x[1]) == "pass"):
				end = String(x[1])
		if c >= 0 and int(sk[c]["Team"]) != team:
			end = "taken"
			for x: Array in d_recent:
				if int(x[2]) == c and ["poke", "lift", "check", "possess"].has(String(x[1])):
					end = "taken:" + String(x[1]) + ("" if String(x[3]) == "" else ":" + String(x[3]))
		elif c >= 0:
			end = "to_mate" if end == "loose" else end
		c_open["f"] = frame - int(c_open["at"])
		c_open["end"] = end
		c_open["net1"] = snappedf(me.distance_to(net), 0.1)
		c_open["near1"] = snappedf(near, 0.1)
		if c_log.size() < 80:
			c_log.append(c_open)
		c_open = {}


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
		"hand": HAND, "level": LEVEL, "verbs": VERBS, "counts": n, "diag": diag, "answers": ans, "events": ev, "hints": hints, "hand_stats": hand.stats(), "carries_log": c_log,
		"shot_refusals": ctx.root.get_meta(&"shot_refusals", {}), "assist": ctx.root.get_meta(&"rink_assist", {})}
	r["summary"] = "%s at %s: %d:%d %s, shots %d, passes %d (reached %d), carries %d, takes against %d, downs %d (%d f), first touch %d" % [HAND,
		LEVEL, gf, ga, "won" if gf > ga else "lost/drawn", n["shots"], n["passes"], n["passes_reached"], n["carries"], n["takes_against"], n["downs"], n["down_frames"], n["first_touch"]]
	return r
