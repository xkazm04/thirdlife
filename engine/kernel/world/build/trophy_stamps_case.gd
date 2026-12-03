extends SceneTree
## WP-08-09 (night of 2-3 Dec 2026): each house game unlocks something to build (engine/tools/selftest.d/
## 783-home-trophy-stamps.sh). Seven shipped stamps (res://kernel/world/build/trophies, made by stamp_trophies_make.gd),
## each granted by playing its house game once (unlocks.json); a stamp grant is honoured: the shipped stamp is locked
## until its rule is met. Headless, no landscape. Prints `HOME trophy-stamps.<case> ok|fail <detail>`,
## `HOME trophy-stamps ok` when all pass, and `HOME DONE`.
##   files    seven files, the names decided in the plan, each valid, at most 200 blocks, materials 1-9, no pieces
##   rules    unlocks.json grants each its stamp for one play of its game, and nothing that is free today is locked
##   locked   with no trophies each is locked in the stamp tool ("locked" on its slot, the condition "play <game> once",
##            check_at refuses); with a fixture trophies.json of one play each, all are free
##   listed   the shipped stamps are the first pages (the three starters, then the seven), before your own
##   batch    placing one (unlocked) is one batch: one undo step, its blocks all placed
##   card     the results card of a first play of Hokej names the stamp it unlocked ("Unlocked: goal and boards stamp")

const HomeBuild := preload("res://kernel/world/build/home_build.gd")
const BuildMode := preload("res://kernel/world/build/build_mode.gd")
const StampFile := preload("res://kernel/world/build/stamp_file.gd")
const StampCode := preload("res://kernel/world/build/stamp_code.gd")
const Unlocks := preload("res://kernel/world/build/unlocks.gd")
const Results := preload("res://kernel/dungeon/results_card.gd")
const Blocks := preload("res://kernel/world/build/blocks.gd")
const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const DIR := "res://kernel/world/build/trophies"
const TMP := "user://tl_trophy_stamps_case"
const WANT := {"Goal and boards": "game.hokej", "Robot pen": "game.robot_soccer", "Trick rail": "game.arsenal_hockey",
	"Hoop wall": "game.half_court", "Kart ramp": "game.bumper_kart_football", "Shield rack": "game.shield_wall",
	"Hangar arch": "game.biplane_duel"}

var ok_all := true
var tmp := ""


func _initialize() -> void:
	call_deferred("run")


