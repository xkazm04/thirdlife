class_name TLAudio
extends RefCounted
## Sound by cue name, from the kernel's sound bank (kernel 1.37, WP-04-03): `res://kernel/data/sounds.json` names each
## cue's takes (files under `res://kernel/audio/`), its loudness tiers, pitch spread, the frames between two starts and
## the players it may have alive at once, and its channel (`crowd` for crowd cues, else `sfx`). A take and a pitch are
## picked per call from hash([frame, cue, nth call this frame]), never the same take twice running; a call inside a
## cue's gap or over its voices is recorded and not played. A cue with no file that loads plays its synth recipe, and
## every old preset name its old synthesised tone. Every call is recorded in `events` (frame, preset, position), also
## in headless runs, where nothing is played; so a bot can check that the horn sounded. Capability: `audio`.
##
##   TLAudio.play(&"whistle")
##   TLAudio.play(&"hit_wood", crate.global_position, -6.0)
##   TLAudio.play(&"impact_body", null, 0.0, {"strength": 0.8})        # a hard take, louder
##   TLAudio.loop(&"motor", &"engine_hum", {"db": -18.0})
##   TLAudio.set_loop(&"motor", {"pitch": 1.3, "db": -12.0, "ramp_frames": 6})
##
## Contact sounds are automatic: when a tracked body (TLContact) hits something, the kernel plays
## `hit_<sound set>` of the struck material (materials.json column `sound`), louder for a harder hit, if the pack
## declares `audio`.

const _Bank = preload("res://kernel/feel/sound_bank.gd")

## preset -> {freq (Hz), ms, decay (higher = shorter ring), noise (0..1 share of noise)}: each old name's fallback tone.
const PRESETS: Dictionary = {
	&"whistle": {"freq": 2100.0, "ms": 500, "decay": 1.0, "noise": 0.05},
	&"horn": {"freq": 220.0, "ms": 900, "decay": 0.6, "noise": 0.1},
	&"beep": {"freq": 880.0, "ms": 120, "decay": 2.0, "noise": 0.0},
	&"cheer": {"freq": 500.0, "ms": 1200, "decay": 0.8, "noise": 0.9},
	&"engine": {"freq": 90.0, "ms": 400, "decay": 0.3, "noise": 0.3},
	&"nitro": {"freq": 160.0, "ms": 700, "decay": 0.8, "noise": 0.7},
	&"skate": {"freq": 3000.0, "ms": 180, "decay": 3.0, "noise": 0.9},
	&"score": {"freq": 660.0, "ms": 600, "decay": 1.2, "noise": 0.0},
	&"break": {"freq": 140.0, "ms": 500, "decay": 3.0, "noise": 0.8},
	&"hit_ice": {"freq": 1500.0, "ms": 90, "decay": 6.0, "noise": 0.4},
	&"hit_concrete": {"freq": 180.0, "ms": 110, "decay": 7.0, "noise": 0.6},
	&"hit_metal": {"freq": 950.0, "ms": 260, "decay": 3.0, "noise": 0.1},
	&"hit_wood": {"freq": 320.0, "ms": 120, "decay": 6.0, "noise": 0.3},
	&"hit_rubber": {"freq": 120.0, "ms": 90, "decay": 8.0, "noise": 0.2},
	&"hit_asphalt": {"freq": 160.0, "ms": 100, "decay": 8.0, "noise": 0.7},
	&"hit_grass": {"freq": 110.0, "ms": 80, "decay": 9.0, "noise": 0.8},
	&"hit_dirt": {"freq": 100.0, "ms": 90, "decay": 9.0, "noise": 0.8},
	&"hit_glass": {"freq": 2400.0, "ms": 200, "decay": 4.0, "noise": 0.2},
	&"hit_plastic": {"freq": 600.0, "ms": 80, "decay": 8.0, "noise": 0.2},
	&"hit_snow": {"freq": 90.0, "ms": 100, "decay": 10.0, "noise": 0.9},
	&"hit_water": {"freq": 300.0, "ms": 250, "decay": 4.0, "noise": 0.9},
	&"hit_stone": {"freq": 240.0, "ms": 110, "decay": 7.0, "noise": 0.5},
	&"hit_fabric": {"freq": 80.0, "ms": 70, "decay": 10.0, "noise": 0.7},
}
const MAX_EVENTS: int = 200
const PLAY_KEYS: PackedStringArray = ["strength", "pitch"]
const LOOP_KEYS: PackedStringArray = ["db", "pitch"]
const SET_KEYS: PackedStringArray = ["db", "pitch", "ramp_frames"]

## [{frame, preset, position?}], the last MAX_EVENTS of the pack being called (N2: the record lives in the pack's
## context, `ctx.audio_events`; this name still reads it, so `TLAudio.events` in a bot or a pack is unchanged).
## 1.37: a `loop` call adds `{frame, preset, kind: "loop"}`.
static var events: Array:
	get:
		return TLContext.current.audio_events if TLContext.current != null else _loose_events
static var _loose_events: Array = []   # calls with no pack on the stack (kernel tools)


static func presets() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k: StringName in PRESETS.keys():
		out.append(String(k))
	return out


## Every name `play` and `loop` know: the old presets and the bank's cues, sorted.
static func cues() -> PackedStringArray:
	var seen: Dictionary = {}
	for k: StringName in PRESETS.keys():
		seen[String(k)] = true
	for k: StringName in _Bank.table().keys():
		seen[String(k)] = true
	var out := PackedStringArray(seen.keys())
	out.sort()
	return out


## A cue's bank row, read only (a copy): `channel`, `takes`, `tiers`, `loop`, `synth`, `heard`, `source`, ... ; {} for a
## name the bank has no row for (an old preset plays its tone). For a sound board or a builder's tool.
static func cue_info(cue: StringName) -> Dictionary:
	return _Bank.row(cue).duplicate(true)


