extends "brain_def.gd"
## Half-court 3 v 3: the one brain of all five bots (the human's two mates at PRO, the three rivals at the chosen level).
## It uses every verb the player has, through the same intents the player's keys make (sim.gd): move, turbo, shoot (held),
## pass (held). A level differs only in clumsiness (data/tuning.json "levels"): how late it sees a shot or a drive
## (react_f), how often it re-plans (think_f), how wrong its jump and its release are (jump_err_f, release_err_f), how
## eagerly it reaches and shoves, how loose it guards (gap), how often it bites on a pump fake (bite). Never by standing
## still. Rules a person can read ("brain" in the tuning file; the defence half is brain_def.gd):
## - a reach you can see coming: a defender reaches or shoves only after the carrier has been inside his reach for
##   tell_f frames (he sits on you first); a shover shows it from the first frame of that count: he runs at you on turbo;
## - a fake works: a defender sees a pump fake react_f frames late, as he sees a shot, and jumps at it with his level's
##   chance (ROOKIE bites most, ALL-STAR seldom). The same rule for every bot, the person's mates too;
## - help (WP-05-08): when a carrier has beaten his own guard inside help_d of the rim, the nearest free defender steps into
##   his line with his level's `help` (ROOKIE never, PRO half the time, ALL-STAR nearly always), and the man he left goes
##   to the nearest open spot inside the arc: the pass is the answer.


func decide(p) -> Dictionary:
	if sim.drill != "":
		return _drill(p)
	var m: Dictionary = mem[p.id]
	var lv: Dictionary = sim.level_t(p.team)
	var f: int = sim.frame
	# the queued presses of earlier decisions (a release at the top, the end of a tap)
	var q: Array = m["queue"]
	# a ball taken from him (a steal, a strip) takes his planned presses with it: the shot after a pump fake would
	# otherwise go off as a jump at nothing, straight out of the fake (seen on 6 Dec as a hand pop in bot_match_auto)
	var taken: bool = sim.ball_state == "loose" or (sim.ball_state == "held" and sim.p_of(sim.owner).team != p.team)
	if bool(m["had"]) and sim.owner != p.id and taken:
		q.clear()
		m["shoot"] = false
		m["pass"] = false
	m["had"] = sim.owner == p.id and sim.ball_state == "held"
	for i in range(q.size() - 1, -1, -1):
		if int(q[i][0]) <= f:
			m[q[i][1]] = q[i][2]
			q.remove_at(i)
	_drive_watch()
	_reach_clock(p, m, lv)
	# a beaten drive is answered as it is seen (react_f), not at the next plan (WP-05-08)
	if sim.side != p.team and m["plan"] != "help":
		_help(p, m, lv)
	if f >= int(m["next"]) and p.act == "free":
		m["next"] = f + int(lv["think_f"]) + rng.randi_range(0, 4)
		_think(p, m, lv)
	_react(p, m, lv)
	_steer(p, m, lv)
	# the shover's tell: he comes at you on turbo for the whole count
	if m["charge"] and m["plan"] == "guard":
		m["turbo"] = true
	return {"move": m["move"], "turbo": m["turbo"], "shoot": m["shoot"], "pass": m["pass"], "face": m["face"]}


# a drill's other part (sim.gd DRILLS): the shooter shoots on cue, the dunker drives and dunks, the rest stand set
func _drill(p) -> Dictionary:
	var k: int = sim.frame - sim.drill_f
	var it := {"move": Vector2.ZERO, "turbo": false, "shoot": false, "pass": false, "face": null}
	match sim.drill:
		"block":
			if p.id == "crane":
				it["shoot"] = k >= 20 and k < 20 + int(tune["shoot"]["gather_f"]) + int(tune["shoot"]["apex_f"])
		"block_dunk":
			if p.id == "crane":
				it["move"] = Vector2(0, -1) if k < 40 else Vector2.ZERO
				it["turbo"] = k < 40
				it["shoot"] = k >= 8 and k < 14
		"drive", "steal", "steal_back", "shove":
			if p.id == "crane" and sim.drill == "drive":
				it["face"] = Vector2(0, 1)
	return it