func say(case_name: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME trophy-stamps.%s %s %s" % [case_name, "ok" if ok else "fail", detail])


func key_of(name: String) -> String:
	return StampFile.slug_of(name).replace("-", "_")


func run() -> void:
	tmp = ProjectSettings.globalize_path(TMP)
	CaseUtil.remove_dir(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	var shipped := files_case()
	rules_case()
	await locked_case(shipped)
	CaseUtil.remove_dir(tmp)
	print("HOME trophy-stamps %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func files_case() -> Array:
	var l: Dictionary = StampFile.list(ProjectSettings.globalize_path(DIR))
	var names := []
	var bad := []
	for e: Dictionary in l.stamps:
		var d: Dictionary = e.stamp
		names.append(str(d.name))
		var n := (d.get("blocks", []) as Array).size()
		if n > 200 or n == 0:
			bad.append("%s: %d blocks" % [d.name, n])
		if d.has("pieces") or d.has("zones") or d.has("rules"):
			bad.append("%s holds pieces, zones or rules" % d.name)
		for b: Array in d.get("blocks", []):
			var m := Blocks.mat_of(int(b[3]))
			if m < 1 or m > 9:
				bad.append("%s: material %d" % [d.name, m])
				break
	var want := WANT.keys()
	want.sort()
	var got := names.duplicate()
	got.sort()
	say("files", got == want and bad.is_empty() and (l.bad as Array).is_empty(), "%d files: %s; bad %s; unreadable %s" % [names.size(), ", ".join(names), str(bad), str(l.bad)])
	return l.stamps


func rules_case() -> void:
	var r: Dictionary = Unlocks.read_rules(Unlocks.RULES)
	var found := {}
	for rule: Dictionary in r.rules:
		for s: Variant in (rule.grant as Dictionary).get("stamps", []):
			found[str(s)] = [str(rule.when.pack), (rule.when as Dictionary).keys(), int(rule.when.get("plays", 0))]
	var missing := []
	for nm: String in WANT:
		var f: Variant = found.get(key_of(nm))
		if f == null or str(f[0]) != WANT[nm] or int(f[2]) != 1 or (f[1] as Array).size() != 2:
			missing.append(nm)
	# nothing free today is locked: with no trophies, the only new locks are the seven stamps
	var u := Unlocks.new("")
	var stamps_locked := (u.locks().keys() as Array).filter(func(k: String) -> bool: return k.begins_with("stamps:"))
	say("rules", (r.errors as Array).is_empty() and missing.is_empty() and stamps_locked.size() == 7,
		"errors %s; not granted for one play of its game: %s; stamp locks with no trophies: %d" % [str(r.errors), str(missing), stamps_locked.size()])


func tool_in(sub: String, trophies: Dictionary) -> Array:
	var dir := tmp.path_join(sub)
	DirAccess.make_dir_recursive_absolute(dir)
	if not trophies.is_empty():
		var f := FileAccess.open(dir.path_join("trophies.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"schema": "tl.trophies/1", "packs": trophies}) + "\n")
		f.close()
	var b: RefCounted = HomeBuild.new(null, null, {})
	var bm: Node = BuildMode.new()
	bm.set("build", b)
	root.add_child(bm)
	bm.open(dir)
	var t: RefCounted = null
	for x: RefCounted in bm.get("tools"):
		if str(x.get("id")) == "stamp":
			t = x
	t.call("selected", true)                    # the Home's unlocks and the stamp list, as picking the tool does
	return [bm, t, b]


func index_of(t: RefCounted, name: String) -> int:
	var st: Array = t.get("stamps")
	for i: int in st.size():
		if str(st[i].stamp.name) == name:
			return i
	return -1


func locked_case(shipped: Array) -> void:
	# no trophies
	var a := tool_in("none", {})
	var t: RefCounted = a[1]
	var locked := []
	var labels := []
	var refused := []
	for nm: String in WANT:
		var i := index_of(t, nm)
		if i < 0:
			continue
		t.set("current", i)
		var why: String = t.call("locked_in", (t.get("stamps") as Array)[i].stamp)
		if why.begins_with("%s is locked: play " % nm):
			locked.append(nm)
		var r: String = t.call("check_at", Vector3i(40, 1, 40))
		if r != "":
			refused.append(nm)
		for s: Dictionary in t.call("slots"):
			if str(s.label).begins_with(nm + "\n") and str(s.label).ends_with("locked"):
				labels.append(nm)
	t.set("current", -1)
	var listed := pages_case(t)
	(a[0] as Node).queue_free()
	await process_frame
	say("locked", locked.size() == 7 and refused.size() == 7 and labels.size() == 7,"locked %d (%s); check_at refused %d; slot labels 'locked' %d" % [locked.size(), ", ".join(locked), refused.size(), labels.size()])
	say("listed", listed == "", listed if listed != "" else "the starters, then the seven, before your own")
	# one play each
	var tro := {}
	for nm: String in WANT:
		tro[WANT[nm]] = {"plays": 1, "wins": 0}
	var c := tool_in("played", tro)
	var t2: RefCounted = c[1]
	var b: RefCounted = c[2]
	var free := []
	for nm: String in WANT:
		var i := index_of(t2, nm)
		if i >= 0 and str(t2.call("locked_in", (t2.get("stamps") as Array)[i].stamp)) == "":
			free.append(nm)
	var gi := index_of(t2, "Goal and boards")
	var placed := ""
	var undo_before := 0
	var undo_after := 0
	var blocks := 0
	var want_blocks := 0
	if gi >= 0:
		t2.set("current", gi)
		want_blocks = ((t2.get("stamps") as Array)[gi].stamp.get("blocks", []) as Array).size()
		undo_before = int(b.call("stats").undo)
		placed = t2.call("place_at", Vector3i(40, 1, 40))
		undo_after = int(b.call("stats").undo)
		blocks = int(b.get("blocks").get("total"))
	(c[0] as Node).queue_free()
	await process_frame
	say("batch", free.size() == 7 and gi >= 0 and placed == "" and undo_after == undo_before + 1 and blocks == want_blocks,
		"free after one play each: %d; placing Goal and boards: '%s', undo steps %d -> %d, %d of %d blocks" % [free.size(), placed, undo_before, undo_after, blocks, want_blocks])
	# the results card of a first play of Hokej
	var dir := tmp.path_join("card")
	DirAccess.make_dir_recursive_absolute(dir)
	var before: Dictionary = Unlocks.new(dir).locks()
	var f := FileAccess.open(dir.path_join("trophies.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": "tl.trophies/1", "packs": {"game.hokej": {"plays": 1, "wins": 0}}}) + "\n")
	f.close()
	var after: Dictionary = Unlocks.new(dir).locks()
	var data: Dictionary = Results.of_play("Hokej", {"plays": 1, "wins": 0}, before, after, {})
	var lines: Dictionary = Results.text_of(data)
	say("card", str(lines.unlocked).contains("goal and boards stamp"), "card: '%s'" % str(lines.unlocked))


## "" when the slot pages list the shipped stamps first (the starters, then the seven), else what is wrong.
func pages_case(t: RefCounted) -> String:
	var st: Array = t.get("stamps")
	var order := []
	for p: Array in t.call("pages"):
		for i: int in p:
			order.append(str(st[i].stamp.name))
	var starters := StampCode.starters().filter(func(e: Dictionary) -> bool: return str(e.path).contains("/starters/")).map(func(e: Dictionary) -> String: return str(e.stamp.name))
	var seven := WANT.keys()
	seven.sort_custom(func(x: String, y: String) -> bool: return StampFile.slug_of(x) < StampFile.slug_of(y))
	var want: Array = starters + seven
	if order.slice(0, want.size()) != want:
		return "pages list %s, want %s first" % [str(order), str(want)]
	return ""
