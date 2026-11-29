extends RefCounted
## (sim_base.gd: the state, the helpers and the record; sim_ball.gd: the ball; sim.gd: the frame, the bodies, the verbs, the rules)
## Half-court 3 v 3: the game's own simulation (direction 8). Six bodies and a ball as plain numbers, stepped once a
## frame from one intent per player. No physics body, no node: the view draws what this holds. Deterministic: the only
## randomness is `rng` (the kernel's seeded generator), drawn in a fixed order.
##
## An intent: {"move": Vector2 (world x, z; length <= 1), "turbo": bool, "shoot": bool, "pass": bool} (keys held now).
## The edges (a press, a release) are the simulation's own, so a bot and a person press the same way.

const DT := 1.0 / 60.0
const G := 9.8
const TEAMS := ["crew", "quarry"]
const IDS := ["you", "mags", "dex", "crane", "pip", "moss"]

class P:
	var id: String
	var team: String
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var face := 0.0              # radians; 0 = facing -z (toward the hoop from the top), the rig's own convention
	var y := 0.0
	var vy := 0.0
	var act := "free"
	var af := 0                  # frames in the action
	var energy := 1.0
	var rest := 0
	var turbo := false
	var held_shoot := false
	var held_pass := false
	var stop := 0                # hit-stop frames left
	var push := Vector2.ZERO
	var push_f := 0
	var lock_steal := 0          # no steal before this frame
	var nopick := 0              # no pick-up before this frame
	var bumped := 0              # no new bump before this frame
	var data := {}

var tune: Dictionary
var rng: RandomNumberGenerator
var players: Array = []
var by_id := {}
var frame := 0

# the ball
var ball_state := "held"        # held, pass, shot, loose, dead
var owner := ""                 # the carrier's id while held
var ball := Vector3(0, 1.0, 8.9)
var ball_vel := Vector3.ZERO
var flight := {}                # pass / shot: from, v0, t, T, ...
var last_touch := ""            # a team
var dribble := 0.0

# the rules
var side := "crew"              # the team on offence
var cleared := true
var shot_clock := 0
var clock := 0                  # frames played
var score := {"crew": 0, "quarry": 0}
var over := false
var winner := ""
var dead_f := 0
var dead_to := ""
var dead_from := Vector3.ZERO
var restart_n := 0

# the record
var events: Array = []
var counts := {}
var stats := {}
var verbs := {}
var level := 1
var drill := ""                 # "" = the match; "gym" = you alone, no ball; "ball" = you alone with the ball
var all_players: Array = []


func p_of(id: String) -> P:
	return by_id.get(id, null)


func carrier() -> P:
	return by_id.get(owner, null) if ball_state == "held" else null


func hoop() -> Vector3:
	var h: Array = tune["court"]["hoop"]
	return Vector3(h[0], h[1], h[2])


func hoop2() -> Vector2:
	var h: Array = tune["court"]["hoop"]
	return Vector2(h[0], h[2])


func hoop_dist(at: Vector2) -> float:
	return at.distance_to(hoop2())


func face_dir(p: P) -> Vector2:
	return Vector2(-sin(p.face), -cos(p.face))


func angle_of(v: Vector2) -> float:
	return atan2(-v.x, -v.y)


func other(team: String) -> String:
	return "quarry" if team == "crew" else "crew"


func level_t(team: String) -> Dictionary:
	# the rivals play at the chosen level; the person's two mates always at PRO (NBA Jam's CPU partner): the level is how
	# clumsy the other side is, and the person is the difference on his own
	var lv: Array = tune["levels"]
	return lv[1] if team == "crew" else lv[clampi(level, 0, lv.size() - 1)]


func emit(kind: String, by: String = "", on: String = "", d: Dictionary = {}) -> void:
	var ev := {"kind": kind, "frame": frame, "by": by, "on": on, "data": d}
	events.append(ev)
	if events.size() > 48:
		events.pop_front()
	counts[kind] = int(counts.get(kind, 0)) + 1
	if by != "" and stats.has(by):
		stats[by][kind] = int(stats[by].get(kind, 0)) + 1


# ------------------------------------------------------------------------------------------------ actions
func _to_act(p: P, a: String) -> void:
	p.act = a
	p.af = 0


func _hitstop(a: P, b: P, n: int) -> void:
	if a:
		a.stop = maxi(a.stop, n)
	if b:
		b.stop = maxi(b.stop, n)


func _turn_to(p: P, v: Vector2, rate: float) -> void:
	if v.length() < 0.05:
		return
	var want := angle_of(v)
	var d := wrapf(want - p.face, -PI, PI)
	p.face = wrapf(p.face + clampf(d, -rate * DT, rate * DT), -PI, PI)


func _finish(team: String, why: String) -> void:
	over = true
	winner = team
	emit("match_end", "", "", {"winner": team, "why": why})


# ------------------------------------------------------------------------------------------------ contact verbs
func _in_cone(p: P, q: P, reach: float, cone_deg: float) -> bool:
	var d := q.pos - p.pos
	if d.length() > reach:
		return false
	if d.length() < 0.35:
		return true
	return absf(rad_to_deg(face_dir(p).angle_to(d.normalized()))) <= cone_deg * 0.5


func _openness(q: P) -> float:
	var near := 99.0
	for o in players:
		if o.team != q.team:
			near = minf(near, o.pos.distance_to(q.pos))
	return clampf(near / 3.0, 0.0, 1.0)


func contest(p: P) -> Dictionary:
	# the nearest defender in front of the shooter, and whether one is in the air near him
	var s: Dictionary = tune["shoot"]
	var near := 99.0
	var air := false
	var to_hoop := (hoop2() - p.pos).normalized()
	for o in players:
		if o.team == p.team or o.act in ["down", "getup"]:
			continue
		var d = o.pos - p.pos
		var ang := rad_to_deg(absf(to_hoop.angle_to(d.normalized()))) if d.length() > 0.01 else 0.0
		if ang <= float(s["contest_cone"]) * 0.5:
			near = minf(near, d.length())
			if o.y > 0.25 and d.length() < float(s["contest_near"]):
				air = true
	return {"near": near, "air": air}


func snapshot() -> Dictionary:
	var list := {}
	for p in players:
		list[p.id] = {"team": p.team, "pos": [snappedf(p.pos.x, 0.001), snappedf(p.pos.y, 0.001)], "vel": [snappedf(p.vel.x, 0.01), snappedf(p.vel.y, 0.01)],
			"face": snappedf(p.face, 0.001), "y": snappedf(p.y, 0.001), "act": p.act, "af": p.af, "energy": snappedf(p.energy, 0.01), "turbo": p.turbo, "stop": p.stop}
	return {"players": list, "ball": [snappedf(ball.x, 0.001), snappedf(ball.y, 0.001), snappedf(ball.z, 0.001)], "ball_state": ball_state, "owner": owner,
		"side": side, "cleared": cleared, "shot_clock": shot_clock, "clock": clock, "score": score.duplicate(), "over": over, "winner": winner,
		"flight": {"t": snappedf(float(flight.get("t", 0.0)), 0.001), "by": flight.get("by", ""), "make": flight.get("make", false)} if ball_state in ["shot", "pass"] else {}}
