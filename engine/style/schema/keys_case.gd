extends SceneTree
## The style key table (challenge-2026-12-01 style-A), headless; block engine/tools/selftest.d/615-style-keys.sh.
##   style.keys.unknown_uniform  crisp with ink.near_pxx: TLStyle.check gives one error naming it
##   style.keys.unknown_gd       crisp with toon.shade_kk: one error naming it
##   style.keys.derived          ink, sky, grade, water, holo: the allowed keys are the uniforms of the section's shaders
##                               (parsed here, from the shader text) plus the named non-uniform keys (water.model, priority,
##                               holo.priority)
##   style.keys.ranges           one row per key: main toon.shade_k 0.9 -> 0.85, a day phase's 0.9 kept (0.95 its top);
##                               a headless hall post with a typo is refused for the key, its list read from the table
##   style.keys.shipped          the four shipped style files: zero hard errors and the clamp notes they had before
## One line per case: STYLEKEYS <name> ok|failed <detail>. The table is loaded by path, so each case reports on its own.

const KEYS_PATH := "res://style/schema/style_keys.gd"
const DAY := preload("res://style/day/style_day.gd")
const FILES: PackedStringArray = ["res://style/style.json", "res://style/style_crisp.json", "res://style/style_diorama.json", "res://style/style_overcast.json"]
const SHADERS: Dictionary = {"ink": ["ink_post", "ink_post_contact"], "sky": ["sky", "sky_cel", "sky_cotton"], "grade": ["grade"],
	"water": ["water", "water_cel", "water_resin"], "holo": ["holo"]}
const NON_UNIFORM: Dictionary = {"water": ["model", "priority"], "holo": ["priority"]}   # TLStyle._fill_special reads <sh>.priority
## the clamp notes each shipped file gave on BASE 8e72ffa3 (none: every shipped value is inside its range)
const SHIPPED_NOTES: Dictionary = {"res://style/style.json": [], "res://style/style_crisp.json": [], "res://style/style_diorama.json": [],
	"res://style/style_overcast.json": []}


func _initialize() -> void:
	var keys: GDScript = load(KEYS_PATH) if ResourceLoader.exists(KEYS_PATH) else null
	_say("unknown_uniform", _unknown("ink", "near_pxx", 5.0))
	_say("unknown_gd", _unknown("toon", "shade_kk", 0.5))
	_say("derived", _derived(keys))
	_say("ranges", _ranges(keys))
	_say("shipped", _shipped())
	quit(0)


func _say(name: String, why: String) -> void:
	print("STYLEKEYS %s %s" % [name, "ok" if why.begins_with("+") else "failed"], " ", why.trim_prefix("+"))


func _crisp() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://style/style_crisp.json"))


