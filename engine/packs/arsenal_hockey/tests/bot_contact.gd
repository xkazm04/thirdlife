extends "support/player_s3.gd"   # step 4 (30 Nov): the step-3 hand, frozen: the step-4 player re-dealt this match to 3-4 knockdowns (the floor is 5); the contact timelines are the core's, not the player's
## Stair step 3, contact (G-arsenal, 29-30 Nov 2026): a match at pro (the hand-limited player, a sharp hand, through the
## keys; the nine others thirdjam's brain) for CONTACT_FRAMES frames, and every hit on the ice, by anyone, written down as
## a frame timeline: the attacker's wind-up (from the first frame his check or lift wind-up runs), the contact (the core's
## check or lift event), the victim's reaction (knockdown or stumble event), the figure going down (its pelvis 0.25 m under
## where it stood), the victim's knockdown frames (IsDown), and the figure up again (the pelvis back within 0.1 m).
## Held, per thirdjam's rules (JamSim.cpp:1105-1146, 1729-1739, 2603-2764; JamCartridge.h knockdown_frames 90, the human's
## check wind-up 8, the bots' 8): every knockdown follows its contact on the same frame or the next; the figure starts down
## (pelvis 0.1 m) within 22 frames and is down (0.25 m) within 25 (thirdjam's hit-stop holds the picture first: hokej's own
## figure through this test, seeds 1-3, 29 Nov: 1-21 and 3-22 frames), stands within 40 frames of the core's get-up; a
## knockdown lasts 30-240 frames; a check's wind-up (as the snapshot shows it before the contact) is at most 12 frames
## (a second man met by the same press is not a wind-up of its own: his fall can stay shallow, 0.1 m and not 0.25, under
## the first one's hit-stop; counted as "shallow", as hokej's figure does it too); every press of the human's right button answers within 3 frames (the brief's bar). And every hit's
## figure is measured by the same defects as the gym (no bone changes length).

const CONTACT_FRAMES: int = 4800
const DEFECTS := preload("res://rigs/skater/review/skater_defects.gd")

var windup_from: Dictionary = {}    # skater -> frame his current wind-up started
var last_windup: Dictionary = {}    # skater -> [start, end] of his last finished wind-up
var down_from: Dictionary = {}      # skater -> frame IsDown went on
var stand_y: Dictionary = {}        # skater -> his pelvis height standing (the last upright frames)
var hits: Array = []                # {who, victim, kind, outcome, windup_f, contact, down_at, fig_down, up_at, fig_up}
var open_hits: Dictionary = {}      # victim -> index into hits while he is down
var stretch_max: float = 0.0
var defects = DEFECTS.new()


func _init() -> void:
	HAND = "sharp"
	LEVEL = "pro"
	MAX_FRAMES = CONTACT_FRAMES


