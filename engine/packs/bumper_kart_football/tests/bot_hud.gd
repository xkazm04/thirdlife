extends "support/pilot.gd"
## The broadcast HUD as a match meets it (7 Dec, kernel 1.41 kit): a one-minute round through a regular hand at pro,
## to the final whistle. Every frame, read back from the kit (TLHud.broadcast_rects / broadcast_state), at 1280x720 and
## 1920x1080: no two of the kit's boxes overlap (bar, tab, strip, status rows, banner); a centre banner only while play
## is stopped (countdown, goal, the end), never while the ball is live; the key strip starts with "drive"; the bar
## carries both sides. Counted: frames checked, banners seen.

const SIZES: Array = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var hudn = null
var bad: Array = []
var checked: int = 0
var seen: Dictionary = {}


func _init() -> void:
	rung = "pro"
	hand_profile = "regular"


func _hooks() -> void:
	super._hooks()
	ctx.input.tap(&"t_minute")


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
	if s["phase"] == "live" and str(b["banner_place"]) == "centre":
		_fail("a centre banner '%s' while the ball is live" % str(b["banner"]))
	var strip: Array = b["strip"]
	if strip.is_empty() or str((strip[0] as Array)[1]) != "drive":
		_fail("the key strip does not start with drive: %s" % str(strip))
	if not ((b["score"] as Dictionary).has("red") and (b["score"] as Dictionary).has("mint")):
		_fail("the bar lacks a side: %s" % str(b["score"]))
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
	r["ok"] = r["ok"] and over and bad.is_empty() and checked > 3000 and seen.has("GO!")
	r["hud"] = {"frames_checked": checked, "banners_seen": seen.keys(), "faults": bad}
	r["summary"] = "%s; HUD: %d frames at 2 sizes, faults %d, banners %s" % [r["summary"], checked, bad.size(), ", ".join(PackedStringArray(seen.keys()))]
	return r
