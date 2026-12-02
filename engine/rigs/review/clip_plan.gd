extends RefCounted
## The clip plan (challenge-2026-12-01 rigs-B): one row per clip of a built rig, read from `rig.clips()` and the clips' own
## marks, so a review sheet or a look.sh name reaches every clip with no list to keep in step. Review tooling only: no
## rig, kernel or pack code reads it. Used by move_lab.gd (--mode=sheet --set=all), review.gd (--auto-clip=<name>) and
## the kit lab's --sheet=biped_clips; held by clip_plan_case.gd (selftest block 665).
## A row: {name, frames (the clip's length at 60 Hz), loop, hold, upper, tiles (frames after the play to show, ascending),
##   marks (one word per tile), params (build params the clip wants: mode skate with the stick for the hockey clips),
##   lead and lead_frames (get_up_<side>: fall_<side> is played first and lies for lead_frames before the clip)}.
##   Absent value = the key is omitted (no lead on most rows).
## Tiles: a fight clip shows its TIMING marks (anticipation, hit, control, end; roll, dodge and taunt have no hit and show
## active), a reaction clip its key frame and its end (RIGS.md "Reaction clips"), a loop 6 evenly spaced frames over one
## cycle, any other one-shot 6 evenly spaced frames from 1 to its end. A hold clip gets one more tile HOLD frames after
## its end: the pose it keeps. The `fight` set keeps the move lab's own six key frames per fight clip (keyframes()).

const F := preload("res://rigs/biped/tl_rig_biped_fight.gd")
const HOLD: int = 12                        # the held tile: this many frames after a hold clip's end
const SKATE_CLIPS: Array = ["skate", "skate_stop", "shoot", "pass"]
## The reaction clips' key frame (the contact; reaction_poses.gd `_pose`: `hit`, RIGS.md "Reaction clips" Key frame).
const REACT_KEY: Dictionary = {"block_stun": 3, "recoil": 5, "parried": 5, "guard_broken": 5, "wall_splat": 3}
const HIT_KEY: int = 3                      # hit_<side>: the chest snaps away in three ticks (RIGS.md "Directional hits")


## Every clip of `rig`, in `rig.clips()` order. set_name: "all" (every clip) or "fight" (the eight fight clips with the
## move lab's six key frames each).
static func rows(rig: Node3D, set_name: String = "all") -> Array:
	var out: Array = []
	for n: String in rig.call("clips"):
		if set_name == "fight" and not F.TIMING.has(n):
			continue
		out.append(row(rig, n, set_name))
	return out


## The clip names a plan covers (the sheet's rows).
static func names(rig: Node3D, set_name: String = "all") -> Array:
	var out: Array = []
	for r: Dictionary in rows(rig, set_name):
		out.append(String(r["name"]))
	return out


## The row of one clip, or {} when the rig has no such clip.
static func row(rig: Node3D, n: String, set_name: String = "all") -> Dictionary:
	var specs: Dictionary = rig.get("_clips")
	if not specs.has(n):
		return {}
	var s: Dictionary = specs[n]
	var frames: int = length(rig, n)
	var r: Dictionary = {"name": n, "frames": frames, "loop": bool(s["loop"]), "hold": bool(s["hold"]), "upper": bool(s["upper"])}
	var tiles: Array = []
	var marks: Array = []
	if set_name == "fight" and F.TIMING.has(n):
		tiles = keyframes(n)
		for f: int in tiles:
			marks.append("f%d" % f)
	elif F.TIMING.has(n) and String(rig.get("family")) == "biped":
		var tm: Dictionary = F.TIMING[n]
		_mark(tiles, marks, maxi(1, int(tm["anticipation"])), "anticipation")
		_mark(tiles, marks, int(tm["hit"]) if tm.has("hit") else int(tm["active"]), "hit" if tm.has("hit") else "active")
		_mark(tiles, marks, int(tm["control"]), "control")
		_mark(tiles, marks, frames, "end")
	elif _reactions().has(n) and String(rig.get("family")) == "biped":
		_mark(tiles, marks, int(REACT_KEY.get(n, 5)), "key")
		_mark(tiles, marks, frames, "end")
	elif bool(s["loop"]):
		for i: int in 6:
			_mark(tiles, marks, 1 + frames * i / 6, "f%d" % (1 + frames * i / 6))
	else:
		if n.begins_with("hit_"):
			_mark(tiles, marks, 1, "f1")
			_mark(tiles, marks, HIT_KEY, "key")
		for i: int in 6:
			var f: int = 1 + (frames - 1) * i / 5
			_mark(tiles, marks, f, "end" if i == 5 else "f%d" % f)
	if bool(s["hold"]) and set_name != "fight":
		_mark(tiles, marks, frames + HOLD, "held")
	r["tiles"] = tiles
	r["marks"] = marks
	if String(rig.get("family")) == "biped":
		r["params"] = {"mode": "skate", "stick": true} if SKATE_CLIPS.has(n) else {"mode": "walk"}
		if n.begins_with("get_up_") and specs.has("fall_" + n.trim_prefix("get_up_")):
			r["lead"] = "fall_" + n.trim_prefix("get_up_")
			r["lead_frames"] = length(rig, String(r["lead"])) + HOLD
	return r