func _hard(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for l: String in lines:
		if not l.begins_with("clamped: "):
			out.append(l)
	return out


## A typo in a section: one hard error, naming section.key.
func _unknown(sec: String, key: String, v: Variant) -> String:
	var d := _crisp()
	if not _hard(TLStyle.check(d.duplicate(true))).is_empty():
		return "crisp itself has errors: " + "; ".join(_hard(TLStyle.check(d.duplicate(true))))
	d[sec][key] = v
	var hard := _hard(TLStyle.check(d))
	if hard.size() != 1 or not hard[0].contains("%s.%s" % [sec, key]):
		return "%d hard errors for %s.%s (want 1 naming it): %s" % [hard.size(), sec, key, "; ".join(hard)]
	return "+" + hard[0].left(90)


## The uniforms a shader declares for a material to set (not global, not instance, no sampler).
static func _uniforms(shader: String) -> PackedStringArray:
	var out := PackedStringArray()
	var re := RegEx.create_from_string("(?m)^\\s*uniform\\s+(\\w+)\\s+(\\w+)")
	for m: RegExMatch in re.search_all(FileAccess.get_file_as_string("res://style/shaders/%s.gdshader" % shader)):
		if not m.get_string(1).begins_with("sampler") and not out.has(m.get_string(2)):
			out.append(m.get_string(2))
	return out


func _derived(keys: GDScript) -> String:
	if keys == null:
		return "no key table (%s)" % KEYS_PATH
	var sizes := PackedStringArray()
	for sec: String in SHADERS:
		var want := PackedStringArray()
		for sh: String in SHADERS[sec]:
			for u: String in _uniforms(sh):
				if not want.has(u):
					want.append(u)
		if want.is_empty():
			return "no uniforms parsed for %s" % sec
		var named: Array = NON_UNIFORM.get(sec, [])
		var got := PackedStringArray()
		var all: PackedStringArray = keys.call("allowed", sec)
		for k: String in all:
			if not named.has(k):
				got.append(k)
		for k: String in named:
			if not all.has(k):
				return "%s.%s (named) is not allowed" % [sec, k]
		var a := Array(want)
		var b := Array(got)
		a.sort()
		b.sort()
		if a != b:
			var extra := b.filter(func(x: String) -> bool: return not a.has(x))
			var missing := a.filter(func(x: String) -> bool: return not b.has(x))
			return "%s: table allows %s beyond the uniforms, misses %s" % [sec, str(extra), str(missing)]
		sizes.append("%s=%d" % [sec, want.size()])
	return "+" + " ".join(sizes)


func _ranges(keys: GDScript) -> String:
	if keys == null:
		return "no key table (%s)" % KEYS_PATH
	var row: Dictionary = keys.call("entry", "toon", "shade_k")
	if row.get("range") != [0.2, 0.85] or row.get("day_range") != [0.2, 0.95]:
		return "toon.shade_k row is %s (want range [0.2, 0.85] and day_range [0.2, 0.95] in one row)" % str(row)
	var d := _crisp()
	d["toon"]["shade_k"] = 0.9
	var lines := TLStyle.check(d)
	if not _hard(lines).is_empty() or not "\n".join(lines).contains("clamped: toon.shade_k") or not is_equal_approx(float(d["toon"]["shade_k"]), 0.85):
		return "main toon.shade_k 0.9 gave %s, value %s (want a clamp to 0.85)" % ["; ".join(lines), d["toon"]["shade_k"]]
	var d2 := _crisp()
	d2["day"]["night"]["toon"]["shade_k"] = 0.9
	lines = TLStyle.check(d2)
	var night: float = DAY.phase(d2, "night")["toon.shade_k"]
	if not lines.is_empty() or not is_equal_approx(night, 0.9):
		return "day.night.toon.shade_k 0.9 gave %s, night %s (want accepted, 0.9)" % ["; ".join(lines), night]
	d2["day"]["night"]["toon"]["shade_k"] = 0.99
	night = DAY.phase(d2, "night")["toon.shade_k"]
	if not is_equal_approx(night, 0.95):
		return "day.night.toon.shade_k 0.99 -> %s (want the day scope's top, 0.95)" % night
	var arena: GDScript = load("res://style/tl_style_arena.gd")
	var has_check := false
	for m: Dictionary in arena.get_script_method_list():
		has_check = has_check or String(m["name"]) == "_post_errors"
	if not has_check:
		return "TLStyleArena._post_errors is missing: the hall key check runs after post's headless return"
	if TLStyleArena.post(null, {"ink": {"fade_nearr": 1}}):
		return "post with a typo returned true"
	var errs: PackedStringArray = arena.call("_post_errors", {"ink": {"fade_nearr": 1}})
	if errs.size() != 1 or not errs[0].contains("fade_nearr"):
		return "headless post errors for ink.fade_nearr: %s (want one naming it)" % str(errs)
	var listed: PackedStringArray = errs[0].get_slice("(known: ", 1).trim_suffix(")").split(", ")
	var hall: PackedStringArray = keys.call("hall_keys", "ink")
	var allowed: PackedStringArray = keys.call("allowed", "ink")
	if listed != hall or hall.is_empty():
		return "the post lists %s, the table's hall keys of ink are %s" % [str(listed), str(hall)]
	for k: String in hall:
		if not allowed.has(k):
			return "hall key ink.%s is not a key of ink" % k
	var own: PackedStringArray = arena.call("_post_errors", {})
	if not own.is_empty():
		return "hall_post.json itself: %s" % "; ".join(own)
	return _mirrors(keys, hall.size())


## TLStyle.RANGES, TLStyleArena.POST_GRADE and POST_INK keep their kernel API v1 names as mirrors of the table's rows.
func _mirrors(keys: GDScript, hall_n: int) -> String:
	var table: Dictionary = {}
	for sec: String in keys.call("sections"):
		for k: String in keys.call("allowed", sec):
			var row: Dictionary = keys.call("entry", sec, k)
			if row.has("range"):
				table["%s.%s" % [sec, k]] = row["range"]
	if table.size() != TLStyle.RANGES.size():
		return "TLStyle.RANGES has %d ranges, the table %d" % [TLStyle.RANGES.size(), table.size()]
	for key: String in TLStyle.RANGES:
		if table.get(key) != TLStyle.RANGES[key]:
			return "TLStyle.RANGES[%s] = %s, the table's row %s" % [key, TLStyle.RANGES[key], table.get(key)]
	for pair: Array in [["grade", TLStyleArena.POST_GRADE], ["ink", TLStyleArena.POST_INK]]:
		var pa: PackedStringArray = pair[1]
		var pb: PackedStringArray = keys.call("hall_keys", pair[0])
		var a := Array(pa)
		var b := Array(pb)
		a.sort()
		b.sort()
		if a != b:
			return "TLStyleArena POST list of %s is %s, the table's hall rows %s" % [pair[0], str(a), str(b)]
	return "+main 0.9->0.85, day 0.9 kept, 0.99->0.95, post typo refused headless (%d hall ink keys); %d v1 RANGES mirror the table" % [hall_n, table.size()]


func _shipped() -> String:
	var out := PackedStringArray()
	for f: String in FILES:
		var lines := TLStyle.load_style(f)
		var hard := _hard(lines)
		if not hard.is_empty():
			return "%s: %s" % [f.get_file(), "; ".join(hard)]
		var notes := Array(lines)
		if notes != SHIPPED_NOTES[f]:
			return "%s clamp notes %s, before %s" % [f.get_file(), str(notes), str(SHIPPED_NOTES[f])]
		if TLStyle.style_path != f:
			return "%s was not applied" % f.get_file()
		out.append(f.get_file())
	return "+" + ", ".join(out) + " load with 0 errors"