## Plays a cue: at a world position (3D, fades with distance) or, with `position` null, everywhere. `opts`: `strength`
## (0..1: picks the soft / mid / hard takes and scales the gain as a contact's impulse does, -26..0 dB), `pitch` (1.0:
## a factor on the cue's own pitch spread).
static func play(preset: StringName, position: Variant = null, volume_db: float = 0.0, opts: Dictionary = {}) -> void:
	TLContext.require("audio", "TLAudio")
	if not _keys_ok(opts, PLAY_KEYS, "play"):
		return
	_play(preset, position, volume_db, null, opts)


## How many times a preset was played so far in this run (for bots and tests).
static func count(preset: StringName) -> int:
	var n: int = 0
	for e: Dictionary in events:
		if e["preset"] == String(preset):
			n += 1
	return n


## Holds the loop `name` on a cue (a running loop of that name is replaced; the namespace is TLSound's loops of the
## pack). `opts`: `db` (0), `pitch` (1). Unplaced; recorded as `{frame, preset, kind: "loop"}`.
static func loop(name: StringName, cue: StringName, opts: Dictionary = {}) -> void:
	TLContext.require("audio", "TLAudio")
	if not _keys_ok(opts, LOOP_KEYS, "loop") or not _known(cue, TLContext.current):
		return
	var ctx: TLContext = TLContext.current
	var e: Dictionary = {"frame": ctx.frame if ctx != null else 0, "preset": String(cue), "kind": "loop"}
	_remember(ctx, e)
	TLFeel._row(ctx, &"loop", cue, float(opts.get("db", 0.0)))
	if ctx == null or ctx.headless or ctx.root == null or not ctx.on_stage:
		return
	TLSound._node(ctx).loop_cue(name, cue, float(opts.get("db", 0.0)), float(opts.get("pitch", 1.0)), ctx.frame)


## A running loop's `db` and / or `pitch`, reached in a straight line over `ramp_frames` (0 = at once). Not recorded
## (a game sets these every frame). A name that is not running: nothing.
static func set_loop(name: StringName, opts: Dictionary) -> void:
	TLContext.require("audio", "TLAudio")
	if _keys_ok(opts, SET_KEYS, "set_loop"):
		var node: TLSound.TLSoundNode = TLSound._node(TLContext.current)
		if node != null:
			node.set_loop(name, opts)


## Stops the loop `name`, fading it out over `fade_frames`. Not recorded.
static func stop_loop(name: StringName, fade_frames: int = 0) -> void:
	TLContext.require("audio", "TLAudio")
	var node: TLSound.TLSoundNode = TLSound._node(TLContext.current)
	if node != null:
		node.stop_loop(name, fade_frames)


## A person's volume for a channel (`sfx`, `crowd`, `music`, `voice`, `ambience`), in dB, added to that channel in
## every pack: the hook a settings menu calls. Not recorded; no capability (the menu is not a pack).
static func user_db(channel: String, db: float) -> void:
	if not TLSound.CHANNELS.has(channel):
		push_error("TLAudio.user_db: unknown channel '%s' (channels: %s)" % [channel, ", ".join(TLSound.CHANNELS)])
		return
	TLSound._set_user_db(channel, db)


## Kernel door for contact sounds (called by TLContact). Silent when the pack does not declare `audio`.
static func contact(struck_material: String, impulse: float, position: Vector3, of_pack: TLContext = null) -> void:
	var ctx: TLContext = of_pack if of_pack != null else TLContext.current
	if ctx == null or not ctx.has_capability("audio") or struck_material.is_empty():
		return
	var set_name: String = str(TLLaws.material(struck_material).get("sound", "concrete"))
	_play(StringName("hit_" + set_name), position, 0.0, ctx, {"strength": clampf(impulse / 200.0, 0.0, 1.0)})


static func _play(preset: StringName, position: Variant, volume_db: float, of_pack: TLContext = null, opts: Dictionary = {}) -> void:
	var ctx: TLContext = of_pack if of_pack != null else TLContext.current
	if not _known(preset, ctx):
		return
	var e: Dictionary = {"frame": ctx.frame if ctx != null else 0, "preset": String(preset)}
	if position != null:
		e["position"] = position
	_remember(ctx, e)
	TLFeel._row(ctx, &"sound", preset, volume_db)
	if ctx == null or ctx.headless or ctx.root == null or (position == null and not ctx.on_stage):
		return
	TLSound._node(ctx).play_cue(preset, position, volume_db, opts, ctx.frame)


static func _known(preset: StringName, ctx: TLContext) -> bool:
	if PRESETS.has(preset) or _Bank.has(preset):
		return true
	if TLContext.first_time("audio|" + String(preset), ctx):
		push_error("TLAudio: unknown cue '%s' (cues: %s)" % [preset, ", ".join(cues())])
	return false


static func _remember(ctx: TLContext, e: Dictionary) -> void:
	var record: Array = ctx.audio_events if ctx != null else _loose_events
	record.append(e)
	if record.size() > MAX_EVENTS:
		record.pop_front()


static func _keys_ok(opts: Dictionary, keys: PackedStringArray, what: String) -> bool:
	for k: String in opts:
		if not keys.has(k):
			push_error("TLAudio.%s: unknown option '%s' (known: %s)" % [what, k, ", ".join(keys)])
			return false
	return true


## The old stand-in tone of a preset (the bank's synth with the preset's recipe: the same wave as before 1.37).
static func _stream(preset: StringName) -> AudioStreamWAV:
	return _Bank.synth_stream(String(preset), PRESETS[preset])
