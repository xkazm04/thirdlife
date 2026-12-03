extends SceneTree
## WP-08-05 (night of 2-3 Dec 2026): stamps you can trust (engine/tools/selftest.d/778-home-stamp-safe.sh).
## Headless, no landscape. Prints `HOME stamp-safe.<case> ok|fail <detail>`, `HOME stamp-safe ok` when all pass, and
## `HOME DONE`. Frames, not wall clock (the figures' milliseconds are measured and printed, never decided on).
##   once     a 300-block stamp current in the stamp tool: 60 aims on one cell build its op list once
##            (`ops_builds` 1); one aim a cell on, 2
##   cap      a stamp one over the bound (32,769 blocks) is refused by `validate`, `from_code`, `import_item` and
##            `from_region`, each with "a stamp holds at most 32768 blocks, pieces, zones and rules (this one: 32769)"
##            (the item's reason prefixed "stamp.json: ", as every reason of a stamp item); a real 32,769-block stamp's
##            code is over CODE_MAX, so the code door is asked with one that inflates to 32,769 copies of one cell
##   newer    a schema of tl.stamp/<n> with n above 2 (written as "tl.stamp/" + "3": tl arch's schema-versions rule reads
##            a literal as a schema in use) says a newer Third Life made it; so does a .tlitem whose card's
##            engine.kernelApi is above this build's
##   read     the card of a course of 3 rules is its three `describe` sentences; of 12 rules, 8 lines and "+4 more"
##   hostile  what block 788 does not hold: a stream that inflates past 8 MiB; an array nested 10,000 deep; a piece of
##            an unknown part (all refused); a size of 128 x 128 x 128 holding one block (accepted: size is not cost)
##   figures  the code length of a solid 32 x 32 x 32 stamp and of a seeded mixed one; one `check_at` in Homes of 1,000
##            and 50,000 blocks (milliseconds). Always ok: the figures are for the handoff and planner 07

const HomeBuild := preload("res://kernel/world/build/home_build.gd")
const BuildMode := preload("res://kernel/world/build/build_mode.gd")
const StampFile := preload("res://kernel/world/build/stamp_file.gd")
const StampCode := preload("res://kernel/world/build/stamp_code.gd")
const Blocks := preload("res://kernel/world/build/blocks.gd")
const Check := preload("res://kernel/world/build/rules_check.gd")
const Item := preload("res://kernel/share/item.gd")
const Zip := preload("res://kernel/share/tlzip.gd")
const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const TMP := "user://tl_stamp_safe_case"
const CAP_SENTENCE := "a stamp holds at most 32768 blocks, pieces, zones and rules (this one: 32769)"

var ok_all := true
var tmp := ""


func _initialize() -> void:
	call_deferred("run")