# ----------------------------------------------------------------------------- the plan, every think_f frames
func _think(p, m: Dictionary, lv: Dictionary) -> void:
	m["turbo"] = false
	if sim.ball_state in ["dead", "none"]:
		m["plan"] = "space"
		return
	if sim.owner == p.id and sim.ball_state == "held":
		_carry(p, m, lv)
	elif sim.ball_state == "loose" or sim.ball_state == "shot":
		m["plan"] = "ball"
	elif sim.side == p.team:
		m["plan"] = "space"
	else:
		# a helper keeps to the line for his count, then goes back to his man (WP-05-08)
		if m["plan"] == "help" and sim.frame < int(m["help_until"]):
			return
		m["plan"] = "guard"
		_defend(p, m, lv)


func _carry(p, m: Dictionary, lv: Dictionary) -> void:
	var d: float = sim.hoop_dist(p.pos)
	var arc := float(tune["court"]["arc"])
	var press := _pressure(p)
	m["hold"] = int(m["hold"]) + int(lv["think_f"])
	if _busy(m):
		return
	# a mate who hears the person call gives it to him when the lane is clear (NBA Jam's partner): before the clear too,
	# when the person stands past the arc; otherwise a mate plays his own ball (neither carrying nor ignoring the person)
	var you = sim.p_of("you")
	var called: bool = p.team == you.team and p.id != "you" and you.data.has("called") and sim.frame - int(you.data["called"]) < 45 and _lane_to(p, you) > 0.8 and _pressure(you) > float(lv["shot_open"])
	if not sim.cleared:
		m["plan"] = "clear"
		if called and sim.hoop_dist(you.pos) > float(tune["court"]["arc"]):
			_pass_to(p, m, you, lv)
			return
		var mate = _open_mate(p, true)
		if mate != null and press < 1.4 and rng.randf() < 0.5:
			_pass_to(p, m, mate, lv)
		return
	var clock: int = sim.shot_clock
	var hold := int(m["hold"])
	# a pass must be able to pay (NBA Jam's CPU partner): a bot who has just caught it with an open look (no hand within
	# its level's shot_open) and a shot worth its level's shot_q takes it at once
	if p.data.has("caught") and sim.frame - int(p.data["caught"]) < 45 and _pressure(p) > float(lv["shot_open"]) and sim.shot_odds(p, "good") >= float(lv["shot_q"]):
		p.data.erase("caught")
		_shoot(p, m, lv)
		return
	# a mate called (the human): give it to him when the lane to him is clear, unless the mate stands open with a shot
	# worth taking himself (then the open look comes first, as above)
	if called and (_pressure(p) <= float(lv["shot_open"]) or sim.shot_odds(p, "good") < float(lv["shot_q"])):
		_pass_to(p, m, you, lv)
		return
	if clock < 150:
		_shoot(p, m, lv)
		return
	var lane := _lane_open(p)
	var beaten := _beaten(p)
	var dk: Dictionary = tune["dunk"]
	if d <= float(dk["range"]) and d >= float(dk["min"]) and (lane or beaten) and p.energy > 0.25 and rng.randf() < float(lv["drive"]):
		m["plan"] = "dunk"
		m["turbo"] = true
		_tap(m, "shoot", sim.frame + 2, 6)
		return
	if d <= float(tune["layup"]["range"]) and p.vel.length() > 1.6:
		_shoot(p, m, lv)
		return
	# an open lane is the best shot there is (NBA Jam): take it with turbo, and look again soon
	if (lane or beaten) and d < 7.0 and d > float(dk["range"]) and p.energy > 0.35 and rng.randf() < float(lv["drive"]) * 0.7:
		m["plan"] = "drive"
		m["turbo"] = true
		m["next"] = sim.frame + 5
		return
	# the shot it has against the best pass it has (the game's own odds, as a player learns them)
	var mine: float = sim.shot_odds(p, "good")
	var best = null
	var best_q := 0.0
	for q in sim.players:
		if q.team != p.team or q == p or q.act in ["down", "getup"] or q.y > 0.1:
			continue
		if _lane_to(p, q) < 0.8:
			continue
		var qq: float = sim.shot_odds(q, "good") * (1.0 if sim.hoop_dist(q.pos) <= arc else 2.0) / (1.0 if d <= arc else 2.0)
		# the person is the one the game is for (NBA Jam): mates look for him first when he stands open
		if q.id == "you":
			qq += float(tune["feed_you"])
		if qq > best_q:
			best_q = qq
			best = q
	var settle := 40 + int(m.get("settle", 0))
	if hold > settle and mine >= float(lv["shot_q"]) and mine >= best_q - 0.04:
		_shoot(p, m, lv)
		return
	if best != null and best_q > mine + 0.06 and hold > 20 and rng.randf() < 0.75:
		_pass_to(p, m, best, lv)
		return
	if hold > 330:
		if mine > 0.22 or best == null:
			_shoot(p, m, lv)
		else:
			_pass_to(p, m, best, lv)
		return
	m["plan"] = "drive" if (lane or beaten) and rng.randf() < float(lv["drive"]) else "probe"
	m["turbo"] = m["plan"] == "drive" and p.energy > 0.4 and d < 7.5


