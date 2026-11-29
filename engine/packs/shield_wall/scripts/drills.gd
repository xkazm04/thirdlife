extends RefCounted
## Shield wall's drills (data/drills.json): the duel's contact bots one against one, and the shield's scenes (step 2)
## with a second raider (`second`: {rung, at: [x, z, facing], script}). The mate is benched; the raiders' minds are off
## and each plays his own script (actions by drill frame; an action that cannot start yet waits up to 40 frames).

var g                                  ## main.gd
var actors: Array = []                 ## [{f, script, wait: [], release}]


func start(d: Dictionary) -> void:
	g.gym = false
	var key: String = str(g.rivals["drill_rivals"][int(d.get("rung", 0))])
	var sec: Dictionary = d.get("second", {})
	var key2: String = str(g.rivals["drill_rivals"][int(sec.get("rung", 1))]) if not sec.is_empty() else ""
	if key2 == key:
		push_error("drills.json: drill %s: the second raider must be another archetype" % d["id"])
		key2 = ""
	for f in g.raiders:
		g._bench(f, true)
	g._bench(g.mate, true)
	g.raiders = [g.pool[key]]
	if key2 != "":
		g.raiders.append(g.pool[key2])
	g.fighters = [g.you] + g.raiders
	g.brains = {}
	for f in g.raiders:
		g._bench(f, false)
		var b = g.ctx.load_script("scripts/brain.gd").new()
		g.brains[f.id] = b
		f.cfg["tier_id"] = str(f.cfg["tier"])
		f.foe = g.you
		b.setup(g, f, g.you, f.cfg, g.rivals["tiers"][str(f.cfg["tier"])])
	g.you.foe = g.pool[key]
	g.rival = g.pool[key]
	g._start_round()
	g.drill = d
	g.show.banner("", 1)
	if d.has("view"):
		g.show.view_i = maxi(0, g.show.views.find(StringName(d["view"])))
		g.ctx.cameras.activate(g.show.views[g.show.view_i])
	g.drill_t = 0
	g.phase = "fight"
	g.round_rules.start()
	_place(g.you, d["you"])
	_place(g.rival, d["rival"])
	g.rival.foe = g.you
	g.you.foe = g.rival
	actors = [{"f": g.rival, "script": d.get("script", []), "wait": [], "release": -1}]
	if key2 != "":
		var f2 = g.pool[key2]
		_place(f2, sec["at"])
		f2.foe = g.you
		actors.append({"f": f2, "script": sec.get("script", []), "wait": [], "release": -1})
	var rs: Dictionary = d.get("rival_set", {})
	for k: String in rs:
		match k:
			"stamina":
				g.rival.stamina = float(rs[k])
			"posture":
				g.rival.posture = float(rs[k])
			"exhausted":
				g.rival.exhausted = bool(rs[k])
			"hp":
				g.rival.hp = float(rs[k])
			_:
				push_error("drills.json: drill %s has the unknown rival_set key %s" % [d["id"], k])


func _place(f, p: Array) -> void:
	f.body.place(Vector3(float(p[0]), 0.05, float(p[1])), float(p[2]))
	f.facing = float(p[2])


func rival_tick() -> void:
	g.drill_t += 1
	for a: Dictionary in actors:
		_act(a)


func _act(a: Dictionary) -> void:
	var r = a["f"]
	r.walk = Vector2.ZERO
	if g.drill_t == int(a["release"]):
		r.block_held = false
	for s: Array in a["script"]:
		if int(s[0]) == g.drill_t:
			(a["wait"] as Array).append(s)
	var wait: Array = a["wait"]
	for i in range(wait.size() - 1, -1, -1):
		var s: Array = wait[i]
		if g.drill_t - int(s[0]) > 40:
			wait.remove_at(i)
			continue
		var act: String = str(s[1])
		var opts: Dictionary = (s[2] as Dictionary).duplicate() if s.size() > 2 else {}
		if act == "hold_block":
			r.block_held = true
			r.press("block")
		elif act == "release":
			r.block_held = false
		elif act == "block_tap":
			r.block_held = true
			r.press("block")
			a["release"] = g.drill_t + 9
		elif act == "walk_in":
			r.walk = Vector2(0, 1)                    # a step toward his foe (held while the script says so: one frame each)
		elif act == "roll_in":
			if not r.act("roll", {"dir": (r.to_foe() + Vector3(-r.to_foe().z, 0, r.to_foe().x) * 0.4).normalized()}):
				continue
		elif act == "dodge_side":
			if not r.act("dodge", {"dir": Vector3(-r.to_foe().z, 0, r.to_foe().x)}):
				continue
		elif not r.act(act, opts):
			continue
		wait.remove_at(i)
