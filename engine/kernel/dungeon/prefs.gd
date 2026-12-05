extends RefCounted
## WP-10-04 (night of 5 Dec 2026): what a person picked in the exe's dungeons, kept between plays. No class_name; loaded
## by path. One file, user://dungeon_prefs.json (TL_DUNGEON_PREFS=<abs file> names another, as TL_USER_DUNGEONS does):
##   {"schema": "thirdlife.prefs/1", "levels": {"<pack id>": "<the level action picked on the pause card>"}}
## A file with an unknown key (or another schema) is refused, said on the log, and replaced at the next save. Only a
## person's run reads or writes it (kernel/dungeon/dungeon.gd): a counted run never does.

const SCHEMA: String = "thirdlife.prefs/1"
const FILE: String = "user://dungeon_prefs.json"


static func path() -> String:
	var p: String = OS.get_environment("TL_DUNGEON_PREFS")
	return p if not p.is_empty() else FILE


## Why the parsed file `d` is refused ("" when it is good).
static func check(d: Variant) -> String:
	if not (d is Dictionary):
		return "not a JSON object"
	for k: Variant in (d as Dictionary).keys():
		if not str(k) in ["schema", "levels"]:
			return "unknown key '%s'" % str(k)
	if str((d as Dictionary).get("schema", "")) != SCHEMA:
		return "its schema is not %s" % SCHEMA
	var lv: Variant = (d as Dictionary).get("levels", {})
	if not (lv is Dictionary):
		return "levels is not an object"
	for k: Variant in (lv as Dictionary).keys():
		if not ((lv as Dictionary)[k] is String):
			return "the level of '%s' is not a string" % str(k)
	return ""


## {pack id: action}; {} when there is no file or it is refused.
static func levels() -> Dictionary:
	var p: String = path()
	if not FileAccess.file_exists(p):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	var why: String = check(d)
	if not why.is_empty():
		print("[dungeon] prefs %s refused (%s): it is replaced at the next save" % [p, why])
		return {}
	return ((d as Dictionary).get("levels", {}) as Dictionary).duplicate()


## The level action last picked for `pack_id` ("" when none).
static func level_of(pack_id: String) -> String:
	return str(levels().get(pack_id, ""))


## Keeps `action` as the pick of `pack_id`. False when the file cannot be written.
static func set_level(pack_id: String, action: String) -> bool:
	if pack_id.is_empty() or action.is_empty():
		return false
	var lv: Dictionary = levels()
	lv[pack_id] = action
	var p: String = path()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p).get_base_dir())
	var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		print("[dungeon] prefs %s cannot be written" % p)
		return false
	f.store_string(JSON.stringify({"schema": SCHEMA, "levels": lv}, "  ", true) + "\n")
	f.close()
	return true