# the clearance of the lane from p to q: the nearest opponent hand to the segment
func _lane_to(p, q) -> float:
	var seg: Vector2 = q.pos - p.pos
	var near := 99.0
	for o in sim.players:
		if o.team == p.team:
			continue
		var t := clampf((o.pos - p.pos).dot(seg) / maxf(seg.length_squared(), 0.01), 0.0, 1.0)
		near = minf(near, (p.pos + seg * t).distance_to(o.pos))
	return near


func _shoot(p, m: Dictionary, lv: Dictionary) -> void:
	m["plan"] = "shoot"
	# a hand in its face: sometimes a pump fake first (a 2-frame flick), and the shot once the defender has left the floor
	if _pressure(p) < 1.4 and rng.randf() < float(lv["fake"]) and sim.frame >= int(m.get("faked", -999)) + 120:
		m["faked"] = sim.frame
		_tap(m, "shoot", sim.frame + 1, 2)
		var s0: Dictionary = tune["shoot"]
		var err0 := rng.randi_range(-int(lv["release_err_f"]), int(lv["release_err_f"]))
		_tap(m, "shoot", sim.frame + 1 + int(s0["fake_recover_f"]) + 2, maxi(8, int(s0["gather_f"]) + int(s0["apex_f"]) + err0))
		m["hold"] = 0
		return
	var s: Dictionary = tune["shoot"]
	var err := rng.randi_range(-int(lv["release_err_f"]), int(lv["release_err_f"]))
	var hold := int(s["gather_f"]) + int(s["apex_f"]) + err
	_tap(m, "shoot", sim.frame + 1, maxi(8, hold))
	m["hold"] = 0
	m["settle"] = rng.randi_range(0, 60)


func _pass_to(p, m: Dictionary, mate, lv: Dictionary) -> void:
	m["plan"] = "pass"
	p.data["to"] = mate.id
	# a clumsy pass goes to the wrong man now and then
	if rng.randf() < float(lv["pass_err"]):
		p.data.erase("to")
	_tap(m, "pass", sim.frame + 1, 4)
	m["hold"] = 0
	m["settle"] = rng.randi_range(0, 60)


func _pressure(p) -> float:
	var near := 99.0
	for o in sim.players:
		if o.team != p.team and o.act not in ["down", "getup"]:
			near = minf(near, o.pos.distance_to(p.pos))
	return near


