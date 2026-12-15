extends SceneTree
## Toybox A8 (14 Dec 2026): the headless case of selftest 792 (engine/tools/selftest.d/792-home-reveal.sh): the command
## tool's ghost assembles when the model's answer arrives (build/ghost_reveal.gd), in the toybox fixture (a floor, the
## Home's build, build mode on, a dry door: the case writes the answer the Foreman would). Prints
## `HOME reveal.<case> ok|fail <detail>`, then `HOME reveal ok` (or fail) and `HOME DONE`. Frames, not wall clock.
##   order   the pure part: 30 rows make 12 courses ending on the top row, three cells of one row make one course; the
##           plan puts the first course on frame 0, the last on 70, the pieces on 76, zones and plants on 84
##   grows   a 6-row tower and a crate: on the frame it is shown the first course is drawn and the crate hidden; half way
##           some courses more; by frame 90 every course, the crate shown, the triangles those of the whole ghost drawn
##           at once; one tick asked of the Home's voice per course
##   enter   Enter on reveal frame 1, on frame 10 (a key press) and after the end: the same content hash each time
##   big     a 4,000-op answer (20 x 20 x 10 blocks): ten courses, all shown by frame 90
##   esc     Esc on reveal frame 30: build.json and edits.jsonl byte-equal to before the answer, nothing drawn

const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")
const GhostReveal := preload("res://kernel/world/build/ghost_reveal.gd")
const PreviewMesh := preload("res://kernel/world/build/preview_mesh.gd")
const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const Door := preload("res://ui/foreman_door.gd")
const TMP := "user://tl_reveal_case"

var ok_all := true
var f: RefCounted
var b: RefCounted
var bm: Node
var t: RefCounted                       # the command tool
var _n := 0


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME reveal.%s %s %s" % [n, "ok" if ok else "fail", detail])


