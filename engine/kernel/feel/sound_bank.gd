extends RefCounted
## The kernel's sound bank behind TLAudio (WP-04-03, night of 5 Dec 2026). Internal: TLAudio and TLSound preload it.
## The table is `res://kernel/data/sounds.json` (`cues`: name -> row); the files are under `res://kernel/audio/`.
## A cue resolves to a stream, a gain and a pitch. The take and the pitch come from hash([frame, cue, nth call of the
## cue this frame]), never from the simulation's generator: sound is never state. A file that does not load (a checkout
## not yet imported) logs once and falls back to the cue's synth recipe, else to TLAudio's old tone of that name.

const TABLE := "res://kernel/data/sounds.json"
const AUDIO_DIR := "res://kernel/audio/"
const RATE := 22050
const ROW_KEYS: PackedStringArray = ["channel", "takes", "tiers", "pitch", "gap", "voices", "db", "unit_size", "loop",
	"synth", "source", "license", "heard", "note"]
const TAKE_KEYS: PackedStringArray = ["file", "db", "source"]
const TIERS: PackedStringArray = ["soft", "mid", "hard"]
const SYNTH_KEYS: PackedStringArray = ["freq", "ms", "decay", "noise", "partials", "slide", "band", "attack_ms", "seed", "gain"]
const CHANNELS: PackedStringArray = ["sfx", "crowd", "music", "voice", "ambience"]

static var _table: Dictionary = {}          # name -> checked row
static var _loaded: bool = false
static var _errors: PackedStringArray = PackedStringArray()
static var _files: Dictionary = {}          # file -> AudioStream (or null: does not load)
static var _synths: Dictionary = {}         # key -> AudioStreamWAV


