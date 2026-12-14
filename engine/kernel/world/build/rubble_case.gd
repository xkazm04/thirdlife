extends SceneTree
## Toybox B4 (14 Dec 2026): the headless case of selftest 808 (engine/tools/selftest.d/808-home-rubble.sh): knock it down,
## put it back (loose/rubble.gd in the loose pool; the effect `loosen` in rules_check.gd and rules_run.gd) in the toybox
## fixture. Prints `HOME rubble.<case> ok|fail <detail>`, `HOME rubble ok` (or fail) and `HOME DONE`. Frames, not wall clock.
##   fall    a ball kicked into a 3 x 3 x 5 stone tower's zone (`enter by: toy` -> `loosen`) brings it down: 45 bodies,
##           most of them off their cells, all asleep at the end, stone knocks heard, never more than 64 awake
##   back    R puts every block back: no rubble body, no mask, the section meshes' hashes and the build's content hash
##           as before the fall
##   same    the fall again in a fresh world: as many frames after he set off, every block at the same place to the bit
##   check   rules_check.gd takes `loosen` with a zone and refuses it without one

const Fixture := preload("res://kernel/world/build/toybox_fixture.gd")
const Check := preload("res://kernel/world/build/rules_check.gd")

var ok_all := true
var _r := [false]


func _initialize() -> void:
	call_deferred("run")


func say(n: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME rubble.%s %s %s" % [n, "ok" if ok else "fail", detail])


func _wait(n: int) -> void:
	for i: int in n:
		await physics_frame


func run() -> void:
	TLStyle.set_headless(false)
	check()
	var a: Dictionary = await fall(true)
	var b: Dictionary = await fall(false)
	say("same", int(a.get("at", -1)) > 0 and a.get("at") == b.get("at") and str(a.get("where")) == str(b.get("where")),
		"loosened %s and %s frames after he set off; the rubble's places %s" % [a.get("at"), b.get("at"), "equal" if str(a.get("where")) == str(b.get("where")) else "differ"])
	print("HOME rubble %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func check() -> void:
	var good := {"op": "rule", "id": 1, "when": {"on": "enter", "zone": 1, "by": "toy"}, "do": [{"do": "loosen", "zone": 1}]}
	var bad := {"op": "rule", "id": 1, "when": {"on": "enter", "zone": 1, "by": "toy"}, "do": [{"do": "loosen"}]}
	var w1 := Check.malformed(good)
	var w2 := Check.malformed(bad)
	say("check", w1 == "" and w2 != "", "with a zone: %s; without: %s" % ["taken" if w1 == "" else w1, w2])


static func hash_of(b: RefCounted) -> String:
	var h := ""
	for l: RefCounted in b.get("layers"):
		h += str(l.call("content_hash"))
	return h.sha256_text()


static func mesh_hashes(b: RefCounted) -> String:
	var m: RefCounted = (b.call("layer", "blocks") as RefCounted).get("mesh")
	var hs: Dictionary = m.get("hashes")
	var keys: Array = hs.keys()
	keys.sort()
	var out := ""
	for k: Vector2i in keys:
		out += "%s:%s;" % [str(k), hs[k]]
	return out


func fall(first: bool) -> Dictionary:
	var f: RefCounted = Fixture.new(self)
	f.call("make", root, "", Vector3(0.5, 0, 12))          # in line with the ball's centre: a straight kick
	var b: RefCounted = f.get("b")
	var r: Dictionary = b.call("apply", Fixture.flat([
		Fixture.fill(Vector3i(-1, 0, -6), Vector3i(1, 4, -4)),
		{"op": "put", "at": [0, 0, 6], "part": "ball", "rot": 0, "seed": 1, "params": {"radius": 0.25}},
		{"op": "zone", "id": 1, "box": [[-2, 0, -7], [2, 4, -3]], "look": "none", "name": "Tower"},
		{"op": "rule", "id": 1, "when": {"on": "enter", "zone": 1, "by": "toy"}, "do": [{"do": "loosen", "zone": 1}]}]))
	await f.call("frames", 6)
	var bm: Node = f.get("bm")
	var lp: RefCounted = (bm.get("toybox") as RefCounted).get("loose")
	var hash0 := hash_of(b)
	var mesh0 := mesh_hashes(b)
	var voice: Node = f.get("voice")
	var stone0: int = voice.call("count", "hit_stone", "played")
	var at := -1
	var awake_most := 0
	for i: int in 600:
		await f.call("frame", Vector3(0, 0, -5.0) if i < 70 else Vector3.ZERO)
		if at < 0 and not (lp.get("rubble") as Dictionary).is_empty():
			at = i + 1                                      # frames since he set off (a fresh world's counter may start a frame apart)
		awake_most = maxi(awake_most, int(lp.get("awake")))
	var rub: Dictionary = lp.get("rubble")
	var off := 0
	var awake := 0
	var where := []
	var keys: Array = rub.keys()
	keys.sort()
	for k: String in keys:
		var t: Dictionary = rub[k]
		var xf: Transform3D = PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_TRANSFORM)
		if xf.origin.distance_to((t.home as Transform3D).origin) > 0.5:
			off += 1
		if not bool(PhysicsServer3D.body_get_state(t.body, PhysicsServer3D.BODY_STATE_SLEEPING)):
			awake += 1
		where.append(xf.origin)
	var stones: int = int(voice.call("count", "hit_stone", "played")) - stone0
	var out := {"at": at, "where": where}
	if first:
		say("fall", bool(r.ok) and at > 0 and keys.size() == 45 and off >= 10 and awake == 0 and awake_most <= 64 and stones >= 3,
			"ops %s %s; the ball loosened the tower %d frames after he set off: %d bodies, %d off their cells, %d awake at the end (at most %d), %d stone knocks" % [
			r.ok, r.get("reason", ""), at, keys.size(), off, awake, awake_most, stones])
		lp.set("reset_at", func() -> bool: return _r[0])
		_r[0] = true
		await f.call("frame")
		_r[0] = false
		await f.call("frames", 6)
		var masks: Dictionary = (b.call("layer", "blocks") as RefCounted).get("masks")
		var hash1 := hash_of(b)
		var mesh1 := mesh_hashes(b)
		say("back", (lp.get("rubble") as Dictionary).is_empty() and masks.is_empty() and hash0 == hash1 and mesh0 == mesh1 and mesh0 != "",
			"after R: %d rubble bodies, %d masks; content hash %s; section meshes %s (%d sections)" % [(lp.get("rubble") as Dictionary).size(),
			masks.size(), "equal" if hash0 == hash1 else "moved", "equal" if mesh0 == mesh1 else "differ", mesh0.count(";")])
	f.call("free_all")
	await _wait(3)
	return out