func run() -> void:
	TLStyle.set_headless(false)
	CaseUtil.remove_dir(ProjectSettings.globalize_path(TMP))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP))
	order()
	f = Fixture.new(self)
	f.call("make", root, TMP, Vector3(0, 0, 20))
	b = f.get("b")
	bm = f.get("bm")
	for x: RefCounted in bm.get("tools"):
		if x.get("id") == "command":
			t = x
	var door: RefCounted = Door.new()
	door.setup(ProjectSettings.globalize_path(TMP.path_join("llm")), {"dry": true, "flags": {"world_edit": ["--adapter", "fake"]}})
	t.set("door", door)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.position = Vector3(0, 12, 30)
	bm.set("cam", cam)
	b.call("save", TMP)
	await f.call("frames", 3)
	bm.call("enter")
	await f.call("frames", 2)
	await grows()
	await enter()
	await big()
	await esc()
	f.call("free_all")
	cam.free()
	await _wait(3)
	CaseUtil.remove_dir(ProjectSettings.globalize_path(TMP))
	print("HOME reveal %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func order() -> void:
	var rows := []
	for y: int in 30:
		rows.append(29 - y)
	var c30: Array = GhostReveal.courses(rows)
	var c1: Array = GhostReveal.courses([3, 3, 3])
	var p: Array = GhostReveal.plan(12, ["pieces", "land", "plants"])
	var frames: Array = p.map(func(s: Array) -> int: return int(s[0]))
	var ok: bool = c30.size() == 12 and int(c30[-1]) == 29 and int(c30[0]) >= 2 and c1 == [3] and \
		p[0] == [0, "course", 0] and p[1] == [0, "layer", 1] and p[12] == [70, "course", 11] and p[13] == [76, "layer", 0] and \
		p[14] == [84, "layer", 2] and GhostReveal.plan(1, []) == [[0, "course", 0]]
	say("order", ok, "30 rows -> tops %s; one row -> %s; plan frames %s" % [str(c30), str(c1), str(frames)])


# ------------------------------------------------------------------ the flow
func tower(w: int, d: int, h: int, at := Vector3i(-2, 0, -2)) -> Array:
	var ops := []
	for y: int in h:
		for z: int in d:
			for x: int in w:
				ops.append({"op": "place", "at": [at.x + x, at.y + y, at.z + z], "shape": 1, "mat": 1 + (y % 3), "rot": 0})
	return ops


## Asks at the origin and writes `ops` as the answer; waits until the ghost is shown. Returns the frame it was shown on.
func ghost(ops: Array) -> int:
	_n += 1
	var why: String = t.call("send", "case ask %d" % _n, Vector3i(0, 0, 0), 0)
	if why != "":
		push_warning("[reveal case] not sent: " + why)
		return -1
	var p: Dictionary = (t.get("pending") as Array)[-1]
	var fa := FileAccess.open(str(p.out), FileAccess.WRITE)
	fa.store_string(JSON.stringify({"schema": "tl.world-edit/1", "ops": ops, "note": "case answer %d" % _n, "model": "fake-model",
		"durationMs": 10}) + "\n")
	fa.close()
	for i: int in 40:
		await f.call("frame")
		if not (t.get("shown") as Dictionary).is_empty():
			return int(t.get("frame"))
	return -1


func reveal() -> RefCounted:
	return t.get("reveal")


func hash_now() -> String:
	var h := ""
	for l: RefCounted in b.get("layers"):
		h += str(l.call("content_hash"))
	return h.sha256_text()


func pieces_node() -> Node3D:
	for n: Node in (t.get("layer_ghosts") as Node3D).get_children():
		if str(n.get_meta(&"tl_layer", "")) == "pieces":
			return n
	return null


func grows() -> void:
	var voice: Node = f.get("voice")
	var ops := tower(3, 3, 6)
	ops.append({"op": "put", "at": [4, 0, 0], "part": "crate", "rot": 0, "seed": 5})
	var played0: int = voice.call("count", &"tick", "played") + voice.call("count", &"tick", "culled: gap")
	var at := await ghost(ops)
	var rv := reveal()
	var pv: Node3D = t.get("preview")
	var bench := pieces_node()
	var c0 := int(rv.get("shown_courses")) if rv != null else -1
	var tris0 := int(pv.call("stats").tris)
	var hid0 := bench != null and not bench.visible
	while int(bm.get("frames")) < at + 35:
		await f.call("frame")
	var c35 := int(rv.get("shown_courses"))
	while int(bm.get("frames")) < at + GhostReveal.END:
		await f.call("frame")
	var c90 := int(rv.get("shown_courses"))
	var shown90 := bench != null and bench.visible
	var tris90 := int(pv.call("stats").tris)
	var whole: Node3D = PreviewMesh.new()
	root.add_child(whole)
	var r: Dictionary = (t.get("shown") as Dictionary).get("preview", {})
	var tris_whole: int = whole.call("show_stores", r.store, r.removed)
	whole.call("clear")
	whole.free()
	var asked := int(rv.get("ticks"))
	var logged: int = voice.call("count", &"tick", "played") + voice.call("count", &"tick", "culled: gap") - played0
	t.call("revert")
	await f.call("frames", 2)
	var ok: bool = at >= 0 and c0 == 1 and tris0 > 0 and hid0 and c35 > 1 and c35 < 6 and c90 == 6 and bool(rv.get("done")) and \
		shown90 and tris90 == tris_whole and asked == 6 and logged == 6
	say("grows", ok, "shown on frame %d: course 1 of 6 (%d tris), crate hidden %s; frame 35: %d courses; frame 90: %d, done %s, crate shown %s, %d tris (whole ghost %d); ticks asked %d, logged %d" % [
		at, tris0, hid0, c35, c90, rv.get("done") if rv != null else false, shown90, tris90, tris_whole, asked, logged])


func enter() -> void:
	var h0 := hash_now()
	var hashes := []
	var shown_at := []
	for k: int in [1, 10, 100]:
		var at := await ghost(tower(4, 2, 5, Vector3i(-6, 0, 3)))
		while int(bm.get("frames")) < at + k - (1 if k == 10 else 0):
			await f.call("frame")
		var mid := int(reveal().get("shown_courses"))
		if k == 10:                              # a key press: the tool's own Enter edge (accept on the next frame)
			CaseUtil.key(KEY_ENTER, true)
			await f.call("frame")
			CaseUtil.key(KEY_ENTER, false)
		else:
			t.call("accept")
		await f.call("frames", 2)
		shown_at.append([k, mid, (t.get("shown") as Dictionary).is_empty()])
		hashes.append(hash_now())
		b.call("undo")
		await f.call("frames", 2)
	var back := hash_now() == h0
	var ok: bool = hashes.size() == 3 and hashes[0] == hashes[1] and hashes[1] == hashes[2] and hashes[0] != h0 and back and \
		shown_at.all(func(s: Array) -> bool: return bool(s[2])) and int(shown_at[0][1]) < 5 and int(shown_at[2][1]) == 5
	say("enter", ok, "accepted at reveal frames 1, 10 (Enter key) and 100 with [frame, courses shown, ghost gone] %s: hashes equal %s, %s; undone back %s" % [
		str(shown_at), hashes[0] == hashes[1] and hashes[1] == hashes[2], str(hashes[0]).left(12), back])


func big() -> void:
	var ops := tower(20, 20, 10, Vector3i(-10, 0, -10))
	var at := await ghost(ops)
	var rv := reveal()
	var done_at := -1
	while int(bm.get("frames")) <= at + GhostReveal.END and rv != null:
		if bool(rv.get("done")):
			done_at = int(bm.get("frames")) - at
			break
		await f.call("frame")
	var n := int(rv.get("courses_n")) if rv != null else -1
	var shown := int((t.get("shown") as Dictionary).get("placed", 0))
	t.call("revert")
	await f.call("frames", 2)
	say("big", ops.size() == 4000 and done_at >= 0 and done_at <= GhostReveal.END and n == 10 and shown == 4000,
		"%d ops, %d blocks in the ghost, %d courses, all shown on reveal frame %d (at most %d)" % [ops.size(), shown, n, done_at, GhostReveal.END])


func esc() -> void:
	bm.call("save_now", "case")
	b.call("save", TMP)
	var before := [FileAccess.get_file_as_string(TMP + "/build.json"), FileAccess.get_file_as_string(TMP + "/edits.jsonl")]
	var h0 := hash_now()
	var at := await ghost(tower(3, 3, 8, Vector3i(5, 0, 5)))
	while int(bm.get("frames")) < at + 30:
		await f.call("frame")
	var mid := int(reveal().get("shown_courses"))
	CaseUtil.key(KEY_ESCAPE, true)
	await f.call("frame")
	CaseUtil.key(KEY_ESCAPE, false)
	await f.call("frames", 3)
	bm.call("save_now", "case")
	var after := [FileAccess.get_file_as_string(TMP + "/build.json"), FileAccess.get_file_as_string(TMP + "/edits.jsonl")]
	var pv: Node3D = t.get("preview")
	var ok: bool = mid > 1 and mid < 8 and before == after and str(before[0]).length() > 20 and hash_now() == h0 and \
		(t.get("shown") as Dictionary).is_empty() and not bool(pv.get("shown")) and (t.get("layer_ghosts") as Node3D).get_child_count() == 0 and \
		t.get("reveal") == null and bool(bm.get("active"))
	say("esc", ok, "Esc on reveal frame 30 (%d of 8 courses shown): build.json %d bytes equal %s, edits.jsonl %d bytes equal %s, hash equal %s, ghost gone %s, build mode on %s" % [
		mid, str(after[0]).length(), before[0] == after[0], str(after[1]).length(), before[1] == after[1], hash_now() == h0,
		not bool(pv.get("shown")), bm.get("active")])