func _open(q) -> float:
	return _pressure(q)


func _lane_open(p) -> bool:
	var h: Vector2 = sim.hoop2()
	var seg = h - p.pos
	for o in sim.players:
		if o.team == p.team:
			continue
		var t := clampf((o.pos - p.pos).dot(seg) / maxf(seg.length_squared(), 0.01), 0.0, 1.0)
		if (p.pos + seg * t).distance_to(o.pos) < float(tune["dunk"]["lane"]):
			return false
	return true


func _open_mate(p, outside: bool):
	var best = null
	var best_v := 1.6
	for q in sim.players:
		if q.team != p.team or q == p or q.act in ["down", "getup"]:
			continue
		if outside and sim.hoop_dist(q.pos) <= float(tune["court"]["arc"]):
			continue
		# the lane from the passer to him: no hand in it
		var v := _open(q)
		var seg: Vector2 = q.pos - p.pos
		for o in sim.players:
			if o.team == p.team:
				continue
			var t := clampf((o.pos - p.pos).dot(seg) / maxf(seg.length_squared(), 0.01), 0.0, 1.0)
			v = minf(v, (p.pos + seg * t).distance_to(o.pos) * 1.4)
		if v > best_v:
			best_v = v
			best = q
	return best


# ----------------------------------------------------------------------------- what it answers, every frame (late)
func _age(o) -> int:
	# frames since a shooter or a dunker started (what a defender has been seeing)
	match o.act:
		"gather", "dunk_gather":
			return o.af
		"air_shot":
			return int(tune["shoot"]["gather_f"]) + o.af
		"dunk":
			return int(tune["dunk"]["gather_f"]) + o.af
		"layup":
			return o.af
	return -1


func _react(p, m: Dictionary, lv: Dictionary) -> void:
	if p.act != "free" or _busy(m):
		return
	var late := int(lv["react_f"])
	if _bite(p, m, lv, late):
		return
	var seen: Dictionary = m["seen"]
	for o in sim.players:
		if o.team == p.team:
			continue
		# a shooter or a dunker it can reach: it sees him react_f frames after he started, and jumps with him
		var age := _age(o)
		if age < late or age > late + 3 or seen.get(o.id, -1) == sim.frame - age:
			continue
		var near: float = o.pos.distance_to(p.pos)
		var rim_near: float = sim.hoop_dist(p.pos)
		if near < 1.9 or (o.act in ["dunk_gather", "dunk", "layup"] and rim_near < 2.4 and near < 4.0):
			seen[o.id] = sim.frame - age
			var err := rng.randi_range(-int(lv["jump_err_f"]), int(lv["jump_err_f"]))
			# the hand peaks about 27 frames after the press: a jump shot is at its top 30 frames after its start
			var want := 3 if o.act in ["gather", "air_shot"] else (14 if o.act in ["dunk_gather", "dunk"] else 0)
			_tap(m, "shoot", sim.frame + maxi(1, want - age + err), 6)
			return
	# a loose ball over its head, in reach: go up for it
	if sim.ball_state == "loose" and sim.ball.y > 2.0 and sim.ball.y < 3.4 and Vector2(sim.ball.x, sim.ball.z).distance_to(p.pos) < 1.2 and sim.ball_vel.y < 0.5:
		_tap(m, "shoot", sim.frame + maxi(1, late / 2), 6)


