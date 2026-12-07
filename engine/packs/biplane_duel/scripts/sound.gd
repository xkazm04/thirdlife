extends RefCounted
## What the duel sounds like (WP-04-11, night of 6 Dec 2026): data/feel.json maps each event of main.gd to a class and
## cues of the kernel's sound bank; your engine is a held drone whose pitch and level follow your speed (and the boost),
## the rival's a second drone that fades with distance, the wind follows your speed, every shot is a gun.
## Drawing only: nothing here is read by the flight, the rounds or the state hash.

var g
var sheet: Dictionary = {}
var last_f: int = -1             # events of frames up to this one are heard
var shots: Dictionary = {"you": 0, "rival": 0}


func setup(main) -> void:
	g = main
	sheet = g.ctx.read_json("feel.json")
	var d: Dictionary = sheet["drone"]
	TLAudio.loop(&"drone", StringName(d["cue"]), {"db": float(d["db"][0]), "pitch": float(d["pitch"][0])})
	TLAudio.loop(&"drone_rival", StringName(d["cue"]), {"db": float(d["rival_db"][1]), "pitch": float(d["pitch"][0])})
	TLAudio.loop(&"wind", StringName(sheet["wind"]["cue"]), {"db": float(sheet["wind"]["db"][0])})


## Every frame, after the flight and the rounds: the frame's shots and events, then the loops.
func tick(_f: int) -> void:
	var gun: Dictionary = sheet["gun"]
	for p in [g.me, g.rival]:
		var n: int = int(p.counts["shots"])
		var was: int = int(shots[p.side])
		if n < was:
			was = 0                      # a new match counts from 0
		for k: int in n - was:
			if p == g.me:
				TLAudio.play(StringName(gun["cue"]), null, float(gun["db"]))
			else:
				TLAudio.play(StringName(gun["cue"]), p.pos, float(gun["rival_db"]))
		shots[p.side] = n
	var rows: Dictionary = sheet["events"]
	var newest: int = last_f
	for e: Dictionary in g.events:
		var f: int = int(e["f"])
		if f <= last_f:
			continue
		newest = maxi(newest, f)
		var kind: String = str(e["type"])
		if not rows.has(kind):
			continue
		var row: Dictionary = rows[kind]
		var on = g.rival if str(e.get("on", "")) == "rival" else (g.me if str(e.get("on", "")) == "you" else null)
		var at: Variant = on.pos if on != null and on != g.me else null
		var opts: Dictionary = {"strength": float(row["strength"])} if row.has("strength") else {}
		for c: Array in row["cues"]:
			TLAudio.play(StringName(c[0]), at, float(c[1]), opts)
		if row.has("you_win") and str(e["by"]) != "":
			TLAudio.play(StringName(row["you_win"] if str(e["by"]) == "you" else row["you_lose"]), null, 0.0)
	last_f = newest
	_loops()


func _loops() -> void:
	var d: Dictionary = sheet["drone"]
	var me = g.me
	var k: float = clampf((me.speed - float(d["speed"][0])) / (float(d["speed"][1]) - float(d["speed"][0])), 0.0, 1.0)
	var flying: bool = me.flying()
	var pitch: float = lerpf(float(d["pitch"][0]), float(d["pitch"][1]), k) + (float(d["boost_pitch"]) if bool(me.intent["boost"]) and flying else 0.0)
	TLAudio.set_loop(&"drone", {"db": lerpf(float(d["db"][0]), float(d["db"][1]), k) if flying else -60.0, "pitch": pitch, "ramp_frames": int(d["ramp_frames"])})
	var r = g.rival
	var far: float = clampf((me.pos.distance_to(r.pos) - float(d["rival_near_m"])) / (float(d["rival_far_m"]) - float(d["rival_near_m"])), 0.0, 1.0)
	var rk: float = clampf((r.speed - float(d["speed"][0])) / (float(d["speed"][1]) - float(d["speed"][0])), 0.0, 1.0)
	TLAudio.set_loop(&"drone_rival", {"db": lerpf(float(d["rival_db"][0]), float(d["rival_db"][1]), far) if r.flying() else -60.0,
		"pitch": lerpf(float(d["pitch"][0]), float(d["pitch"][1]), rk), "ramp_frames": int(d["ramp_frames"])})
	var w: Dictionary = sheet["wind"]
	var wk: float = clampf((me.speed - float(w["speed"][0])) / (float(w["speed"][1]) - float(w["speed"][0])), 0.0, 1.0)
	TLAudio.set_loop(&"wind", {"db": lerpf(float(w["db"][0]), float(w["db"][1]), wk), "ramp_frames": int(w["ramp_frames"])})