func _bot_tick(frame: int) -> void:
	super._bot_tick(frame)
	var sn: Dictionary = _snap()
	if sn.is_empty() or not sn.has("Skaters"):
		return
	var view = ctx.root.get_meta(&"rink_view", null)
	var sks: Array = sn["Skaters"]
	for i: int in sks.size():
		var s: Dictionary = sks[i]
		var w: bool = int(s.get("CheckWindupLeft", 0)) > 0 or int(s.get("LiftWindupLeft", 0)) > 0
		if w and not windup_from.has(i):
			windup_from[i] = frame
		elif not w and windup_from.has(i):
			last_windup[i] = [int(windup_from[i]), frame]     # [start, first frame after it]
			windup_from.erase(i)
		var py: float = -1.0
		if view != null and (view.figs as Array).size() > i and view.figs[i] != null:
			py = float(view.figs[i].bone_xf(TLRigSkaterPose.PELVIS).origin.y)
			if not bool(s["IsDown"]) and not open_hits.has(i):
				stand_y[i] = py
		var down: bool = bool(s["IsDown"])
		if down and not down_from.has(i):
			down_from[i] = frame
		if open_hits.has(i):
			var h: Dictionary = hits[int(open_hits[i])]
			if int(h["fig_drop"]) < 0 and py >= 0.0 and float(stand_y.get(i, 0.9)) - py > 0.1:
				h["fig_drop"] = frame
			if int(h["fig_down"]) < 0 and py >= 0.0 and float(stand_y.get(i, 0.9)) - py > 0.25:
				h["fig_down"] = frame
			if int(h["up_at"]) < 0 and not down:
				h["up_at"] = frame
			if int(h["up_at"]) >= 0 and int(h["fig_up"]) < 0 and py >= 0.0 and float(stand_y.get(i, 0.9)) - py < 0.1:
				h["fig_up"] = frame
				open_hits.erase(i)
		if not down:
			down_from.erase(i)
	for e: Dictionary in sn.get("Events", []):
		var nm: String = String(e.get("Name", ""))
		if nm == "check" or nm == "lift":
			var who: int = int(e.get("Who", -1))
			var wf: int = -1
			if windup_from.has(who):
				wf = frame - int(windup_from[who])
			elif last_windup.has(who) and frame - int(last_windup[who][1]) <= 20:
				wf = int(last_windup[who][1]) - int(last_windup[who][0])
			hits.append({"who": who, "kind": nm + ":" + String(e.get("Kind", "")), "contact": frame, "windup_f": wf, "fig_drop": -1,
				"victim": -1, "outcome": "", "down_at": -1, "fig_down": -1, "up_at": -1, "fig_up": -1, "bot": who != int(sn["HumanIndex"])})
		elif nm == "knockdown" or nm == "stumble":
			var v: int = int(e.get("Who", -1))
			for k: int in range(hits.size() - 1, -1, -1):     # the latest contact without a victim, on this frame or the one before
				var h2: Dictionary = hits[k]
				if int(h2["victim"]) < 0 and frame - int(h2["contact"]) <= 1:
					h2["victim"] = v
					h2["outcome"] = nm + ":" + String(e.get("Kind", ""))
					h2["down_at"] = frame
					if nm == "knockdown":
						open_hits[v] = k
					break
	if view != null and (view.figs as Array).size() > 0:
		var hi: int = int(sn["HumanIndex"])
		var r: Dictionary = defects.measure(view.figs[hi], false, false)
		stretch_max = maxf(stretch_max, float(r["stretch"]))


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var kd: Array = hits.filter(func(h: Dictionary) -> bool: return String(h["outcome"]).begins_with("knockdown"))
	var bad: Array = []
	var downs_f: Array = []
	var fall_f: Array = []
	var drop_f: Array = []
	var shallow: int = 0
	var rise_f: Array = []
	var wind: Array = []
	var last_by: Dictionary = {}
	for h: Dictionary in hits:
		var key: String = "%d:%s" % [int(h["who"]), String(h["kind"]).get_slice(":", 0)]
		var again: bool = last_by.has(key) and int(h["contact"]) - int(last_by[key]) <= 12   # one press that met a second man
		last_by[key] = int(h["contact"])
		if int(h["windup_f"]) > 0 and String(h["kind"]).begins_with("check") and not again:
			wind.append(int(h["windup_f"]))
	for h: Dictionary in kd:
		var dn: int = int(h["up_at"]) - int(h["down_at"]) if int(h["up_at"]) > 0 else -1
		var fall: int = int(h["fig_down"]) - int(h["down_at"]) if int(h["fig_down"]) > 0 else -1
		var rise: int = int(h["fig_up"]) - int(h["up_at"]) if int(h["fig_up"]) > 0 and int(h["up_at"]) > 0 else -1
		if dn > 0:
			downs_f.append(dn)
			if dn < 30 or dn > 240:
				bad.append("down %d f (hit at %d)" % [dn, int(h["contact"])])
		var drop: int = int(h["fig_drop"]) - int(h["down_at"]) if int(h["fig_drop"]) > 0 else -1
		if drop >= 0:
			drop_f.append(drop)
			if drop > 22:
				bad.append("the figure started down %d f after the knockdown (hit at %d)" % [drop, int(h["contact"])])
		if fall >= 0:
			fall_f.append(fall)
			if fall > 25:
				bad.append("the figure was down %d f after the knockdown (hit at %d)" % [fall, int(h["contact"])])
		elif dn > 0 and drop < 0:
			bad.append("the figure never fell (hit at %d)" % int(h["contact"]))
		elif dn > 0:
			shallow += 1                                  # it went 0.1 m down but not 0.25: a second man felled by one press under the first's hit-stop
		if rise >= 0:
			rise_f.append(rise)
			if rise > 40:
				bad.append("the figure rose %d f after the get-up (hit at %d)" % [rise, int(h["contact"])])
	if stretch_max > 0.0005:
		bad.append("a bone of his figure changed length by %.4f m" % stretch_max)
	var ans: Dictionary = r.get("answers", {})
	var rmb: Dictionary = ans.get("RightMouseButton", {})
	for wv: int in wind:
		if wv > 12:
			bad.append("a check wound up %d f" % wv)
	if not rmb.is_empty() and float(rmb.get("worst_f", 0)) > 3:
		bad.append("a right button answered after %d f" % int(rmb["worst_f"]))
	var timeline: String = "check wind-up %s f; down %s f; the figure starts down (pelvis -0.1 m) %s f and is down (-0.25 m) %s f after the knockdown, and stands %s f after the get-up; %d shallow falls" % [_stat(wind), _stat(downs_f), _stat(drop_f), _stat(fall_f), _stat(rise_f), shallow]
	r["ok"] = bool(r["ok"]) and kd.size() >= 5 and bad.is_empty()
	r["summary"] = "%d hits (%d knockdowns) in %d frames; %s%s" % [hits.size(), kd.size(), int(ctx.frame), timeline, "" if bad.is_empty() else "; BROKEN: " + ", ".join(PackedStringArray(bad.slice(0, 6)))]
	r["hits"] = hits.slice(0, 60)
	r["timeline"] = {"windup": wind, "down": downs_f, "drop": drop_f, "fall": fall_f, "rise": rise_f}
	return r


## "min..max (median m, n k)" of a list of frame counts, "-" when empty.
func _stat(a: Array) -> String:
	if a.is_empty():
		return "-"
	var s: Array = a.duplicate()
	s.sort()
	return "%d..%d (median %d, n %d)" % [int(s[0]), int(s[-1]), int(s[s.size() / 2]), s.size()]
