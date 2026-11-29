extends "support/pilot.gd"
## Stair step 5, the first 30 seconds: a newcomer's hand (TLHand newcomer) at level 0, from FIGHT! of round 1 for 1800
## frames. What a person meets, read from what the screen says (`_pack_state().screen`) and what happened to him:
## the key line is up from the first frame of the fight to the end of the 30 s; he lands a blow and his shield stops
## one (first_minute: hit_landed and blocked or parried); a cue explains something at least once; nothing pops and no
## contact is one-sided. The result carries what was on the screen at each second.
var fight_at: int = -1
var keys_frames: int = 0
var screens: Array = []
var fm: Dictionary = {}


func _init() -> void:
	level = 0
	hand_profile = "newcomer"


func _bot_tick(frame: int) -> void:
	super._bot_tick(frame)
	var s: Dictionary = ctx.pack_state()
	if fight_at < 0 and str(s["phase"]) == "fight":
		fight_at = frame
	if fight_at < 0:
		return
	var k: int = frame - fight_at
	var scr: Dictionary = s["screen"]
	if bool(scr.get("keys", false)):
		keys_frames += 1
	if k % 60 == 0:
		screens.append([k / 60, str(scr.get("banner", "")), str(scr.get("cue", "")), str(s["clock"])])
	if k >= 1800:
		fm = s["first_minute"]
		done = true


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var pr: Dictionary = s["probe"]
	var bad: Array = []
	if keys_frames < 1800:
		bad.append("the key line was up %d of 1800 frames" % keys_frames)
	if int(fm.get("hit_landed", 0)) < 1:
		bad.append("he landed no blow")
	if int(fm.get("blocked", 0)) + int(fm.get("parried", 0)) < 1:
		bad.append("his shield stopped nothing")
	if int(s["screen"]["cues"]) < 1:
		bad.append("no cue explained anything")
	if int(pr["pops"]) > 0:
		bad.append("%d pops (%s)" % [pr["pops"], pr["pop_where"]])
	if int(s["failures"]) > 0:
		bad.append("%d one-sided contacts" % int(s["failures"]))
	return {"ok": done and bad.is_empty(), "summary": "first 30 s, newcomer at level 0: %s; first minute %s; cues %d, banners %d" % [
		"PASS" if bad.is_empty() else "; ".join(bad), JSON.stringify(fm), int(s["screen"]["cues"]), int(s["screen"]["banners"])],
		"screens": screens, "pop_by": pr.get("pop_by", {}), "first_minute": fm, "hand": hand.stats() if hand != null else {}}
