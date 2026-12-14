extends Node
## Toybox A5 (14 Dec 2026): the Home's one voice. Until today nothing under kernel/world played a sound: TLAudio plays
## only inside a pack (no pack context, no player), so the Home was silent. This node is the Home's door to the kernel's
## sound bank (kernel/feel/sound_bank.gd through TLSound.TLSoundNode, the player a pack gets): every sound of the Home
## (the touch answers of build/touch_answer.gd, loose things' knocks, steps, the beds of home_sound_map.gd, run events)
## goes through `cue` and the loops. Sound is never state: nothing here is read by a rule, a body or a hash; the take and
## the pitch come from the bank's hash of the frame, never from the simulation.
##
##   var voice := HomeVoice.of(node)          # the Home's voice (landscape meta "tl_home_voice"), or null
##   voice.cue(&"hit_wood", at, -4.0, {"pitch": 1.12})
##
## Every call is logged in `events` ([frame, cue, "played" | "culled: <why>"]), headless too, so a case can count what
## the Home said and what it held back (C/1 "Musical joints": played and culled voices are counted apart). A call is
## culled inside its cue's gap, over its cue's voices, or over VOICES_MAX players alive at once.

const HomeSoundMap := preload("res://kernel/world/home/home_sound_map.gd")
const VOICES_MAX := 24                   # players alive at once in the Home (beds and loops not counted)
const EVENTS_MAX := 4096
const SAY_EVERY := 300                  # frames between the summary lines a window prints
const META := &"tl_home_voice"

var land: Node3D = null                  # the landscape the Home hangs under
var frames := 0                          # physics frames since mount (the bank's take hash reads it)
var node: Node = null                    # TLSound.TLSoundNode: the players
var events: Array = []                   # [frame, cue, "played" | "culled: <why>"], the last EVENTS_MAX
var played := 0
var culled := 0
var map: RefCounted = null               # home_sound_map.gd: steps and beds (A5), ticked here
var stage_at: Callable                   # () -> int, a case's; else the view's `stage` (-1: no game on stage)
var building_at: Callable                # () -> bool, a case's; else build mode's `active`
var headless := false                    # no players are made (a headless run logs what it would play)
var _starts := {}                        # cue -> the frame it last started (its gap)
var _alive: Array = []                   # [cue, until frame] of the one-shots playing now (voices, the Home's cap)
static var _frames_of := {}              # cue -> how many frames its first take lasts (the alive count's estimate)


## Mounts the voice under the Home's landscape (home/hook.gd `grow`, after the day cycle).
static func mount(parent: Node3D) -> Node:
	var n: Node = (load("res://kernel/world/home/home_voice.gd") as GDScript).new()
	n.name = "HomeVoice"
	n.set("land", parent)
	parent.add_child(n)
	parent.set_meta(META, n)
	return n


## The Home's voice for any node under the landscape (or the landscape itself), or null.
static func of(n: Node) -> Node:
	var x: Node = n
	while x != null:
		if x.has_meta(META):
			var v: Variant = x.get_meta(META)
			return v if v is Node and is_instance_valid(v) else null
		x = x.get_parent()
	return null


func _ready() -> void:
	process_physics_priority = 150002          # after build mode (150000) and the day cycle (150001)
	headless = DisplayServer.get_name() == "headless"
	node = TLSound.TLSoundNode.new()
	node.name = "Players"
	add_child(node)
	map = HomeSoundMap.new(self)


func _physics_process(_delta: float) -> void:
	frames += 1
	if map != null:
		map.call("tick", frames)
	if not headless and frames % SAY_EVERY == 0:
		_say()


## One `tl.view/1` line of kind `home_voice` every SAY_EVERY frames in a window: what was played and culled since the
## last, by cue, and the beds' levels (the exe's log says what the Home sounded like).
func _say() -> void:
	var by := {}
	var held := 0
	for e: Array in events:
		if int(e[0]) > frames - SAY_EVERY:
			if str(e[2]) == "played":
				by[str(e[1])] = int(by.get(str(e[1]), 0)) + 1
			elif str(e[2]).begins_with("culled"):
				held += 1
	var beds := {}
	if map != null:
		for k: StringName in map.get("levels"):
			beds[String(k)] = snappedf(float(map.get("levels")[k]), 0.1)
	var st: Array = map.get("steps") if map != null else []
	print(JSON.stringify({"schema": "tl.view/1", "kind": "home_voice", "frame": frames, "played": by, "culled": held,
		"beds": beds, "ground": str(st[-1][1]) if not st.is_empty() else ""}, "", false))


