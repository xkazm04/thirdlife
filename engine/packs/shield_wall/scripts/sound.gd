extends RefCounted
## What the fight sounds like (WP-04-05, night of 5 Dec 2026): data/feel.json maps each event the show gets to a class
## and a cue of the kernel's sound bank; a blow's strength is its damage over the heaviest move's. A swing is heard when
## its wind-up lets go (the frame a fighter goes from WINDUP to ACTIVE), a miss adds a step, the crowd is a bed whose
## level follows the fight's crowd figure. Drawing only: nothing here is read by the rules or the state hash.

var g
var sheet: Dictionary = {}
var heaviest: float = 1.0
var was: Dictionary = {}          # fighter id -> its state last frame (to hear the release of a wind-up)
var bed_db: float = -99.0


func setup(main) -> void:
	g = main
	sheet = g.ctx.read_json("feel.json")
	for k: String in g.moves:
		if g.moves[k] is Dictionary and (g.moves[k] as Dictionary).has("damage"):
			heaviest = maxf(heaviest, float(g.moves[k]["damage"]))
	var bed: Dictionary = sheet["bed"]
	bed_db = float(bed["quiet_db"])
	TLAudio.loop(&"bed", StringName(bed["cue"]), {"db": bed_db})


## Every frame (also in a hit-stop): the release of a wind-up and the bed's level.
func tick() -> void:
	for f in g.fighters:
		var before: String = str(was.get(f.id, ""))
		if before == "WINDUP" and f.st == "ACTIVE":
			var cue: String = str(sheet["release"].get(str(f.mv), sheet["release"]["light"]))
			_play(cue, f.pos(), _mine(f), 0.6)
		was[f.id] = f.st
	var bed: Dictionary = sheet["bed"]
	var want: float = lerpf(float(bed["quiet_db"]), float(bed["loud_db"]), clampf(float(g.crowd_level) / float(bed["full_at"]), 0.0, 1.0))
	if absf(want - bed_db) > 0.25:
		bed_db = want
		TLAudio.set_loop(&"bed", {"db": bed_db, "ramp_frames": int(bed["ramp_frames"])})


## One event of a fighter (show.on_event hands every one on). Returns the event's class ("" when the sheet has no row).
func on_event(f, e: Array) -> String:
	var name: String = str(e[0])
	var data = e[1]
	var rows: Dictionary = sheet["events"]
	var key: String = name
	if name == "hit":
		var kind: String = str(data["kind"])
		var big: bool = str(data["mv"]) != "light" or bool(data["counter"]) or kind.begins_with("finisher") or kind.begins_with("knockdown")
		key = "hit_ko" if kind == "ko" else ("hit_big" if big else "hit_light")
	elif name == "clash" or name == "blocked":
		key = name
	if not rows.has(key):
		return ""
	var row: Dictionary = rows[key]
	var other = f.foe if f.foe != null else f
	var at: Vector3 = f.pos().lerp(other.pos(), 0.5)
	var strength: float = 0.6
	if name == "hit":
		strength = clampf(float(data["dmg"]) / heaviest, 0.05, 1.0)
	for cue: String in row.get("cues", []):
		_play(cue, at, _mine(f), strength)
	if row.has("you_win") and g.you != null:
		var won: bool = other.side != g.you.side          # the fallen is a raider
		_play(str(row["you_win"] if won else row["you_lose"]), null, true, -1.0)
	return str(row["class"])


func _mine(f) -> bool:
	return f == g.you or f.foe == g.you


func _play(cue: String, at: Variant, mine: bool, strength: float) -> void:
	var where: Variant = g.ctx.root.to_global(at + Vector3.UP * 1.2) if at is Vector3 else null
	var opts: Dictionary = {} if strength < 0.0 else {"strength": strength}
	TLAudio.play(StringName(cue), where, 0.0 if mine else float(sheet["other_fight_db"]), opts)


## A shake as a share of the frame height at `at` (data/feel.json "shake", WP-04-09), times `k` (the mate's fight: less).
func shake(key: String, at: Vector3, k: float, frames: int) -> void:
	g.ctx.cameras.shake_share(float(sheet["shake"][key]) * k, frames, at)