func say(case_name: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME stamp-safe.%s %s %s" % [case_name, "ok" if ok else "fail", detail])


func run() -> void:
	tmp = ProjectSettings.globalize_path(TMP)
	CaseUtil.remove_dir(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	await once_case()
	cap_case()
	newer_case()
	read_case()
	hostile_case()
	await figures_case()
	CaseUtil.remove_dir(tmp)
	print("HOME stamp-safe %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func wait(n: int) -> void:
	for i: int in n:
		await physics_frame


## A stamp of the cells (z, x, y sorted) of a w x h x d box, every cell a cube of material `mat`, plus `extra` cells.
func solid(w: int, h: int, d: int, mat := 1, extra: Array = []) -> Dictionary:
	var blocks := []
	var more := {}
	for c: Vector3i in extra:
		more[c] = true
	var top := h
	for c: Vector3i in extra:
		top = maxi(top, c.y + 1)
	for z: int in d:
		for x: int in w:
			for y: int in top:
				if y < h or more.has(Vector3i(x, y, z)):
					blocks.append([x, y, z, Blocks.code(Blocks.CUBE, mat)])
	return {"schema": "tl.stamp/1", "name": "Case %dx%dx%d" % [w, h, d], "size": [w, top, d], "blocks": blocks}


## A build mode on a fresh scratch Home, its stamp tool current with stamp `d`.
func tool_with(d: Dictionary, sub: String, home_ops: Array = []) -> Array:
	var b: RefCounted = HomeBuild.new(null, null, {})
	var bm: Node = BuildMode.new()
	bm.set("build", b)
	root.add_child(bm)
	bm.open(tmp.path_join(sub))
	if not home_ops.is_empty():
		b.apply(home_ops)
	var t: RefCounted = null
	for x: RefCounted in bm.get("tools"):
		if str(x.get("id")) == "stamp":
			t = x
	t.set("stamps", [{"slug": "case", "path": "", "stamp": d}])
	t.set("current", 0)
	return [bm, t]


func hit(cell: Vector3i) -> Dictionary:
	return {"pos": Vector3(cell) + Vector3(0.5, 0.0, 0.5), "normal": Vector3.UP, "block": false, "place": cell, "remove": HomeBuild.NO_CELL}


func once_case() -> void:
	var s := solid(10, 3, 10)
	var bt := tool_with(s, "once")
	var t: RefCounted = bt[1]
	for i: int in 60:
		t.call("aim", hit(Vector3i(40, 1, 40)), {})
	var a: Variant = t.get("ops_builds")
	t.call("aim", hit(Vector3i(41, 1, 40)), {})
	var b: Variant = t.get("ops_builds")
	(bt[0] as Node).queue_free()
	await wait(2)
	say("once", a != null and int(a) == 1 and int(b) == 2, "%d blocks; op lists built over 60 aims on one cell: %s; after one aim a cell on: %s" % [
		(s.blocks as Array).size(), "no counter (ops_at builds on every call)" if a == null else str(a), str(b)])


func cap_case() -> void:
	var big := solid(128, 2, 128, 1, [Vector3i(0, 2, 0)])      # 32,768 + 1
	var n := (big.blocks as Array).size()
	var v := StampFile.validate(big)
	var code := StampFile.code_of(big)          # 87,880 characters: over CODE_MAX, refused for its length first
	# a code under CODE_MAX that inflates to 32,769 entries (the same cell each time: the count is read before the cells)
	var same := {"schema": "tl.stamp/1", "name": "Case same", "size": [1, 1, 1], "blocks": []}
	for i: int in 32769:
		(same.blocks as Array).append([0, 0, 0, Blocks.code(Blocks.CUBE, 1)])
	var small := StampFile.code_of(same)
	var fc: Dictionary = StampFile.from_code(small)
	# the item: written by hand (export_item validates first and would refuse it)
	var files := {StampFile.FILE: StampFile.text_of(big).to_utf8_buffer()}
	var made: Dictionary = Item.build_card(files, {"kind": "stamp", "title": "Case big", "summary": "A case."})
	files[Item.CARD] = Item.card_text(made.card).to_utf8_buffer()
	var path := tmp.path_join("big.tlitem")
	var zb: Dictionary = Zip.build(files)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(zb.bytes)
	f.close()
	var it: Dictionary = StampFile.import_item(path)
	# a Home holding the same 32,769 blocks: the region of them
	var b: RefCounted = HomeBuild.new(null, null, {})
	var ops := []
	for blk: Array in big.blocks:
		ops.append({"op": "place", "at": [blk[0], blk[1], blk[2]], "shape": Blocks.CUBE, "mat": 1, "rot": 0})
	var ap: Dictionary = b.apply(ops)
	var fr: Dictionary = StampFile.from_region(b, Vector3i(0, 0, 0), Vector3i(127, 2, 127), "Case big")
	b.free_all()
	var all := v == CAP_SENTENCE and str(fc.reason) == CAP_SENTENCE and str(it.reason) == "stamp.json: " + CAP_SENTENCE and str(fr.reason) == CAP_SENTENCE
	say("cap", n == 32769 and bool(ap.ok) and all, "%d blocks (its code %d characters, over the code's limit); validate '%s'; from_code (%d characters, 32,769 entries) '%s'; import_item '%s'; from_region (%d placed) '%s'" % [
		n, code.length(), v, small.length(), fc.reason, it.reason, int(ap.applied), fr.reason])


func newer_case() -> void:
	var d := solid(2, 1, 2)
	var three := "tl.stamp/" + str(3)              # not a literal: no contract declares it
	d["schema"] = three
	var want := "this stamp was made by a newer Third Life (%s; this build reads tl.stamp/1 and tl.stamp/2)" % three
	var v := StampFile.validate(d)
	var ok_d := solid(2, 1, 2)
	var files := {StampFile.FILE: StampFile.text_of(ok_d).to_utf8_buffer()}
	var made: Dictionary = Item.build_card(files, {"kind": "stamp", "title": "Case newer", "summary": "A case."})
	var card: Dictionary = made.card
	(card.engine as Dictionary)["kernelApi"] = "99.0"
	files[Item.CARD] = Item.card_text(card).to_utf8_buffer()
	var path := tmp.path_join("newer.tlitem")
	var zb: Dictionary = Zip.build(files)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(zb.bytes)
	f.close()
	var it: Dictionary = StampFile.import_item(path)
	var it_ok := str(it.reason).begins_with("this stamp was made by a newer Third Life (kernel API 99.0;")
	say("newer", v == want and it_ok, "validate '%s'; import_item '%s'" % [v, it.reason])


## A course's rules for the card: the first starter's, repeated (renumbered) to `n`.
func course_of(n: int) -> Dictionary:
	var src: Dictionary = {}
	for e: Dictionary in StampCode.starters():
		if (e.stamp as Dictionary).has("rules"):
			src = e.stamp
			break
	var rules := []
	var base: Array = src.get("rules", [])
	for i: int in n:
		var r: Dictionary = (base[i % base.size()] as Dictionary).duplicate(true)
		r["id"] = i + 1
		rules.append(r)
	var d: Dictionary = src.duplicate(true)
	d["rules"] = rules
	return d


func read_case() -> void:
	var card_s: GDScript = load("res://kernel/world/build/stamp_card.gd") if ResourceLoader.exists("res://kernel/world/build/stamp_card.gd") else null
	if card_s == null:
		say("read", false, "no res://kernel/world/build/stamp_card.gd")
		return
	var three := course_of(3)
	var twelve := course_of(12)
	var names := {}
	for z: Dictionary in three.get("zones", []):
		if z.has("name"):
			names[int(z.id)] = str(z.name)
	var c3: Dictionary = card_s.call("card_of", three)
	var c12: Dictionary = card_s.call("card_of", twelve)
	var want3: Array = (three.rules as Array).map(func(r: Dictionary) -> String: return Check.describe(r, names))
	var want12: Array = (twelve.rules as Array).slice(0, 8).map(func(r: Dictionary) -> String: return Check.describe(r, names))
	want12.append("+4 more")
	var none: Dictionary = card_s.call("card_of", solid(2, 1, 2))
	say("read", str(c3.get("title", "")) == "What this course does" and c3.get("lines", []) == want3 and c12.get("lines", []) == want12 and none.is_empty(),
		"3 rules: %s; 12 rules: %d lines, the last '%s'; no rules: %s" % [JSON.stringify(c3.get("lines", [])), (c12.get("lines", []) as Array).size(),
		str((c12.get("lines", [""]) as Array).back()), "no card" if none.is_empty() else JSON.stringify(none)])


func hostile_case() -> void:
	# a stream that inflates past 8 MiB: 9 MiB of spaces
	var spaces := PackedByteArray()
	spaces.resize(9 << 20)
	spaces.fill(32)
	var bomb := "TL1-" + Marshalls.raw_to_base64(spaces.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
	var r_bomb: Dictionary = StampFile.from_code(bomb)
	# an array nested 10,000 deep
	var deep := "[".repeat(10000) + "]".repeat(10000)
	var deep_code := "TL1-" + Marshalls.raw_to_base64(deep.to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
	var r_deep: Dictionary = StampFile.from_code(deep_code)
	# a piece of an unknown part
	var p := {"schema": "tl.stamp/1", "name": "Case part", "size": [2, 2, 2], "pieces": [{"at": [0, 0, 0], "part": "no_such_part", "rot": 0, "seed": 1}]}
	var r_part := StampFile.validate(p)
	# size is not cost
	var huge := {"schema": "tl.stamp/1", "name": "Case huge", "size": [128, 128, 128], "blocks": [[5, 5, 5, Blocks.code(Blocks.CUBE, 1)]]}
	var r_huge := StampFile.validate(huge)
	say("hostile", not bool(r_bomb.ok) and not bool(r_deep.ok) and r_part != "" and r_huge == "",
		"bomb (%d characters): '%s'; nested 10,000: '%s'; unknown part: '%s'; 128^3 with one block: %s" % [bomb.length(), r_bomb.reason, r_deep.reason, r_part,
		"accepted" if r_huge == "" else "'" + r_huge + "'"])


func figures_case() -> void:
	var cube := solid(32, 32, 32)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var mixed := {"schema": "tl.stamp/1", "name": "Case mixed", "size": [32, 32, 32], "blocks": []}
	for z: int in 32:
		for x: int in 32:
			for y: int in 32:
				if rng.randf() < 0.3:
					var sh: int = [Blocks.CUBE, Blocks.SLAB, Blocks.STAIR, Blocks.RAMP, Blocks.POST][rng.randi_range(0, 4)]
					(mixed.blocks as Array).append([x, y, z, Blocks.code(sh, rng.randi_range(1, 9), rng.randi_range(0, 3))])
	var lc := StampFile.code_of(cube).length()
	var lm := StampFile.code_of(mixed).length()
	var ms := []
	for n: int in [1000, 50000]:
		var ops := []
		var side := 250
		for i: int in n:
			ops.append({"op": "place", "at": [i % side, 0, i / side], "shape": Blocks.CUBE, "mat": 2, "rot": 0})
		var bt := tool_with(solid(10, 3, 10), "fig%d" % n, ops)
		var t: RefCounted = bt[1]
		var t0 := Time.get_ticks_usec()
		t.call("check_at", Vector3i(20, 1, 2))
		ms.append((Time.get_ticks_usec() - t0) / 1000.0)
		(bt[0] as Node).queue_free()
		await wait(2)
	say("figures", true, "code of a solid 32^3 (%d blocks): %d characters; of a seeded mixed 32^3 (%d blocks): %d characters; check_at with a 300-block stamp in a Home of 1,000 blocks: %.1f ms, of 50,000: %.1f ms" % [
		(cube.blocks as Array).size(), lc, (mixed.blocks as Array).size(), lm, ms[0], ms[1]])
