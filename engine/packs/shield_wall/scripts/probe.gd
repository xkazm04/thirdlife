extends RefCounted
## The eye's tests, every frame (stair step 1 and on: DIRECTIONS 7, "a visible defect is a failed test"). Measured on the
## drawn figures, read by the bots from `_pack_state().probe`:
##   foot_min   the lowest sole (foot_l / foot_r sockets) against the floor (y 0): a foot under the ground is < -0.03 m
##   limb_dev   the largest change of a limb bone's length (parent to child origin in the skeleton; LIMBS) against its length at the
##              first frame, as a share: a limb that stretches or shrinks is > 0.02
##   pop_max    the largest jump of a socket (hands, head, feet) in the body's own frame between two frames, in metres:
##              a pose that pops is > pop_limit; frames after a teleport (a round start, a drill) are skipped
##   gap_min    the smallest pushbox gap over the frames (TLHit.pushbox_gap): a body through a body is < -0.05 m
##   shield_min the shield's nearest pass to its owner's body axis (horizontal, between knee and head): a shield
##              through its owner is < 0.12 m
##   answers    per action: frames from a press to the first visible answer of YOUR figure (a socket moved 2 cm in the
##              body's frame, or the body moved 1 cm); the rule is at most 3
## Drawing only: what it reads is the rig the kernel already drew; nothing here moves a body.

const SOCKETS: Array = [&"hand_r", &"hand_l", &"head", &"foot_r", &"foot_l"]
## The limbs: a bone's length is the distance from its parent's origin, so these four are the upper arm, the forearm,
## the thigh and the shin of each side (a shoulder's shrug moves the clavicle and is not a limb).
const LIMBS: Array = ["LeftLowerArm", "LeftHand", "RightLowerArm", "RightHand", "LeftLowerLeg", "LeftFoot", "RightLowerLeg", "RightFoot"]

var g
var prev: Dictionary = {}              ## fighter id -> {socket: local position}
var prev_pos: Dictionary = {}          ## fighter id -> body position
var rest: Dictionary = {}              ## fighter id -> [bone lengths]
var skel: Dictionary = {}              ## fighter id -> Skeleton3D
var stats: Dictionary = {}
var waits: Array = []                  ## [action, press frame, sockets at the press, body position at the press]
var answers: Dictionary = {}           ## action -> [frames]
var pop_limit: float = 0.3
var cut_left: int = 0                  ## frames the pop test skips after a cut (a round start: the camera snaps too)
var scanning: Dictionary = {}          ## the gym's clip scan: {clip, frame, until}
var scan_log: Array = []               ## [clip frame, hand_r, hand_l, head, foot_r, foot_l] in the body's frame
var pop_by: Dictionary = {}            ## state/clip -> [pops, largest]
var pop_log: Array = []                ## the first pops: [id, socket, frame, metres, state, state frame, clip, clip frame]


func setup(main) -> void:
	g = main
	pop_limit = float(g.tune["probe"]["pop_m"])
	reset()


func reset() -> void:
	stats = {"frames": 0, "foot_min": 9.0, "foot_where": "", "limb_dev": 0.0, "limb_where": "", "pop_max": 0.0, "pop_where": "",
		"gap_min": 9.0, "gap_where": "", "shield_min": 9.0, "shield_where": "", "shield_in": 0, "under": 0, "pops": 0, "stretch": 0, "through": 0}
	answers = {}
	pop_log = []
	pop_by = {}
	waits = []
	prev = {}
	prev_pos = {}


## Main tells the probe about every press of yours (the frame the pack read it).
## A cut (main.gd _start_round): fighters placed and reset, the camera snapped; the next 20 frames (the intro, under the ROUND banner) are not a pop.
func cut() -> void:
	cut_left = 20


func pressed(action: String) -> void:
	if g.you.rig == null:
		return
	waits.append([action, int(g.ctx.frame), _locals(g.you), g.you.pos()])


func _locals(f) -> Dictionary:
	var out: Dictionary = {}
	var inv: Transform3D = f.body.global_transform.affine_inverse()
	for s: StringName in SOCKETS:
		var n: Node3D = f.rig.socket(s)
		if n != null:
			out[s] = inv * n.global_position
	return out


func _skeleton(f) -> Skeleton3D:
	if not skel.has(f.id):
		var found: Array = f.rig.find_children("*", "Skeleton3D", true, false)
		skel[f.id] = found[0] if not found.is_empty() else null
	return skel[f.id]


func _lengths(sk: Skeleton3D) -> Array:
	var out: Array = []
	for b in range(sk.get_bone_count()):
		var p: int = sk.get_bone_parent(b)
		out.append(0.0 if p < 0 or not (sk.get_bone_name(b) in LIMBS) else (sk.get_bone_global_pose(b).origin - sk.get_bone_global_pose(p).origin).length())
	return out


