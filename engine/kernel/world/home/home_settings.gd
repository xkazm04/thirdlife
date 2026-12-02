extends RefCounted
## WP-08-01 (night of 2 Dec 2026): the Home's one settings file, `<home>/settings.json` (user://home, or
## TL_HOME_BUILD_DIR; never in build.json). Two modules use it: the day cycle (home/day_cycle.gd, `day`) and the command
## bar's calls log (build/command_calls.gd, `llm_calls_per_day`). Both read it here, so each accepts the other's key and
## both give the same verdict on a file. Static functions only.
##   {"schema": "tl.home-settings/1", "day": {"frame": 0..86399, "cycle": "run"|"hold"}, "llm_calls_per_day": n >= 0}
## `day` is optional (absent: noon, running) and so is `llm_calls_per_day` (absent: 30). A file with no `schema` whose
## only key is `llm_calls_per_day` (the form of 26 Nov) is valid and gains the schema at the next write. Every other
## unknown key is an error for both readers, and a file that does not read is never written over.

const SCHEMA := "tl.home-settings/1"
const FILE := "settings.json"
const KEYS := ["schema", "day", "llm_calls_per_day"]
const DAY_FRAMES := 86400


## {"ok", "reason", "doc"}: the file in `dir` (none there: ok, an empty doc).
static func read(dir: String) -> Dictionary:
	var path := dir.path_join(FILE)
	if dir.is_empty() or not FileAccess.file_exists(path):
		return {"ok": true, "reason": "", "doc": {}}
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var why := error_of(doc)
	if why != "":
		return {"ok": false, "reason": why, "doc": {}}
	return {"ok": true, "reason": "", "doc": doc}


## "" or what is wrong with a parsed settings document: the one verdict both readers use.
static func error_of(doc: Variant) -> String:
	if not (doc is Dictionary):
		return "not a JSON object"
	for k: Variant in doc:
		if not KEYS.has(k):
			return "unknown key '%s'" % str(k)
	if doc.has("schema"):
		if str(doc.schema) != SCHEMA:
			return "schema is not %s" % SCHEMA
	elif doc.has("day"):
		return "schema is not %s" % SCHEMA
	if doc.has("day"):
		if not (doc.day is Dictionary):
			return "day must be an object"
		for k: Variant in doc.day:
			if k != "frame" and k != "cycle":
				return "unknown key 'day.%s'" % str(k)
		var f: Variant = doc.day.get("frame")
		if not _whole(f) or float(f) >= DAY_FRAMES:
			return "day.frame must be a whole number 0..%d" % (DAY_FRAMES - 1)
		if not ["run", "hold"].has(str(doc.day.get("cycle", ""))):
			return "day.cycle must be \"run\" or \"hold\""
	if doc.has("llm_calls_per_day") and not _whole(doc.llm_calls_per_day):
		return "llm_calls_per_day must be a whole number of 0 or more"
	return ""


## Merges `part` into the file in `dir` and writes it whole (a temporary file, read back, renamed in), keys in KEYS
## order, one-space indent. Refuses ("" or why) when the file on disk does not read, or the result would not.
static func write(dir: String, part: Dictionary) -> String:
	var r := read(dir)
	if not bool(r.ok):
		return "%s could not be read (%s); it was not written over" % [FILE, r.reason]
	var doc: Dictionary = (r.doc as Dictionary).duplicate(true)
	doc.merge(part, true)
	var out := {"schema": SCHEMA}
	if doc.has("day") and doc.day is Dictionary:
		out["day"] = {"frame": int(doc.day.get("frame", 0)), "cycle": str(doc.day.get("cycle", ""))}
	elif doc.has("day"):
		out["day"] = doc.day
	if doc.has("llm_calls_per_day"):
		out["llm_calls_per_day"] = int(doc.llm_calls_per_day) if _whole(doc.llm_calls_per_day) else doc.llm_calls_per_day
	for k: Variant in doc:
		if not out.has(k):
			out[k] = doc[k]                     # a key `part` brought that the file may not hold: error_of refuses it
	var why := error_of(out)
	if why != "":
		return "not written: %s" % why
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("user://") else dir)
	var path := dir.path_join(FILE)
	var text := JSON.stringify(out, " ", false) + "\n"
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "cannot write %s (error %d)" % [tmp, FileAccess.get_open_error()]
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return "the temporary file %s did not read back whole; %s was not touched" % [tmp, FILE]
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		DirAccess.remove_absolute(tmp)
		return "could not rename %s to %s (error %d); %s was not touched" % [tmp, path, err, FILE]
	return ""


static func _whole(v: Variant) -> bool:
	return (v is float or v is int) and float(v) == floorf(float(v)) and float(v) >= 0.0
