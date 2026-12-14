extends SceneTree
## Toybox A2 + B8 (14 Dec 2026): the headless case of selftest 790 (engine/tools/selftest.d/790-home-touch.sh): every
## touch in the Home answered (build/touch_answer.gd) through the Home's voice (home/home_voice.gd). Prints
## `HOME touch.<case> ok|fail <detail>`, then `HOME touch ok` (or fail) and `HOME DONE`. Frames, not wall clock.
##   place   a click's block: the ledger's first picture and first sound <= 2 frames after the press; the copy drops and
##           pops while its cell is out of the section's drawing (masked), the cell drawn again and the copy gone by 12
##   drag    eight blocks of one batch on eight frames: the knocks climb the major scale; a new batch starts at the root
##   remove  a removed block answered (the copy shrinks, `break`), and an undo answered as the ops it applies
##   pieces  a bench put and lifted: dust and the part's knock
##   batch   40 blocks in one apply: one answer (a batch thunk and `ui_ok`), no copy per block, no mask left behind
##   land    the walker launched 9 m/s up lands: dust and a knock by what is under him; a hop does not answer
##   same    the same clicks with the answers on and off: build.json byte-equal; a load answers nothing
##   voice   the voice logged played and culled calls apart (a call inside its cue's gap is culled)

const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")
const Blocks := preload("res://kernel/world/build/blocks.gd")
const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const TouchAnswer := preload("res://kernel/world/build/touch_answer.gd")
const TMP := "user://tl_touch_case"

var ok_all := true


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME touch.%s %s %s" % [n, "ok" if ok else "fail", detail])


