extends RefCounted
## Half-court 3 v 3: the brain's defence and its state (split out of brain.gd at WP-05-08 to keep both files under
## the size rule). brain.gd extends this file: one brain, one set of rules; this half holds what a defender reads and
## does (the reach clock and its tell, the bite, help on a beaten drive, the guard's spot) and the counters of the
## bot sheet.

var sim
var tune: Dictionary
var rng := RandomNumberGenerator.new()
var mem := {}
## What the minds chose, counted for the bot sheet (WP-05-04a; the duel brain.gd choices). The rivals' (the side at the
## chosen level): bite (a jump at a fake), fake_seen (a fake seen within jumping reach), beaten (a drive past its guard),
## help (a rival leaves his man to meet a beaten drive); the same counted for the person's two mates as mate_<key>.
## Shown as pack_state()["mind"].
var choices := {"bite": 0, "fake_seen": 0, "beaten": 0, "help": 0, "mate_bite": 0, "mate_fake_seen": 0, "mate_beaten": 0, "mate_help": 0}
# a beaten drive (WP-05-08): the carrier, cleared, inside brain.help_d of the rim, his own guard no longer between him
# and the rim (_man_beaten) or on the floor; counted once an episode for the side that defends, once it has lasted that side's
# react_f (a drive its defenders could see; a guard level with his man flickers in and out for a frame or two)
var beat_ep := 0
var beat_on := false
var beat_f := -1
var beat_start := -1
var beat_seen := false
const MARK := {"you": "crane", "mags": "pip", "dex": "moss", "crane": "you", "pip": "mags", "moss": "dex"}
const SPOTS := [[-6.2, 1.6], [6.2, 1.6], [-5.2, 6.6], [5.2, 6.6], [0.0, 8.4], [-2.6, 3.6], [2.6, 3.6]]


func setup(s, t: Dictionary, seed_v: int) -> void:
	sim = s
	tune = t
	rng.seed = hash("half_court.brain|%d" % seed_v)
	for p in sim.all_players:
		mem[p.id] = {"next": 0, "plan": "", "spot": Vector2.ZERO, "queue": [], "hold": 0, "seen": {}, "shoot": false, "pass": false, "turbo": false, "move": Vector2.ZERO, "face": null,
			"reach_c": "", "reach_since": -1, "charge": false, "fakes": {}, "had": false, "help_ep": 0, "help_until": -1}


# how long the other side's carrier has been inside this man's reach (frame 0 of the tell); a new carrier starts it again.
# On frame 0 a defender who means to shove decides so (shove_rate), and from then on he charges.
func _reach_clock(p, m: Dictionary, lv: Dictionary) -> void:
	var c = sim.carrier()
	if c == null or c.team == p.team or c.pos.distance_to(p.pos) > float(tune["steal"]["reach"]):
		m["reach_since"] = -1
		m["charge"] = false
		return
	if int(m["reach_since"]) >= 0 and String(m["reach_c"]) == c.id:
		return
	m["reach_since"] = sim.frame
	m["reach_c"] = c.id
	m["charge"] = float(lv["shove_rate"]) > 0.0 and p.energy > 0.45 and rng.randf() < float(lv["shove_rate"]) * 0.4


# once a frame (the first bot to decide reads it): is the carrier on a beaten drive, and has it lasted long enough to be seen?
func _drive_watch() -> void:
	if beat_f == sim.frame:
		return
	beat_f = sim.frame
	var c = sim.carrier()
	var on: bool = c != null and sim.cleared and sim.hoop_dist(c.pos) < float(tune["brain"]["help_d"]) and _man_beaten(c)
	if on and not beat_on:
		beat_ep += 1
		beat_start = sim.frame
		beat_seen = false
	beat_on = on
	if on and not beat_seen and sim.frame - beat_start >= int(sim.level_t(sim.other(c.team))["react_f"]):
		beat_seen = true
		_note(("mate_" if c.team != "crew" else "") + "beaten")


# his own guard is beside or behind him, or down: the man is beaten, whoever else stands near
func _man_beaten(c) -> bool:
	var g = sim.p_of(MARK[c.id])
	if g.act in ["down", "getup"]:
		return true
	# beaten off the dribble: his guard is no longer between him and the rim (not 0.3 m ahead of him on that line, or
	# more than 1.2 m off it)
	var to_rim: Vector2 = (sim.hoop2() - c.pos).normalized()
	var rel: Vector2 = g.pos - c.pos
	return rel.dot(to_rim) < 0.3 or absf(to_rim.cross(rel)) > 1.2


