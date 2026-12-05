extends SceneTree
## Selftest block 722 (WP-03/04 of plan 04, night of 5 Dec 2026), headless. Prints `BANK <case> ok=true|false ...`:
##   table     the kernel's sounds.json loads with no fault; a row with an unknown key is refused (the cue is left out)
##   takes     one cue asked on two frames plays two different takes (never the same take twice running)
##   gap       a call inside a cue's gap leaves a record row and a ledger row and no player
##   loop      TLAudio.loop holds a player; set_loop sets its level; stop_loop ends it
##   fallback  a take that does not load falls back: an old preset name to its old tone (byte for byte the wave of
##             TLAudio before 1.37), a synth cue to its recipe (a loop of whole cycles)
##   record    the record of a run of calls is the list the old TLAudio wrote: {frame, preset, position?}, nothing for an
##             unknown name, a row for a call inside the gap and for an unplaced call of a pack off stage
##   files     every file the table names loads as a sound (the checkout is imported)

const Bank = preload("res://kernel/feel/sound_bank.gd")

var ctx: TLContext


func _initialize() -> void:
	run.call_deferred()


func say(name: String, ok: bool, note: String) -> void:
	print("BANK %s ok=%s %s" % [name, "true" if ok else "false", note])


func fresh(on_stage: bool = true) -> TLContext:
	var c := TLContext.new()
	c.headless = false
	c.on_stage = on_stage
	c.manifest = {"capabilities": ["audio"]}
	c.root = Node3D.new()
	root.add_child(c.root)
	TLContext.current = c
	return c


func node_of(c: TLContext) -> Node:
	return c.root.get_node_or_null("TLSound")


func players(c: TLContext) -> Array:
	var n: Node = node_of(c)
	if n == null:
		return []
	return n.get_children().filter(func(x: Node) -> bool: return x is AudioStreamPlayer or x is AudioStreamPlayer3D)


func reset_table() -> void:
	Bank._loaded = false
	Bank._errors = PackedStringArray()
	Bank._table = {}