## A clip's length in frames at 60 Hz: the reaction clips keep theirs in the spec (`frames`), every other clip its `dur`.
static func length(rig: Node3D, n: String) -> int:
	var s: Dictionary = (rig.get("_clips") as Dictionary)[n]
	if s.has("frames"):
		return int(s["frames"])
	return roundi(float(s["dur"]) * 60.0)


## The move lab's six key frames of a fight clip (lane L2, 21 Nov): the start, the end of the wind-up, the middle and end
## of the active part, half-way through the recovery, the last frame (holds: 20 frames into the hold).
static func keyframes(clip: String) -> Array:
	var tm: Dictionary = F.TIMING[clip]
	var a: int = int(tm["anticipation"])
	var b: int = int(tm["active"])
	var n: int = int(tm["frames"])
	if clip == "taunt":
		return [9, 25, 36, 50, 60, 70]
	var out: Array = [1, maxi(1, a), (a + b + 1) / 2, b, (b + n) / 2, n if String(tm["end"]) == "returns" else n + 20]
	var uniq: Array = []
	for f: int in out:
		if not uniq.has(f):
			uniq.append(f)
	return uniq


## Poses a fresh rig (built with the row's params) at `f` frames after the row's play: standing, the lead clip first
## (lying for lead_frames), then the clip, ticked as a pack's frame loop ticks. `vel` is the locomotion for tick k
## (the move lab's dodge moves right). Returns the frame counter reached.
static func pose(rig: Node3D, r: Dictionary, f: int, vel: Callable = Callable()) -> int:
	var k: int = 0
	rig.call("set_locomotion", Vector3.ZERO, true)
	rig.call("tick", k)
	if r.has("lead"):
		rig.call("play", StringName(String(r["lead"])), 0.0)
		for i: int in int(r["lead_frames"]):
			k += 1
			rig.call("set_locomotion", Vector3.ZERO, true)
			rig.call("tick", k)
	rig.call("play", StringName(String(r["name"])), 0.0)
	for i: int in f:
		k += 1
		rig.call("set_locomotion", vel.call(i) if vel.is_valid() else Vector3.ZERO, true)
		rig.call("tick", k)
	return k


## reaction_poses.gd FRAMES, loaded when asked: a parse-time preload of it from a script that is loaded before the biped
## (a --script case) meets TLRigBiped half-parsed (the biped's authored_hits.gd preloads it too).
static func _reactions() -> Dictionary:
	return (load("res://rigs/biped/reaction_poses.gd") as GDScript).get_script_constant_map().get("FRAMES", {})


static func _mark(tiles: Array, marks: Array, f: int, word: String) -> void:
	var at: int = tiles.find(f)
	if at >= 0:
		marks[at] = "%s/%s" % [marks[at], word]
		return
	var i: int = 0
	while i < tiles.size() and int(tiles[i]) < f:
		i += 1
	tiles.insert(i, f)
	marks.insert(i, word)
