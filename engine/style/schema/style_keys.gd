extends RefCounted
## The key table of style files (keys.json beside this file; challenge-2026-12-01 style-A): every key a style section may
## hold, declared once, with its type, range, day scope range and default. TLStyle.check, the day overlay
## (day/style_day.gd) and the hall post (TLStyleArena.post) read it; an unknown key in any section is an error.
## A section with `shaders` takes every uniform those shaders declare (read from the shader text, so it works headless
## and a new uniform needs no line in the table) plus its listed keys. Not pack API; nothing outside engine/style.
##   allowed(sec)       every key the section may hold          entry(sec, key)   the table row ({} when it has none)
##   check(d)           unknown keys, types, required keys; ranged numbers clamped in place ("clamped: " notes)
##   value(d, sec, k)   the file's value, else the table's default (null when neither)
##   vec4(d, sec, ks)   four such values as a Vector4 of floats  day_keys() / day_range(key) / hall_keys(sec)

const PATH: String = "res://style/schema/keys.json"
const SHADER_DIR: String = "res://style/shaders/"

static var _t: Dictionary = _read()
static var _allowed: Dictionary = _derive()      # section -> PackedStringArray


static func _read() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("sections") is Dictionary):
		push_error("style keys: %s does not read" % PATH)
		return {"sections": {}}
	return parsed


static func _derive() -> Dictionary:
	var out: Dictionary = {}
	for sec: String in _t["sections"]:
		var keys := PackedStringArray((_rows(sec)).keys())
		for sh: String in (_t["sections"][sec] as Dictionary).get("shaders", []):
			for u: String in uniforms(SHADER_DIR + sh + ".gdshader", {}):
				if not keys.has(u):
					keys.append(u)
		out[sec] = keys
	return out


## The uniforms a material can set in a shader file (not global, not instance, no sampler), includes followed (the
## style's own: an absolute path under res://style/ or one relative to the file).
static func uniforms(path: String, seen: Dictionary = {}) -> PackedStringArray:
	var out := PackedStringArray()
	if seen.has(path):
		return out
	seen[path] = true
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty() and ResourceLoader.exists(path):
		var sh: Resource = load(path)          # an export that keeps no shader source as a file still has the code
		text = String(sh.get("code")) if sh != null else ""
	for m: RegExMatch in RegEx.create_from_string("(?m)^\\s*uniform\\s+(\\w+)\\s+(\\w+)").search_all(text):
		if not m.get_string(1).begins_with("sampler") and not out.has(m.get_string(2)):
			out.append(m.get_string(2))
	for m: RegExMatch in RegEx.create_from_string("(?m)^\\s*#include\\s+\"([^\"]+)\"").search_all(text):
		var inc: String = m.get_string(1) if m.get_string(1).begins_with("res://style/") else path.get_base_dir() + "/" + m.get_string(1)
		for u: String in uniforms(inc, seen):
			if not out.has(u):
				out.append(u)
	return out


static func _rows(sec: String) -> Dictionary:
	return ((_t["sections"] as Dictionary).get(sec, {}) as Dictionary).get("keys", {})


static func sections() -> PackedStringArray:
	return PackedStringArray((_t["sections"] as Dictionary).keys())


static func allowed(sec: String) -> PackedStringArray:
	return _allowed.get(sec, PackedStringArray())


static func entry(sec: String, key: String) -> Dictionary:
	return _rows(sec).get(key, {})


static func _is(v: Variant, type: String) -> bool:
	match type:
		"number": return v is float or v is int
		"colour": return v is String and Color.html_is_valid(String(v))
		"bool": return v is bool
		"string": return v is String
		"object": return v is Dictionary
		"array": return v is Array
	return true


## Errors for an unknown key, a value of the wrong type or a missing required key, in every keyed section of `d`;
## a ranged number outside its range is clamped in place with a "clamped: " note (the file is still applied).
static func check(d: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for sec: String in _t["sections"]:
		if not d.has(sec):
			continue
		if not (d[sec] is Dictionary):
			out.append("%s must be an object" % sec)
			continue
		var s: Dictionary = d[sec]
		var rows: Dictionary = _rows(sec)
		for k: String in s:
			var row: Dictionary = rows.get(k, {})
			var type: String = String(row.get("type", "number" if row.has("range") else ""))
			if k.begins_with("_"):
				continue
			if not allowed(sec).has(k):
				out.append("%s.%s is not a key of %s (keys: %s)" % [sec, k, sec, ", ".join(allowed(sec))])
			elif not _is(s[k], type):
				out.append("%s.%s must be a %s" % [sec, k, type])
			elif row.has("range"):
				var v: float = float(s[k])
				var c: float = clampf(v, float(row["range"][0]), float(row["range"][1]))
				if not is_equal_approx(v, c):
					out.append("clamped: %s.%s = %s is outside %s, using %s" % [sec, k, v, row["range"], c])
					s[k] = c
		for k: String in rows:
			if bool(rows[k].get("need", false)) and not s.has(k):
				out.append("%s.%s is required" % [sec, k])
	return out


## The file's value of sec.key, else the table's default (`default_key`: the file's value of that key of the section).
static func value(d: Dictionary, sec: String, key: String) -> Variant:
	var s: Variant = d.get(sec, {})
	if s is Dictionary and (s as Dictionary).has(key):
		return s[key]
	var row: Dictionary = entry(sec, key)
	if row.has("default_key"):
		return (s as Dictionary).get(String(row["default_key"])) if s is Dictionary else null
	return row.get("default")


static func vec4(d: Dictionary, sec: String, keys: Array) -> Vector4:
	return Vector4(float(value(d, sec, keys[0])), float(value(d, sec, keys[1])), float(value(d, sec, keys[2])), float(value(d, sec, keys[3])))


## {section: [keys a day phase may name]}, sections in the table's `day_sections` order, keys in row order.
static func day_keys() -> Dictionary:
	var out: Dictionary = {}
	for sec: String in _t.get("day_sections", []):
		var keys: Array = []
		for k: String in _rows(sec):
			if bool(_rows(sec)[k].get("day", false)):
				keys.append(k)
		out[sec] = keys
	return out


## The clamp a day phase gets for "sec.key" (or "lamps"): [lo, hi], or [] for none.
static func day_range(key: String) -> Array:
	if key == "lamps":
		return _t.get("day_lamps", [])
	return entry(key.get_slice(".", 0), key.get_slice(".", 1)).get("day_range", [])


## The keys TLStyleArena.post may set in a section (grade, ink).
static func hall_keys(sec: String) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in _rows(sec):
		if bool(_rows(sec)[k].get("hall", false)):
			out.append(k)
	return out