func run() -> void:
	# table
	reset_table()
	var t: Dictionary = Bank.table()
	var faults: PackedStringArray = Bank.errors().duplicate()
	var bad: PackedStringArray = Bank.load_rows({"x": {"channel": "sfx", "volume": 1.0}, "y": {"channel": "sfx", "takes": [{"file": "a.ogg", "gain": 1}]}, "z": {"channel": "sfx"}})
	var bad_ok: bool = bad.size() == 2 and not Bank.has(&"x") and not Bank.has(&"y") and Bank.has(&"z")
	reset_table()
	t = Bank.table()
	say("table", faults.is_empty() and t.size() >= 40 and bad_ok, "cues=%d faults=%d refused=%d (%s)" % [t.size(), faults.size(), bad.size(), "; ".join(bad)])

	# takes
	ctx = fresh()
	var picked: Array = []
	for f: int in [10, 14]:          # outside impact_body's gap
		ctx.frame = f
		TLAudio.play(&"impact_body", null, 0.0, {"strength": 0.9})
		picked.append(int(node_of(ctx)._cue[&"impact_body"]["last"]))
	var ps: Array = players(ctx)
	var two: bool = ps.size() == 2 and ps[0].stream != ps[1].stream and picked[0] != picked[1]
	say("takes", two, "takes=%s players=%d" % [str(picked), ps.size()])

	# gap
	ctx = fresh()
	ctx.frame = 20
	TLAudio.play(&"bump")
	ctx.frame = 21
	TLAudio.play(&"bump")       # inside bump's gap (3 frames)
	var rec: int = TLAudio.count(&"bump")
	var led: int = TLFeel.count(&"sound", "bump")
	say("gap", rec == 2 and led == 2 and players(ctx).size() == 1, "record=%d ledger=%d players=%d gap=%d" % [rec, led, players(ctx).size(), int(Bank.row(&"bump").get("gap", 0))])

	# loop
	ctx = fresh()
	ctx.frame = 30
	TLAudio.loop(&"hum", &"engine_hum", {"db": -10.0})
	var n: Node = node_of(ctx)
	var held: bool = n != null and n._loops.has(&"hum")
	TLAudio.set_loop(&"hum", {"db": -4.0})
	var level: float = float(n._loops[&"hum"]["db"]) if held else 99.0
	var looped: bool = held and (n._loops[&"hum"]["player"] as AudioStreamPlayer).stream is AudioStreamWAV \
		and ((n._loops[&"hum"]["player"] as AudioStreamPlayer).stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
	TLAudio.stop_loop(&"hum")
	var stopped: bool = n != null and not n._loops.has(&"hum")
	var loop_rows: int = TLFeel.count(&"loop", "engine_hum")
	say("loop", held and absf(level - -4.0) < 0.01 and looped and stopped and loop_rows == 1, "held=%s db=%.1f looped=%s stopped=%s ledger=%d" % [held, level, looped, stopped, loop_rows])

	# fallback
	Bank.load_rows({"beep": {"channel": "sfx", "takes": [{"file": "no_such_take.ogg"}]}, "zap": {"channel": "sfx", "takes": [{"file": "no_such_take.ogg"}], "loop": true, "synth": {"freq": 110.0, "ms": 500}}})
	var old_beep: PackedByteArray = old_tone(&"beep")
	var r1: Dictionary = Bank.resolve(&"beep", 1, 0, -1, -1.0, TLAudio.PRESETS[&"beep"])
	var r2: Dictionary = Bank.resolve(&"zap", 1, 0, -1, -1.0, {})
	var same_tone: bool = r1["stream"] != null and bool(r1["synth"]) and (r1["stream"] as AudioStreamWAV).data == old_beep
	var z: AudioStreamWAV = r2["stream"]
	var cycles: float = float(z.loop_end) * 110.0 / float(Bank.RATE) if z != null else 0.0
	var zap_ok: bool = z != null and z.loop_mode == AudioStreamWAV.LOOP_FORWARD and absf(cycles - roundf(cycles)) < 0.02
	var all_old: bool = true
	for k: StringName in TLAudio.PRESETS:
		all_old = all_old and TLAudio._stream(k).data == old_tone(k)
	reset_table()
	Bank.table()
	say("fallback", same_tone and zap_ok and all_old, "beep_tone_same=%s zap_loop=%s cycles=%.3f old_tones_same=%s" % [same_tone, zap_ok, cycles, all_old])

	# record
	ctx = fresh(false)       # a pack off stage: unplaced calls are recorded and not played
	var calls: Array = [[1, &"beep", null, 0.0], [2, &"hit_wood", Vector3(1, 0, 0), -6.0], [3, &"no_such_cue", null, 0.0],
		[4, &"bump", null, 0.0], [5, &"bump", null, 0.0], [6, &"cheer", Vector3(0, 2, 0), 0.0]]
	for c: Array in calls:
		ctx.frame = int(c[0])
		TLAudio.play(c[1], c[2], float(c[3]))
	var want: Array = [{"frame": 1, "preset": "beep"}, {"frame": 2, "preset": "hit_wood", "position": Vector3(1, 0, 0)},
		{"frame": 4, "preset": "bump"}, {"frame": 5, "preset": "bump"}, {"frame": 6, "preset": "cheer", "position": Vector3(0, 2, 0)}]
	var got: Array = ctx.audio_events
	var same: bool = got.size() == want.size()
	for i: int in mini(got.size(), want.size()):
		same = same and got[i] == want[i]
	var placed: int = players(ctx).size()
	say("record", same and placed == 2, "rows=%d same=%s players=%d (placed hit_wood and cheer only)" % [got.size(), same, placed])

	# files
	var missing: PackedStringArray = PackedStringArray()
	var count: int = 0
	for cue: StringName in Bank.table():
		var r: Dictionary = Bank.row(cue)
		var lists: Array = [r.get("takes", [])]
		for tier: String in r.get("tiers", {}):
			lists.append(r["tiers"][tier])
		for l: Array in lists:
			for take: Dictionary in l:
				count += 1
				if Bank.file_stream(str(take["file"])) == null:
					missing.append(str(take["file"]))
	say("files", missing.is_empty() and count > 0, "takes=%d missing=%d %s" % [count, missing.size(), ", ".join(missing)])
	TLContext.current = null
	quit()


## TLAudio's stand-in tone as it was before 1.37 (tl_audio.gd `_stream` before the bank), to compare byte for byte.
func old_tone(preset: StringName) -> PackedByteArray:
	var p: Dictionary = TLAudio.PRESETS[preset]
	var rate: int = 22050
	var n: int = int(float(rate) * float(p["ms"]) / 1000.0)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(String(preset))
	for i: int in n:
		var t: float = float(i) / float(rate)
		var env: float = exp(-float(p["decay"]) * t * 4.0) * minf(1.0, float(i) / 60.0)
		var tone: float = sin(TAU * float(p["freq"]) * t)
		var v: float = (tone * (1.0 - float(p["noise"])) + rng.randf_range(-1.0, 1.0) * float(p["noise"])) * env * 0.6
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return data