# help (WP-05-08, E4): on a beaten drive the defender nearest the carrier's line to the rim, the carrier not being his own
# man and the nearest of those free to move, steps into that line with his level's chance `help`, once an episode, for
# twice his think_f. His own man is open.
# He sees the drive as he sees a shot, react_f frames after it began, and answers on that frame if he is free.
func _help(p, m: Dictionary, lv: Dictionary) -> bool:
	if not beat_on or int(m["help_ep"]) == beat_ep or p.act != "free" or sim.frame - beat_start < int(lv["react_f"]):
		return false
	var c = sim.carrier()
	if c == null or MARK[p.id] == c.id:
		return false
	var h: Vector2 = sim.hoop2()
	var best = null
	var best_d := 99.0
	for q in sim.players:
		if q.team != p.team or MARK[q.id] == c.id or q.act != "free":
			continue
		var t := clampf((q.pos - c.pos).dot(h - c.pos) / maxf((h - c.pos).length_squared(), 0.01), 0.0, 1.0)
		var dl: float = (c.pos + (h - c.pos) * t).distance_to(q.pos)
		if dl < best_d:
			best_d = dl
			best = q
	if best != p:
		return false
	m["help_ep"] = beat_ep
	if rng.randf() >= float(lv["help"]):
		return false
	m["plan"] = "help"
	m["help_until"] = sim.frame + 2 * int(lv["think_f"])
	_note_of(p, "help")
	return true


func _tap(m: Dictionary, key: String, at: int, frames: int) -> void:
	m["queue"].append([at, key, true])
	m["queue"].append([at + frames, key, false])


func _busy(m: Dictionary) -> bool:
	return not (m["queue"] as Array).is_empty()


# the defender is behind the carrier: nobody of theirs nearer the hoop within 2 m of his line
func _beaten(p) -> bool:
	var h: Vector2 = sim.hoop2()
	for o in sim.players:
		if o.team != p.team and o.pos.distance_to(h) < p.pos.distance_to(h) and o.pos.distance_to(p.pos) < 2.6:
			return false
	return true


func _defend(p, m: Dictionary, lv: Dictionary) -> void:
	var c = sim.carrier()
	if c == null or _busy(m):
		return
	# never before the tell: the carrier has been inside his reach for tell_f frames (_reach_clock)
	var since := int(m["reach_since"])
	if since < 0 or sim.frame - since < int(tune["brain"]["tell_f"]):
		return
	if rng.randf() < float(lv["steal_rate"]) * 0.35:
		# a charging man shoves (turbo held with the press), any other reaches
		if m["charge"] and p.energy >= float(tune["turbo"]["shove_cost"]):
			m["turbo"] = true
		_tap(m, "pass", sim.frame + 1, 5)


# a pump fake by an opponent within jumping reach, seen react_f to react_f + 3 frames after it (as a shot is seen): once
# per fake, with the level's chance `bite`, he jumps at it as he would at the shot. True when he went up.
func _bite(p, m: Dictionary, lv: Dictionary, late: int) -> bool:
	var answered: Dictionary = m["fakes"]
	for i in range(sim.events.size() - 1, -1, -1):
		var e: Dictionary = sim.events[i]
		var age: int = sim.frame - int(e["frame"])
		if age > late + 3:
			break
		if e["kind"] != "fake" or age < late or int(answered.get(e["by"], -1)) == int(e["frame"]):
			continue
		var o = sim.p_of(String(e["by"]))
		if o == null or o.team == p.team or o.pos.distance_to(p.pos) >= 1.9:
			continue
		answered[e["by"]] = int(e["frame"])
		_note_of(p, "fake_seen")
		if rng.randf() < float(lv["bite"]):
			_note_of(p, "bite")
			# the fake's gather began about 2 frames before it: his jump is timed as for a shot that old (_react)
			var err := rng.randi_range(-int(lv["jump_err_f"]), int(lv["jump_err_f"]))
			_tap(m, "shoot", sim.frame + maxi(1, 3 - (age + 2) + err), 6)
			return true
	return false


func _guard_spot(p, lv: Dictionary) -> Vector2:
	var mk = sim.p_of(MARK[p.id])
	var h: Vector2 = sim.hoop2()
	var gap := float(lv["gap"])
	if sim.owner != mk.id:
		gap += 1.2
	var toward = (h - mk.pos)
	toward = toward.normalized() if toward.length() > 0.1 else Vector2(0, -1)
	var spot: Vector2 = mk.pos + toward * minf(gap, maxf(0.5, mk.pos.distance_to(h) - 0.6))
	# not cleared yet: give the carrier room to take it back, sag to the paint
	if not sim.cleared:
		spot = spot.lerp(h + (mk.pos - h).normalized() * 3.0, 0.5)
	return spot


func _note(k: String) -> void:
	choices[k] = int(choices.get(k, 0)) + 1


# a choice counted for its side: the rivals' under its own name, the person's mates' as mate_<k>
func _note_of(p, k: String) -> void:
	_note(k if p.team != "crew" else "mate_" + k)
