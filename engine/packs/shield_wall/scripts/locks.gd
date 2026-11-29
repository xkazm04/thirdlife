extends RefCounted
## Shield wall's locks (main.gd calls lock_all every live frame): who faces whom.

var g                                  ## main.gd


func live_foes(f) -> Array:
	var out: Array = []
	for o in g.fighters:
		if o.side != f.side and o.in_play and o.st != "KO":
			out.append(o)
	return out


func nearest(f, list: Array):
	var best = null
	var bd: float = 1e9
	for o in list:
		var d: float = f.dist_to(o)
		if d < bd - 0.001:
			bd = d
			best = o
	return best


## Every fighter faces one foe. Yours: the soft lock (tune.lock): your lock stays until he falls; a foe that starts a
## blow at you from beside or behind takes it when yours is not swinging, and a much nearer foe takes it when yours is far;
## TAB picks the next foe and holds him `tab_hold` frames. The mate goes for the raider on you that you are not facing,
## else the nearest. A raider keeps his man; his tier's `gank` share joins his partner on a crew man who shows him his back.
func lock_all(fresh: bool = false) -> void:
	var lk: Dictionary = g.tune["lock"]
	for f in g.fighters:
		if not f.in_play or f.st == "KO":
			continue
		var foes: Array = live_foes(f)
		if foes.is_empty():
			f.foe = null if fresh else f.foe
			continue
		var cur = f.foe if (f.foe != null and f.foe in foes) else null
		var want = cur
		if f == g.you:
			want = your_lock(cur, foes, lk, fresh)
		elif f == g.mate:
			want = mate_lock(cur, foes)
		else:
			want = raider_lock(f, cur, fresh)
		if want == null:
			want = nearest(f, foes)
		if want != f.foe:
			if f == g.you and f.foe != null:
				g.lock_switches += 1
			f.foe = want
			if g.brains.has(f.id):
				g.brains[f.id].retarget(want)
	if g.you.foe != null:
		g.rival = g.you.foe


func your_lock(cur, foes: Array, lk: Dictionary, fresh: bool):
	if fresh or cur == null:
		return nearest(g.you, foes)
	if g.ctx.input.just_pressed(&"lock") and foes.size() > 1:
		g.lock_hold = int(lk["tab_hold"])
		return foes[(foes.find(cur) + 1) % foes.size()]
	if g.lock_hold > 0:
		g.lock_hold -= 1
		return cur
	if not bool(lk["soft"]):
		return cur
	for o in foes:
		if o != cur and o.foe == g.you and o.st == "WINDUP" and not (cur.st in ["WINDUP", "ACTIVE"]) and o.dist_to(g.you) < float(lk["threat_m"]):
			return o
	var near = nearest(g.you, foes)
	if near != cur and g.you.dist_to(cur) > float(lk["far_m"]) and g.you.dist_to(near) + float(lk["nearer_m"]) < g.you.dist_to(cur):
		return near
	return cur


func mate_lock(cur, foes: Array):
	for o in foes:
		if o.foe == g.you and o != g.you.foe:
			return o                                   # the raider on your back is his
	if foes.size() > 1 and g.you.foe != null and g.you.foe in foes:
		for o in foes:
			if o != g.you.foe:
				return o                               # two on two: he takes the other one
	return cur if cur != null else nearest(g.mate, foes)


func raider_lock(f, cur, fresh: bool):
	var crew: Array = live_foes(f)
	if fresh or cur == null:
		var i: int = g.raiders.find(f)
		var man = g.you if i == 0 else g.mate
		return man if man in crew else nearest(f, crew)
	if g.ctx.frame % int(g.tune["lock"]["raider_every"]) != g.raiders.find(f) * 7:
		return cur
	var tier: Dictionary = g.rivals["tiers"][str(f.cfg.get("tier_id", "rung1"))]
	if g.ctx.rng.randf() >= float(tier.get("gank", 0.0)):
		return cur
	for o in crew:                                     # a crew man fighting my partner with his back to me
		if o.foe != null and o.foe != f and o.foe.side == f.side and o.forward().dot(o.dir_to(f)) < 0.0:
			return o
	return cur