func tick() -> void:
	stats["frames"] = int(stats["frames"]) + 1
	var fr: int = int(g.ctx.frame)
	for f in g.fighters:
		if not f.in_play or f.rig == null or not f.body.is_inside_tree():
			continue
		var loc: Dictionary = _locals(f)
		var root: Node3D = g.ctx.root
		for s: StringName in [&"foot_r", &"foot_l"]:
			var n: Node3D = f.rig.socket(s)
			if n != null:
				var y: float = root.to_local(n.global_position).y
				if y < float(stats["foot_min"]):
					stats["foot_min"] = snappedf(y, 0.001)
					stats["foot_where"] = "%s f%d %s %s" % [f.id, fr, f.st, String(f.body.clip_now())]
				if y < -0.03:
					stats["under"] = int(stats["under"]) + 1
		var teleported: bool = cut_left > 0 or (prev_pos.has(f.id) and (f.pos() - prev_pos[f.id]).length() > 0.5)
		if prev.has(f.id) and not teleported:
			var p: Dictionary = prev[f.id]
			for s: StringName in loc:
				if p.has(s):
					var jump: float = (loc[s] - p[s]).length()
					if jump > float(stats["pop_max"]):
						stats["pop_max"] = snappedf(jump, 0.001)
						stats["pop_where"] = "%s %s f%d %s %s" % [f.id, String(s), fr, f.st, String(f.body.clip_now())]
					if jump > pop_limit:
						stats["pops"] = int(stats["pops"]) + 1
						var pk: String = "%s/%s" % [f.st, String(f.body.clip_now())]
						pop_by[pk] = [int(pop_by.get(pk, [0, 0.0])[0]) + 1, maxf(float(pop_by.get(pk, [0, 0.0])[1]), snappedf(jump, 0.001))]
						if pop_log.size() < 40:
							pop_log.append([f.id, String(s), fr, snappedf(jump, 0.001), f.st, f.t, String(f.body.clip_now()), snappedf(f.body.clip_frame(), 0.1)])
		if f.shield != null:
			var sp: Vector3 = root.to_local(f.shield.global_position)
			var bp: Vector3 = f.pos()
			var dd: float = Vector2(sp.x - bp.x, sp.z - bp.z).length()
			if sp.y - bp.y > 0.5 and sp.y - bp.y < 1.7:
				if dd < float(stats["shield_min"]):
					stats["shield_min"] = snappedf(dd, 0.001)
					stats["shield_where"] = "%s f%d %s %s" % [f.id, fr, f.st, String(f.body.clip_now())]
				if dd < 0.12:
					stats["shield_in"] = int(stats["shield_in"]) + 1
		prev[f.id] = loc
		prev_pos[f.id] = f.pos()
		var sk: Skeleton3D = _skeleton(f)
		if sk != null:
			var now: Array = _lengths(sk)
			if not rest.has(f.id):
				rest[f.id] = now
			var r: Array = rest[f.id]
			for b in range(mini(now.size(), r.size())):
				if float(r[b]) > 0.02:
					var dev: float = absf(float(now[b]) - float(r[b])) / float(r[b])
					if dev > float(stats["limb_dev"]):
						stats["limb_dev"] = snappedf(dev, 0.0001)
						stats["limb_where"] = "%s %s<-%s f%d %.3f->%.3f m %s %s" % [f.id, sk.get_bone_name(b), sk.get_bone_name(sk.get_bone_parent(b)), fr, float(r[b]), float(now[b]), f.st, String(f.body.clip_now())]
					if dev > 0.02:
						stats["stretch"] = int(stats["stretch"]) + 1
	if g.fighters.size() > 1:
		var gap: float = 9.0
		for f in g.fighters:
			if f.in_play and not (f.st in ["KO", "KNOCKDOWN"]):
				var gg: float = TLHit.pushbox_gap(f.body)
				if gg < 1000.0 and gg < gap:
					gap = gg
		if gap < float(stats["gap_min"]):
			stats["gap_min"] = snappedf(gap, 0.001)
			stats["gap_where"] = "f%d" % fr
		if gap < -0.05:
			stats["through"] = int(stats["through"]) + 1
	cut_left = maxi(0, cut_left - 1)
	_answers(fr)
	_scan_tick()


func _answers(fr: int) -> void:
	for i in range(waits.size() - 1, -1, -1):
		var w: Array = waits[i]
		var age: int = fr - int(w[1])
		if age <= 0:
			continue
		var now: Dictionary = _locals(g.you)
		var moved: bool = (g.you.pos() - (w[3] as Vector3)).length() > 0.01
		for s: StringName in now:
			if (w[2] as Dictionary).has(s) and (now[s] - w[2][s]).length() > 0.02:
				moved = true
		if moved or age >= 30:
			var a: String = str(w[0])
			if not answers.has(a):
				answers[a] = []
			answers[a].append(age if moved else 99)
			waits.remove_at(i)


## The gym's clip scan (drawing only): the clip played on your figure at 0.1 clip frame a tick from 0 to 40, each
## tick's sockets logged, so a timeline can be laid where the clip's own motion is slow enough not to pop.
func scan(clip: String) -> void:
	scanning = {"clip": clip, "frame": 0, "until": 400}
	scan_log = []
	g.you.body.play_clip(StringName(clip), [[0, 0.0], [400, 40.0]], 0.0)


func _scan_tick() -> void:
	if scanning.is_empty():
		return
	var l: Dictionary = _locals(g.you)
	var row: Array = [snappedf(g.you.body.clip_frame(), 0.01)]
	for s2: StringName in SOCKETS:
		var v: Vector3 = l.get(s2, Vector3.ZERO)
		row.append([snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)])
	scan_log.append(row)
	scanning["frame"] = int(scanning["frame"]) + 1
	if int(scanning["frame"]) > int(scanning["until"]):
		scanning = {}


func snapshot() -> Dictionary:
	var s: Dictionary = stats.duplicate()
	s["answers"] = answers.duplicate(true)
	s["pop_log"] = pop_log.duplicate(true)
	s["pop_by"] = pop_by.duplicate(true)
	s["scan_log"] = scan_log.duplicate(true)
	s["scanning"] = not scanning.is_empty()
	return s
