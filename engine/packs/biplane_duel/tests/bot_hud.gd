extends "support/hand_pilot.gd"
## The broadcast HUD as a match meets it (7 Dec, kernel 1.41 kit): one whole match (best of three) at the pro level
## through the regular hand. Every frame, read back from the kit (TLHud.broadcast_rects / broadcast_state), at 1280x720
## and 1920x1080: no two of the kit's boxes overlap (bar, tab, strip, status rows, banner); a centre banner only while
## play is stopped (intro, round over, match over), never in the fight; the strip starts with steering (with "fly again"
## once the match is over) and the pause card keeps all 7 keys (kit 1.42); the bar's scores
## are the match's; both status rows (ENERGY, KM/H) are up. Counted: frames checked, banners seen.

const SIZES: Array = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var hudn = null
var bad: Array = []
var checked: int = 0
var seen: Dictionary = {}


func _init() -> void:
	level = 1
	hand_profile = "regular"


func _fail(what: String) -> void:
	if bad.size() < 12:
		bad.append("f%d %s" % [ctx.frame, what])


func _bot_tick(frame: int) -> void:
	super._bot_tick(frame)
	if hudn == null:
		for h in ctx.huds:
			if is_instance_valid(h) and h.has_method("broadcast_state"):
				hudn = h
	var s: Dictionary = ctx.pack_state()
	if s.is_empty() or hudn == null or not started or frame <= 2:
		return
	checked += 1
	var b: Dictionary = hudn.broadcast_state()
	if str(b["banner"]) != "":
		seen[str(b["banner"])] = true
	if str(s["phase"]) == "fight" and str(b["banner_place"]) == "centre":
		_fail("a centre banner '%s' in the fight" % str(b["banner"]))
	var strip: Array = b["strip"]
	var first: String = "fly again" if str(s["phase"]) == "match_over" else "steer"   # 1.42: the strip holds the keys of now
	if strip.is_empty() or not str((strip[0] as Array)[1]).begins_with(first):
		_fail("the key strip does not start with '%s': %s" % [first, str(strip)])
	if hudn.controls().size() != 7:
		_fail("the pause card lists %d keys, not all 7" % hudn.controls().size())
	var sc: Dictionary = b["score"]
	if int(sc.get("you", -1)) != int(s["score"]["you"]) or int(sc.get("rival", -1)) != int(s["score"]["rival"]):
		_fail("the bar reads %s, the match %s" % [str(sc), str(s["score"])])
	if not ((b["status"] as Array).has("energy") and (b["status"] as Array).has("speed")):
		_fail("status rows %s" % str(b["status"]))
	for at: Vector2i in SIZES:
		var r: Dictionary = hudn.broadcast_rects(at)
		var boxes: Array = []
		for k: String in ["bar", "tab", "strip", "banner"]:
			if r.has(k):
				boxes.append([k, r[k]])
		for i: int in (r.get("status", []) as Array).size():
			boxes.append(["status%d" % i, r["status"][i]])
		for i: int in boxes.size():
			for j: int in range(i + 1, boxes.size()):
				if (boxes[i][1] as Rect2).intersects(boxes[j][1] as Rect2):
					_fail("%s overlaps %s at %dx%d" % [boxes[i][0], boxes[j][0], at.x, at.y])


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	r["ok"] = bool(r["ok"]) and bad.is_empty() and checked > 1000 and seen.has("ROUND 1")
	r["hud"] = {"frames_checked": checked, "banners_seen": seen.keys(), "faults": bad}
	r["summary"] = "%s; HUD: %d frames at 2 sizes, faults %d, banners %s" % [str(r.get("summary", "")), checked, bad.size(), ", ".join(PackedStringArray(seen.keys()))]
	return r