## Plays `cue` at `at` (world, fades with distance) or everywhere (`at` null). `opts`: `pitch` (a factor), `strength`
## (0..1, the bank's tiers). Returns true when a player was started (or would be, headless: the log says "played").
func cue(name: StringName, at: Variant = null, db := 0.0, opts := {}) -> bool:
	var why := _cull(name)
	_log(name, "played" if why == "" else "culled: " + why)
	if why != "":
		culled += 1
		return false
	played += 1
	_starts[name] = frames
	_alive.append([name, frames + _length_frames(name)])
	if not headless:
		node.call("play_cue", name, at, db, opts, frames)
	return true


## Holds the loop `lname` on `cue` at `db` (a bed). Logged once as [frame, cue, "loop"].
func loop(lname: StringName, cue_name: StringName, db: float, pitch := 1.0) -> void:
	if not _known(cue_name):
		_log(cue_name, "culled: unknown cue")
		return
	_log(cue_name, "loop")
	if not headless:
		node.call("loop_cue", lname, cue_name, db, pitch, frames)


func set_loop(lname: StringName, db: float, ramp_frames := 0, pitch := -1.0) -> void:
	var o := {"db": db, "ramp_frames": ramp_frames}
	if pitch > 0.0:
		o["pitch"] = pitch
	node.call("set_loop", lname, o)


func stop_loop(lname: StringName, fade_frames := 0) -> void:
	node.call("stop_loop", lname, fade_frames)


## How many events of `cue` were logged with `what` ("played", "loop", or a prefix "culled").
func count(name: String, what := "played") -> int:
	var n := 0
	for e: Array in events:
		if str(e[1]) == name and str(e[2]).begins_with(what):
			n += 1
	return n


## The frame of the first event of any cue in `names` at or after `from` (-1: none).
func first_at(names: Array, from: int) -> int:
	for e: Array in events:
		if int(e[0]) >= from and names.has(str(e[1])) and str(e[2]) == "played":
			return int(e[0])
	return -1


## Whether a game is on stage now (the beds fade out under it).
func stage() -> int:
	if stage_at.is_valid():
		return int(stage_at.call())
	var view: Node = land.get_parent() if land != null else null
	var s: Variant = view.get("stage") if view != null else null
	return int(s) if s != null else -1


## Whether build mode is on now (the beds duck under it).
func building() -> bool:
	if building_at.is_valid():
		return bool(building_at.call())
	var bm: Variant = land.get_meta(&"tl_build_mode") if land != null and land.has_meta(&"tl_build_mode") else null
	return bm is Node and bool((bm as Node).get("active"))


func _known(name: StringName) -> bool:
	return TLAudio.PRESETS.has(name) or TLAudio._Bank.has(name)


## Why a call of `name` now would not play ("": it plays): an unknown cue, the cue's gap, its voices, the Home's cap.
## The same rules as the bank's player (TLSound.TLSoundNode `play_cue`), kept here so a headless run counts the same.
func _cull(name: StringName) -> String:
	if not _known(name):
		return "unknown cue"
	var r: Dictionary = TLAudio._Bank.row(name)
	var gap: int = int(r.get("gap", 0))
	var at: int = int(_starts.get(name, -1000000))
	if gap > 0 and frames - at < gap and frames >= at:
		return "gap"
	_alive = _alive.filter(func(a: Array) -> bool: return int(a[1]) > frames)
	var mine := 0
	for a: Array in _alive:
		if a[0] == name:
			mine += 1
	if int(r.get("voices", 0)) > 0 and mine >= int(r.get("voices", 0)):
		return "voices"
	if _alive.size() >= VOICES_MAX:
		return "home voices"
	return ""


## How many frames a cue's first take lasts (synth: its recipe's ms; a file: its stream's length; else half a second).
static func _length_frames(name: StringName) -> int:
	if _frames_of.has(name):
		return int(_frames_of[name])
	var n := 30
	var r: Dictionary = TLAudio._Bank.row(name)
	if r.has("synth"):
		n = int(ceil(float((r.synth as Dictionary).get("ms", 500)) * 0.06))
	else:
		var takes: Array = TLAudio._Bank.takes_for(r, -1.0)
		if not takes.is_empty() and takes[0] is Dictionary:
			var st: AudioStream = TLAudio._Bank.file_stream(str((takes[0] as Dictionary).get("file", "")))
			if st != null:
				n = int(ceil(st.get_length() * 60.0))
	_frames_of[name] = maxi(n, 1)
	return maxi(n, 1)


func _log(name: StringName, what: String) -> void:
	events.append([frames, String(name), what])
	if events.size() > EVENTS_MAX:
		events.pop_front()