# ----------------------------------------------------------------------------- where it goes, every frame
func _steer(p, m: Dictionary, lv: Dictionary) -> void:
	var to: Vector2 = p.pos
	var face: Variant = null
	var h: Vector2 = sim.hoop2()
	var arc := float(tune["court"]["arc"])
	match String(m["plan"]):
		"clear":
			var out: Vector2 = (p.pos - h)
			out = out.normalized() if out.length() > 0.1 else Vector2(0, 1)
			to = h + out * (arc + 1.0)
		"drive", "dunk":
			to = h + (p.pos - h).normalized() * 0.8
		"probe":
			# work toward a spot, turning the ball away from a defender who closes in (the far side: a shielded ball)
			to = _spot(p)
			for o in sim.players:
				if o.team != p.team and o.pos.distance_to(p.pos) < 1.4:
					to = p.pos + (p.pos - o.pos).normalized() * 1.5
		"shoot", "pass":
			to = p.pos
		"space":
			to = _spot(p)
			# his man left to help: the open man goes to the nearest spot inside the arc on his own side (E5)
			if String(mem[MARK[p.id]]["plan"]) == "help":
				to = _open_spot(p)
			if sim.ball_state == "dead" and sim.dead_to == p.team:
				to = Vector2(sim.dead_from.x, sim.dead_from.z)
		"ball":
			to = _ball_chase(p)
		"help":
			# on the carrier's line to the rim, 1.6 m in front of him, facing him
			var hc = sim.carrier()
			if hc != null:
				to = hc.pos + (h - hc.pos).normalized() * minf(1.6, hc.pos.distance_to(h))
				face = hc.pos - p.pos
		"guard":
			to = _guard_spot(p, lv)
			var c = sim.carrier()
			face = (c.pos - p.pos) if c != null else (sim.p_of(MARK[p.id]).pos - p.pos)
			# a man who means to shove runs at the carrier (the charge a person sees coming)
			if m["charge"] and c != null:
				to = c.pos
	if sim.ball_state == "shot" or sim.ball_state == "loose":
		to = _ball_chase(p)
	var v = to - p.pos
	var mv := Vector2.ZERO
	if v.length() > 0.25:
		mv = v.normalized() * float(lv["speed"])
		if v.length() < 1.0:
			mv *= v.length()
	m["move"] = mv
	m["face"] = face
	if m["plan"] == "ball" and v.length() > 3.0 and p.energy > 0.3:
		m["turbo"] = true


func _spot(p) -> Vector2:
	var m: Dictionary = mem[p.id]
	var best := Vector2(m["spot"])
	# every brain.spot_f frames he looks again, and never picks the spot he stands on: an off-ball man cuts, his guard
	# follows (WP-05-07 E0b: men stood 150 to 400 frames on a spot the old pick chose again)
	if best == Vector2.ZERO or sim.frame % int(tune["brain"]["spot_f"]) == 0:
		var best_v := -99.0
		for s in SPOTS:
			var sp := Vector2(s[0], s[1])
			var v := 0.0
			for q in sim.players:
				if q.team == p.team and q != p:
					v += minf(sp.distance_to(q.pos), 6.0)
			v -= sp.distance_to(p.pos) * 0.2
			if sp == Vector2(m["spot"]):
				continue
			if v > best_v:
				best_v = v
				best = sp
		m["spot"] = best
	return best


# the nearest of SPOTS inside the arc on his own side of the court (E5, WP-05-08)
func _open_spot(p) -> Vector2:
	var h: Vector2 = sim.hoop2()
	var best := _spot(p)
	var best_d := 99.0
	for s in SPOTS:
		var sp := Vector2(s[0], s[1])
		if sp.distance_to(h) > float(tune["court"]["arc"]) or sp.x * p.pos.x < 0.0:
			continue
		if sp.distance_to(p.pos) < best_d:
			best_d = sp.distance_to(p.pos)
			best = sp
	return best


func _ball_chase(p) -> Vector2:
	var b := Vector2(sim.ball.x, sim.ball.z)
	# the two nearest of each side go for it; the third holds back
	var rank := 0
	for q in sim.players:
		if q.team == p.team and q != p and q.pos.distance_to(b) < p.pos.distance_to(b):
			rank += 1
	if sim.ball_state == "shot":
		var h: Vector2 = sim.hoop2()
		if rank <= 1:
			return h + (p.pos - h).normalized() * 1.6
		return _spot(p)
	if rank <= 1:
		return b
	return _spot(p)