## The checked table (loads it once). A row with a fault is left out and its fault kept in `errors()`.
static func table() -> Dictionary:
	if not _loaded:
		_loaded = true
		var f := FileAccess.open(TABLE, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		if not (parsed is Dictionary) or not (parsed as Dictionary).has("cues"):
			_errors.append("%s does not read as {cues: {...}}" % TABLE)
		else:
			for k: String in parsed:
				if not k in ["_about", "cues"]:
					_errors.append("unknown key '%s' at the top of %s" % [k, TABLE])
			load_rows(parsed["cues"])
		for e: String in _errors:
			push_error("TLAudio sound bank: " + e)
	return _table


## Checks and takes `cues` as the table (the case script hands a table of its own). Returns the faults found.
static func load_rows(cues: Dictionary) -> PackedStringArray:
	_table = {}
	var found := PackedStringArray()
	for name: String in cues:
		var why: String = check_row(cues[name])
		if why.is_empty():
			_table[StringName(name)] = cues[name]
		else:
			found.append("cue '%s': %s" % [name, why])
	_errors.append_array(found)
	_loaded = true
	return found


static func errors() -> PackedStringArray:
	return _errors


static func check_row(row: Variant) -> String:
	if not (row is Dictionary):
		return "not an object"
	for k: String in row:
		if not ROW_KEYS.has(k):
			return "unknown key '%s'" % k
	if not CHANNELS.has(str(row.get("channel", ""))):
		return "channel must be one of %s" % ", ".join(CHANNELS)
	var lists: Array = [row.get("takes", [])]
	if row.has("tiers"):
		if not (row["tiers"] is Dictionary):
			return "tiers must be an object"
		for t: String in row["tiers"]:
			if not TIERS.has(t):
				return "unknown tier '%s'" % t
			lists.append(row["tiers"][t])
	for l: Variant in lists:
		if not (l is Array):
			return "takes must be a list"
		for take: Variant in l:
			if not (take is Dictionary) or not (take as Dictionary).has("file"):
				return "a take must be {file, db?}"
			for k: String in take:
				if not TAKE_KEYS.has(k):
					return "unknown take key '%s'" % k
			if str(take["file"]).contains("..") or str(take["file"]).contains("://"):
				return "a take's file is a name under res://kernel/audio/"
	if row.has("pitch") and not (row["pitch"] is Array and (row["pitch"] as Array).size() == 2):
		return "pitch must be [low, high] semitones"
	if row.has("synth"):
		if not (row["synth"] is Dictionary):
			return "synth must be an object"
		for k: String in row["synth"]:
			if not SYNTH_KEYS.has(k):
				return "unknown synth key '%s'" % k
	return ""


static func has(cue: StringName) -> bool:
	return table().has(cue)


static func row(cue: StringName) -> Dictionary:
	return table().get(cue, {})


static func channel_of(cue: StringName) -> String:
	return str(row(cue).get("channel", "crowd" if cue == &"cheer" else "sfx"))


## The takes a call may pick from: the tier its strength names (soft under 1/3, hard from 2/3, mid between; no strength:
## mid), else the cue's takes. A tier that is absent falls to the nearest one present.
static func takes_for(r: Dictionary, strength: float) -> Array:
	var tiers: Dictionary = r.get("tiers", {})
	if not tiers.is_empty():
		var want: String = "mid" if strength < 0.0 else ("soft" if strength < 1.0 / 3.0 else ("hard" if strength >= 2.0 / 3.0 else "mid"))
		var order: Dictionary = {"soft": ["soft", "mid", "hard"], "mid": ["mid", "soft", "hard"], "hard": ["hard", "mid", "soft"]}
		for t: String in order[want]:
			if (tiers.get(t, []) as Array).size() > 0:
				return tiers[t]
	return r.get("takes", [])


## Resolves one call: {stream, db, pitch, take, synth}. `nth` = calls of this cue already made this frame, `last` = the
## take this cue played last in this pack (-1: none), `strength` < 0 = none, `fallback` = the old preset's tone recipe,
## `looping` = a loop whatever the row says. The stream is null when nothing can sound.
static func resolve(cue: StringName, frame: int, nth: int, last: int, strength: float, fallback: Dictionary = {}, looping: bool = false) -> Dictionary:
	var r: Dictionary = row(cue)
	var loops: bool = looping or bool(r.get("loop", false))
	var h: int = hash([frame, String(cue), nth])
	var takes: Array = takes_for(r, strength)
	var take: int = -1
	var stream: AudioStream = null
	var db: float = float(r.get("db", 0.0))
	if takes.size() > 0:
		take = posmod(h, takes.size())
		if take == last and takes.size() >= 2:
			take = (take + 1) % takes.size()
		stream = file_stream(str(takes[take]["file"]), loops)
		db += float(takes[take].get("db", 0.0))
	var synth: bool = false
	if stream == null:
		var recipe: Dictionary = r.get("synth", fallback)
		if not recipe.is_empty():
			stream = synth_stream(String(cue), recipe, loops)
			synth = true
			db = float(r.get("db", 0.0)) if r.has("synth") else 0.0      # an old preset's tone plays at its old level
	var p: Array = r.get("pitch", [0.0, 0.0])
	var u: float = float(posmod(h >> 8, 1000)) / 999.0
	var semis: float = lerpf(float(p[0]), float(p[1]), u)
	return {"stream": stream, "db": db, "pitch": pow(2.0, semis / 12.0), "take": take, "synth": synth}


## A bank file (cached; null when it does not load, logged once).
static func file_stream(file: String, looping: bool = false) -> AudioStream:
	var key: String = file + ("|loop" if looping else "")
	if _files.has(key):
		return _files[key]
	var path: String = AUDIO_DIR + file
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	if s == null:
		push_warning("TLAudio sound bank: '%s' does not load (is the project imported?); the cue falls back" % path)
	elif looping:
		s = s.duplicate() as AudioStream
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		elif s is AudioStreamWAV:
			(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	_files[key] = s
	return s


## A synthesised sound from a recipe: {freq (Hz), ms, decay (higher = shorter), noise (0..1), partials? [[ratio, gain]],
## slide? (semitones over the length), band? [low Hz, high Hz] (the noise's band), attack_ms?, seed?, gain? (0.6)}.
## Noise from a fixed seed (the cue's name). A loop is a whole number of the base tone's cycles and its noise is
## cross-faded end into start, so it repeats without a click. Without the optional keys the wave is TLAudio's old tone.
static func synth_stream(name: String, p: Dictionary, looping: bool = false) -> AudioStreamWAV:
	var key: String = name + "|" + str(p) + ("|loop" if looping else "")
	if _synths.has(key):
		return _synths[key]
	var freq: float = float(p.get("freq", 440.0))
	var n: int = int(float(RATE) * float(p.get("ms", 200)) / 1000.0)
	if looping and freq > 0.0:
		var cycles: float = maxf(round(float(n) * freq / float(RATE)), 1.0)     # whole cycles of the base tone
		n = int(round(cycles * float(RATE) / freq))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.get("seed", hash(name)))
	var partials: Array = p.get("partials", [[1.0, 1.0]])
	var noise: float = float(p.get("noise", 0.0))
	var band: Array = p.get("band", [])
	var slide: float = float(p.get("slide", 0.0))
	var attack: float = maxf(float(p["attack_ms"]), 0.01) * float(RATE) / 1000.0 if p.has("attack_ms") else 60.0   # samples
	var gain: float = float(p.get("gain", 0.6))
	var decay: float = float(p.get("decay", 1.0))
	var lo_a: float = 0.0
	var hi_a: float = 1.0
	if band.size() == 2:
		hi_a = clampf(TAU * float(band[1]) / float(RATE), 0.0, 1.0)        # one-pole low pass at the band's top
		lo_a = clampf(TAU * float(band[0]) / float(RATE), 0.0, 1.0)        # minus a low pass at its bottom = band
	var noise_v := PackedFloat64Array()
	noise_v.resize(n)
	var lp_hi: float = 0.0
	var lp_lo: float = 0.0
	for i: int in n:
		var w: float = rng.randf_range(-1.0, 1.0)
		if band.size() == 2:
			lp_hi += hi_a * (w - lp_hi)
			lp_lo += lo_a * (w - lp_lo)
			w = (lp_hi - lp_lo) * 2.0
		noise_v[i] = w
	if looping:      # cross-fade the last tenth of the noise into its start
		var x: int = n / 10
		for i: int in x:
			var t: float = float(i) / float(maxi(x, 1))
			noise_v[i] = noise_v[i] * t + noise_v[n - x + i] * (1.0 - t)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phases: Array = []
	for _q: Variant in partials:
		phases.append(0.0)
	for i: int in n:
		var t: float = float(i) / float(RATE)
		var env: float = 1.0 if looping else exp(-decay * t * 4.0) * minf(1.0, float(i) / attack)
		var f: float = freq * pow(2.0, slide * float(i) / float(maxi(n, 1)) / 12.0)
		var tone: float = 0.0
		var plain: bool = partials.size() == 1 and is_equal_approx(float(partials[0][0]), 1.0) and slide == 0.0
		if plain:
			tone = sin(TAU * freq * t) * float(partials[0][1])
		else:
			for k: int in partials.size():
				phases[k] = float(phases[k]) + TAU * f * float(partials[k][0]) / float(RATE)
				tone += sin(float(phases[k])) * float(partials[k][1])
		var v: float = (tone * (1.0 - noise) + noise_v[i] * noise) * env * gain
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	_synths[key] = wav
	return wav