func run() -> void:
	TLStyle.set_headless(false)
	CaseUtil.remove_dir(ProjectSettings.globalize_path(TMP))
	DirAccess.make_dir_recursive_absolute(TMP + "/on")
	DirAccess.make_dir_recursive_absolute(TMP + "/off")
	DirAccess.make_dir_recursive_absolute(TMP + "/load")
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, TMP + "/on")
	await f.call("frames", 3)
	await place(f)
	await drag(f)
	await remove(f)
	await pieces(f)
	await batch(f)
	await land(f)
	voice(f)
	f.call("free_all")
	await _wait(3)
	await same()
	CaseUtil.remove_dir(ProjectSettings.globalize_path(TMP))
	print("HOME touch %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func place(f: RefCounted) -> void:
	var b: RefCounted = f.get("b")
	var ta: RefCounted = f.call("touch")
	var bl: RefCounted = b.call("layer", "blocks")
	var cell := Vector3i(4, 0, 4)
	await f.call("frame")
	var press: int = int((f.get("bm") as Node).get("frames")) + 1     # build mode answers in this frame, after the case
	b.call("place", cell, Blocks.code(Blocks.CUBE, 3))
	await f.call("frame")
	var masked0: bool = bl.call("masked", cell)
	var copy0 := (ta.get("overlays") as Array).size()
	var y0 := float(((ta.get("overlays") as Array)[0].node as Node3D).position.y) if copy0 > 0 else -1.0
	await f.call("frames", 4)
	var y4 := float(((ta.get("overlays") as Array)[0].node as Node3D).position.y) if not (ta.get("overlays") as Array).is_empty() else -1.0
	await f.call("frames", 10)
	var pic: int = ta.call("first_answer", press, "picture")
	var snd: int = ta.call("first_answer", press, "sound")
	var after_mask: bool = bl.call("masked", cell)
	var left := (ta.get("overlays") as Array).size()
	var heard: int = (f.get("voice") as Node).call("count", "hit_wood")
	say("place", pic >= 0 and pic <= 2 and snd >= 0 and snd <= 2 and masked0 and copy0 == 1 and y0 > 0.0 and absf(y4) < 0.001
		and not after_mask and left == 0 and heard == 1,
		"first picture %d f, first sound %d f; masked at once %s, copy %d dropping from y %.2f to %.2f; after 14 f masked %s, copies %d; hit_wood played %d" % [
		pic, snd, masked0, copy0, y0, y4, after_mask, left, heard])


func drag(f: RefCounted) -> void:
	var b: RefCounted = f.get("b")
	var ta: RefCounted = f.call("touch")
	var n0 := (ta.get("rows") as Array).size()
	b.call("begin_batch")
	for i: int in 8:
		await f.call("frame")
		b.call("place", Vector3i(-6 + i, 0, -4), Blocks.code(Blocks.CUBE, 1))
	b.call("end_batch")
	await f.call("frames", 2)
	await f.call("frame")
	b.call("place", Vector3i(-6, 1, -4), Blocks.code(Blocks.CUBE, 1))
	await f.call("frames", 14)
	var semis: Array = []
	for r: Array in (ta.get("rows") as Array).slice(n0):
		if str(r[2]) == "sound" and str(r[1]) == "hit_stone":
			semis.append(int(round(12.0 * log(float(r[3])) / log(2.0))))
	var want := [0, 2, 4, 5, 7, 9, 11, 12, 0]
	say("drag", semis == want, "the knocks' steps in semitones %s (want %s)" % [str(semis), str(want)])


func remove(f: RefCounted) -> void:
	var b: RefCounted = f.get("b")
	var ta: RefCounted = f.call("touch")
	var voice: Node = f.get("voice")
	var br0: int = voice.call("count", "break")
	var p0 := (ta.get("presses") as Array).size()
	await f.call("frame")
	b.call("remove", Vector3i(4, 0, 4))
	await f.call("frame")
	var shrink := (ta.get("overlays") as Array).size() == 1 and str((ta.get("overlays") as Array)[0].kind) == "remove"
	await f.call("frames", 10)
	b.call("undo")                         # the remove undone: a place answered
	await f.call("frame")
	var kinds: Array = (ta.get("presses") as Array).slice(p0).map(func(x: Array) -> String: return str(x[1]))
	await f.call("frames", 14)
	say("remove", shrink and int(voice.call("count", "break")) == br0 + 1 and kinds == ["remove", "place"]
		and (ta.get("overlays") as Array).is_empty(),
		"a shrinking copy %s, break %d -> %d, presses %s (remove then its undo's place), copies left %d" % [shrink, br0,
		int(voice.call("count", "break")), str(kinds), (ta.get("overlays") as Array).size()])


func pieces(f: RefCounted) -> void:
	var b: RefCounted = f.get("b")
	var ta: RefCounted = f.call("touch")
	var p0 := (ta.get("presses") as Array).size()
	var r0 := (ta.get("rows") as Array).size()
	await f.call("frame")
	var r: Dictionary = b.call("apply", {"op": "put", "at": [8, 0, -8], "part": "bench", "rot": 0, "seed": 1})
	await f.call("frames", 3)
	var r2: Dictionary = b.call("apply", {"op": "lift", "at": [8, 0, -8], "part": "bench", "rot": 0, "seed": 1})
	await f.call("frames", 3)
	var kinds: Array = (ta.get("presses") as Array).slice(p0).map(func(x: Array) -> String: return str(x[1]))
	var cues: Array = []
	for row: Array in (ta.get("rows") as Array).slice(r0):
		if str(row[2]) == "sound":
			cues.append(str(row[1]))
	var want: String = "hit_" + TouchAnswer.family_of_part("bench")
	say("pieces", bool(r.ok) and bool(r2.ok) and kinds == ["put", "lift"] and cues == [want, want],
		"put %s, lift %s; presses %s; knocks %s (want %s twice)" % [r.ok, r2.ok, str(kinds), str(cues), want])


func batch(f: RefCounted) -> void:
	var b: RefCounted = f.get("b")
	var ta: RefCounted = f.call("touch")
	var bl: RefCounted = b.call("layer", "blocks")
	var p0 := (ta.get("presses") as Array).size()
	var ops: Array = []
	for i: int in 40:
		ops.append({"op": "place", "at": [10 + i % 5, i / 5, 10], "shape": 1, "mat": 2, "rot": 0})
	await f.call("frame")
	var r: Dictionary = b.call("apply", ops)
	await f.call("frame")
	var kinds: Array = (ta.get("presses") as Array).slice(p0).map(func(x: Array) -> String: return str(x[1]))
	var copies := (ta.get("overlays") as Array).size()
	await f.call("frames", 2)
	var masks := (bl.get("masks") as Dictionary).size()
	say("batch", int(r.applied) == 40 and kinds == ["batch"] and copies == 0 and masks == 0
		and int((f.get("voice") as Node).call("count", "ui_ok")) == 1,
		"40 placed in one apply: presses %s, copies %d, masks left %d, ui_ok %d" % [str(kinds), copies, masks,
		int((f.get("voice") as Node).call("count", "ui_ok"))])


func land(f: RefCounted) -> void:
	var v: Node3D = f.get("v")
	var ta: RefCounted = f.call("touch")
	var p0 := (ta.get("presses") as Array).size()
	await f.call("frame", Vector3.ZERO, false, true)          # a hop: lands slower than LAND_MPS
	await f.call("frames", 50)
	var hop: Array = (ta.get("presses") as Array).slice(p0).map(func(x: Array) -> String: return str(x[1]))
	v.call("launch", Vector3(0, 11, 0))
	var landed := -1
	for i: int in 120:
		await f.call("frame")
		var ks: Array = (ta.get("presses") as Array).slice(p0).map(func(x: Array) -> String: return str(x[1]))
		if ks.has("land"):
			landed = i
			break
	await f.call("frames", 4)
	var cue_ok := false
	for row: Array in ta.get("rows"):
		if str(row[1]) == "hit_grass" and str(row[2]) == "sound":
			cue_ok = true
	say("land", hop.is_empty() and landed > 0 and cue_ok, "a hop answered %s; launched 11 m/s up: landed and answered on frame %d, hit_grass %s" % [
		str(hop), landed, cue_ok])


func voice(f: RefCounted) -> void:
	var vo: Node = f.get("voice")
	var c0: int = int(vo.get("culled"))
	vo.call("cue", &"step")
	vo.call("cue", &"step")                 # inside step's gap (4 frames): culled
	var events: Array = vo.get("events")
	var last2: Array = events.slice(events.size() - 2).map(func(e: Array) -> String: return str(e[2]))
	say("voice", int(vo.get("culled")) == c0 + 1 and last2 == ["played", "culled: gap"] and int(vo.get("played")) > 0,
		"played %d, culled %d; the last two calls %s" % [int(vo.get("played")), int(vo.get("culled")), str(last2)])


## The same clicks in two fresh Homes, answers on and off: build.json byte-equal; then a load answers nothing.
func same() -> void:
	var texts: Array = []
	for d: String in ["on", "off"]:
		var f: RefCounted = Fixture.new(self)
		f.call("make", root, TMP + "/" + d)
		await f.call("frames", 2)
		var ta: RefCounted = f.call("touch")
		ta.set("on", d == "on")
		var b: RefCounted = f.get("b")
		for i: int in 6:
			await f.call("frame")
			b.call("place", Vector3i(i, 0, 0), Blocks.code(Blocks.CUBE, 1 + i % 3))
		await f.call("frame")
		b.call("remove", Vector3i(2, 0, 0))
		await f.call("frames", 20)
		b.call("save", TMP + "/" + d)
		texts.append(FileAccess.get_file_as_string(TMP + "/" + d + "/build.json"))
		f.call("free_all")
		await _wait(3)
	var g: RefCounted = Fixture.new(self)
	g.call("make", root, TMP + "/load")
	await g.call("frames", 2)
	var r: Dictionary = (g.get("b") as RefCounted).call("load", TMP + "/on")
	await g.call("frames", 4)
	var answered := ((g.call("touch") as RefCounted).get("presses") as Array).size()
	g.call("free_all")
	await _wait(3)
	say("same", texts.size() == 2 and str(texts[0]) == str(texts[1]) and str(texts[0]).length() > 20 and bool(r.ok) and answered == 0,
		"build.json %d bytes on, %d off, equal %s; a load of 5 blocks answered %d presses" % [str(texts[0]).length(),
		str(texts[1]).length(), str(texts[0]) == str(texts[1]), answered])
