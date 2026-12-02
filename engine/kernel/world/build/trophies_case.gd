extends SceneTree
## WP-08-02 (night of 2 Dec 2026): the results card tells the truth (engine/tools/selftest.d/777-home-trophies.sh).
## trophies.gd `record` counts a win only from a pack's TLRules; a pack without one can never record a win, so its card
## must not say "won 0". Headless, no landscape, no dungeon load; the block sets TL_HOME_BUILD_DIR to a scratch folder
## (trophies.gd writes nothing headless without it). Prints `HOME trophies.<case> ok|fail <detail>`, `HOME trophies ok`
## when all pass, and `HOME DONE`.
##   judged    a holder with a TLRules whose first side has won: record writes wins 1; the card data has no `judged`
##             key; the counts line holds "won 1"
##   unjudged  a holder with no TLRules: the file entry is {"plays": 1, "wins": 0} as before; the card data holds
##             "judged": false; the counts line is "played 1 time" (no "won"); the head is "Results"
##   census    for each row of res://boot/dungeons.json, whether any script of that pack holds `TLRules.create(`; prints
##             the names that report a winner and those that do not. Fails only when a row's folder is missing or there
##             are no rows.

const Trophies := preload("res://kernel/world/build/trophies.gd")
const Results := preload("res://kernel/dungeon/results_card.gd")

var ok_all := true


func _initialize() -> void:
	call_deferred("run")


func say(case_name: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME trophies.%s %s %s" % [case_name, "ok" if ok else "fail", detail])


func run() -> void:
	var dir := Trophies.home_dir()
	if dir.is_empty():
		say("setup", false, "TL_HOME_BUILD_DIR is not an absolute folder: trophies.gd writes nothing headless without it")
	else:
		DirAccess.remove_absolute(dir.path_join(Trophies.FILE))
		judged_case()
		unjudged_case()
	census_case()
	print("HOME trophies %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


## What dungeon.gd `close` builds for the card, for `holder` (the pack's root, still loaded) and pack `id`.
func card_of(holder: Node, id: String) -> Dictionary:
	var was: Dictionary = (Trophies.read(Trophies.home_dir()).packs as Dictionary).get(id, {})
	# called by name so the case also runs (red) on a tree without `judges` and the sixth argument of `of_play`
	var judged: bool = bool((Trophies as GDScript).call("judges", holder)) if _has(Trophies, "judges") else true
	var entry: Dictionary = Trophies.record(holder, {"pack": id}, 0)
	var args := ["Case", entry, {}, {}, was]
	if _args_of(Results, "of_play") >= 6:
		args.append(judged)
	var data: Dictionary = (Results as GDScript).callv("of_play", args)
	return {"entry": entry, "data": data, "lines": Results.text_of(data)}


func judged_case() -> void:
	var holder := Node.new()
	var r := TLRules.new()
	r.name = "TLRules"
	r.add_side("blue")
	r.add_side("red")
	holder.add_child(r)
	r.finish("blue", "score")
	var c := card_of(holder, "case.judged")
	holder.free()
	var counts := str(c.lines.counts)
	say("judged", int(c.entry.get("wins", -1)) == 1 and not (c.data as Dictionary).has("judged") and counts.contains("won 1"),
		"entry %s; card data %s; counts '%s'; head '%s'" % [JSON.stringify(c.entry), JSON.stringify(c.data), counts, c.lines.head])


func unjudged_case() -> void:
	var holder := Node.new()
	holder.add_child(Node3D.new())
	var c := card_of(holder, "case.unjudged")
	holder.free()
	var counts := str(c.lines.counts)
	var on_disk: Dictionary = (Trophies.read(Trophies.home_dir()).packs as Dictionary).get("case.unjudged", {})
	say("unjudged", on_disk == {"plays": 1, "wins": 0} and c.data.get("judged", true) == false and counts == "played 1 time"
		and str(c.lines.head) == "Results",
		"file entry %s; card data %s; counts '%s'; head '%s'" % [JSON.stringify(on_disk), JSON.stringify(c.data), counts, c.lines.head])


func census_case() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://boot/dungeons.json"))
	var rows: Array = doc.get("dungeons", []) if doc is Dictionary else []
	var yes := PackedStringArray()
	var no := PackedStringArray()
	var missing := PackedStringArray()
	for row: Variant in rows:
		var p := str((row as Dictionary).get("pack", ""))
		var folder := "res://" + p
		if not DirAccess.dir_exists_absolute(folder):
			missing.append(p)
			continue
		(yes if _holds(folder, "TLRules.create(") else no).append(p.get_file())
	var m := rows.size()
	say("census", m > 0 and missing.is_empty(), "%d of %d report a winner: %s; none: %s%s" % [yes.size(), m, ", ".join(yes),
		", ".join(no), ("; missing folders: " + ", ".join(missing)) if not missing.is_empty() else ""])


func _has(s: GDScript, m: String) -> bool:
	return _args_of(s, m) >= 0


func _args_of(s: GDScript, m: String) -> int:
	for d: Dictionary in s.get_script_method_list():
		if str(d.name) == m:
			return (d.args as Array).size()
	return -1


func _holds(folder: String, needle: String) -> bool:
	for f: String in DirAccess.get_files_at(folder):
		if f.ends_with(".gd") and FileAccess.get_file_as_string(folder.path_join(f)).contains(needle):
			return true
	for d: String in DirAccess.get_directories_at(folder):
		if not d.begins_with(".") and _holds(folder.path_join(d), needle):
			return true
	return false
