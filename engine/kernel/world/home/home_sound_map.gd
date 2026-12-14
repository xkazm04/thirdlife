extends RefCounted
## Toybox A5 (14 Dec 2026, A/1 #5 "The Home has a voice"): what the Home sounds like where the visitor stands, read from
## the layers the player already builds and the valley under them. home_voice.gd makes one and ticks it once per physics
## frame. Sound is never state: nothing here is read by a rule, a body or a hash, and nothing here draws from a random
## generator (a one-shot's time and place come from the hash of the frame).
##   steps     a footfall each stride (its length grows with speed) while the walker is on the ground, by what is under
##             the feet: grass, dirt, stone, wood, glass (a block by its material, else the land's paint), water (wading)
##   beds      three loops: the water (the valley's river and the player's own ponds, louder as you near them), the wind
##             (the style's `cel_wind`, more on high ground) and the hum of a lit lamp within a few metres; build mode
##             ducks them DUCK_DB, a game on stage fades them out
##   life      one-shots round the walker: birds by day (fewer at dawn and dusk), crickets from dusk in trains of three
## The cue names are the bank's (kernel/data/sounds.json): `step`, `hit_water`, `wind`, `amb_river`, `amb_lamp`,
## `amb_day`, `amb_night`. Every level the beds take is in `rows` for a case.

const Blocks := preload("res://kernel/world/build/blocks.gd")
const STEPS := {                         # ground -> [cue, pitch, db]
	"grass": [&"step", 0.82, -11.0], "dirt": [&"step", 0.95, -8.0], "stone": [&"step", 1.3, -6.0],
	"wood": [&"step", 1.12, -6.0], "glass": [&"step", 1.45, -8.0], "water": [&"hit_water", 1.0, -13.0]}
const BEDS := {&"home_water": &"amb_river", &"home_wind": &"wind", &"home_lamp": &"amb_lamp"}
const BED_EVERY := 10                    # physics frames between the beds' levels
const RAMP := 20                         # frames a bed's level takes to change
const FADE := 60                         # frames the beds take to fade out under a game on stage
const SILENT := -80.0
const DUCK_DB := -8.0                    # build mode
const WATER_FAR := 45.0                  # metres: past this the water is not heard
const LAMP_FAR := 7.0
const POND_RING := 8                     # 3 m water cells searched each way round the feet (24 m)
const TELEPORT_M := 3.0                  # a move longer than this in one frame is a put, not a stride
const ROWS_MAX := 600

var voice: Node = null                   # home_voice.gd
var feet_at: Callable                    # () -> Vector3, a case's; else the visit's visitor
var grounded_at: Callable                # () -> bool, a case's; else the visitor's mode is ground or slope
var steps: Array = []                    # [frame, ground, metres walked at the step] (the last ROWS_MAX)
var rows: Array = []                     # [frame, water m, water db, wind db, lamp db, ducked, stage]
var levels := {}                         # bed -> its db now
var _last := Vector3.INF
var _walked := 0.0                       # metres since the last footfall
var _total := 0.0
var _started := {}
var _next_bird := 90
var _next_cricket := 30
var _train := 0
var _stage_frames := 0


func _init(v: Node) -> void:
	voice = v


func tick(frame: int) -> void:
	var feet: Variant = _feet()
	var on_stage := int(voice.call("stage")) >= 0
	_stage_frames = _stage_frames + 1 if on_stage else 0
	if feet == null:
		return
	if not on_stage:
		_step(frame, feet)
		_life(frame, feet)
	if frame % BED_EVERY == 0:
		_beds(frame, feet, on_stage)


# ------------------------------------------------------------------ steps
## The stride in metres at `speed` m/s: 0.9 m at a walk (2.3 m/s), 1.6 m at a run (6 m/s).
static func stride_m(speed: float) -> float:
	return clampf(0.5 + 0.18 * speed, 0.7, 1.8)


func _step(frame: int, feet: Vector3) -> void:
	if _last == Vector3.INF:
		_last = feet
		return
	var d := Vector2(feet.x - _last.x, feet.z - _last.z).length()
	_last = feet
	if d > TELEPORT_M or not _grounded():
		_walked = 0.0
		return
	_walked += d
	_total += d
	if _walked < stride_m(d * 60.0):
		return
	_walked = 0.0
	var g := ground_of(feet)
	steps.append([frame, g, snappedf(_total, 0.01)])
	if steps.size() > ROWS_MAX:
		steps.pop_front()
	var s: Array = STEPS[g]
	voice.call("cue", s[0], feet, float(s[2]), {"pitch": float(s[1])})


## What is under `feet`: water when wading (the valley's water or a pond over the feet), a block by its material, else
## the land's paint (dirt and sand: dirt; stone, rock and cliff: stone), else grass.
func ground_of(feet: Vector3) -> String:
	var w := _water_level(feet)
	if w > feet.y + 0.05:
		return "water"
	var b := _build()
	if b == null:
		return "grass"
	var c: int = b.call("code_at", Vector3i((feet - Vector3(0, 0.1, 0)).floor()))
	if c != 0:
		var mk := Blocks.mat_key(Blocks.mat_of(c))
		return "wood" if mk in ["plank", "wood_dark"] else ("glass" if mk == "glass" else "stone")
	var land: RefCounted = b.call("layer", "land")
	if land != null and land.get("store") != null:
		match str((land.get("store") as RefCounted).call("paint_at", Vector2i(floori(feet.x / 3.0), floori(feet.z / 3.0)))):
			"dirt", "sand":
				return "dirt"
			"stone", "rock_warm", "cliff":
				return "stone"
	var vt := _village(feet)
	if vt != null and not (vt.get("roads") as Array).is_empty():
		if float(vt.call("road_dist", feet.x, feet.z)) < float((vt.get("roads") as Array)[0].half):
			return "dirt"
	var v := _valley()
	if v != null and vt == null and str(v.call("material", feet.x, feet.z)) in ["sand", "stone"]:
		return "dirt" if str(v.call("material", feet.x, feet.z)) == "sand" else "stone"
	return "grass"


# ------------------------------------------------------------------ beds
## The water bed's level at `d` metres from the nearest water: -8 dB at the edge, -40 at WATER_FAR, silent past it.
static func water_db(d: float) -> float:
	return SILENT if d > WATER_FAR else lerpf(-8.0, -40.0, clampf(d / WATER_FAR, 0.0, 1.0))


## The wind bed's level: the style's wind `w` (1 = the crisp look's 0.14 m) and the height `h` m over the river.
static func wind_db(w: float, h: float) -> float:
	return -32.0 + 5.0 * clampf(w, 0.0, 2.0) + 6.0 * clampf(h / 30.0, 0.0, 1.0)


## The lamp hum's level at `d` metres from the nearest lamp lit at strength `gain` (0..1).
static func lamp_db(d: float, gain: float) -> float:
	if gain < 0.05 or d > LAMP_FAR:
		return SILENT
	return lerpf(-20.0, -42.0, clampf(d / LAMP_FAR, 0.0, 1.0)) + 20.0 * log(gain) / log(10.0)


func _beds(frame: int, feet: Vector3, on_stage: bool) -> void:
	var wd := water_distance(feet)
	var v := _valley()
	var h := feet.y - float(v.call("level", feet.z)) if v != null else 0.0
	var want := {&"home_water": water_db(wd), &"home_wind": wind_db(TLStyle.num("toon", "cel_wind", 0.14) / 0.14, h),
		&"home_lamp": _lamp_db(feet)}
	var ducked := bool(voice.call("building"))
	for bed: StringName in want:
		var db: float = want[bed]
		if on_stage:
			db = SILENT
		elif ducked and db > SILENT:
			db += DUCK_DB
		if db <= SILENT and not _started.has(bed):
			continue
		if not _started.has(bed):
			_started[bed] = true
			voice.call("loop", bed, BEDS[bed], SILENT)
		if absf(float(levels.get(bed, SILENT)) - db) > 0.05:
			voice.call("set_loop", bed, db, FADE if on_stage else RAMP)
		levels[bed] = db
	rows.append([frame, snappedf(wd, 0.1), levels.get(&"home_water", SILENT), levels.get(&"home_wind", SILENT),
		levels.get(&"home_lamp", SILENT), ducked, on_stage])
	if rows.size() > ROWS_MAX:
		rows.pop_front()


## Metres from `feet` to the nearest water: the valley's river (its edge) or a pond cell of the water layer.
func water_distance(feet: Vector3) -> float:
	var best := INF
	var v := _valley()
	var vt := _village(feet)
	if vt != null:                       # the village's own river and ponds (valley.gd `water` inside its border)
		var rv: Dictionary = vt.get("river")
		if not rv.is_empty():
			best = maxf(0.0, float(vt.call("river_dist", feet.x, feet.z)) - float(rv.half))
		for p: Dictionary in vt.get("ponds"):
			best = minf(best, maxf(0.0, (p.c as Vector2).distance_to(Vector2(feet.x, feet.z)) - float(p.r)))
	elif v != null:
		best = maxf(0.0, absf(feet.x - float(v.call("river_x", feet.z))) - float(v.call("river_width", feet.z)))
	var b := _build()
	var wl: RefCounted = b.call("layer", "water") if b != null else null
	var st: RefCounted = wl.get("store") if wl != null else null
	if st != null and int(st.call("size")) > 0:
		var c := Vector2i(floori(feet.x / 3.0), floori(feet.z / 3.0))
		for dz: int in range(-POND_RING, POND_RING + 1):
			for dx: int in range(-POND_RING, POND_RING + 1):
				if st.call("has", c + Vector2i(dx, dz)):
					var centre := Vector2((c.x + dx) * 3.0 + 1.5, (c.y + dz) * 3.0 + 1.5)
					best = minf(best, maxf(0.0, centre.distance_to(Vector2(feet.x, feet.z)) - 1.5))
	return best


func _water_level(feet: Vector3) -> float:
	var lvl := -INF
	var v := _valley()
	if v != null:
		var w: Variant = v.call("water", feet.x, feet.z)
		if w != null:
			lvl = float(w)
	var b := _build()
	var wl: RefCounted = b.call("layer", "water") if b != null else null
	var st: RefCounted = wl.get("store") if wl != null else null
	var c := Vector2i(floori(feet.x / 3.0), floori(feet.z / 3.0))
	if st != null and st.call("has", c):
		lvl = maxf(lvl, int(st.call("level", c)) / 100.0)
	return lvl


func _lamp_db(feet: Vector3) -> float:
	var day: Variant = voice.get("land").get_meta(&"tl_home_day") if voice.get("land") != null and (voice.get("land") as Node).has_meta(&"tl_home_day") else null
	var lamps: Variant = (day as Node).get("lamps") if day is Node else null
	if not (lamps is RefCounted) or float((lamps as RefCounted).get("gain")) < 0.05:
		return SILENT
	var best := INF
	for s: Vector2i in (lamps as RefCounted).get("sockets"):
		for sk: Array in (lamps as RefCounted).get("sockets")[s]:
			best = minf(best, ((sk[2] as Transform3D).origin).distance_to(feet))
	return lamp_db(best, float((lamps as RefCounted).get("gain")))


# ------------------------------------------------------------------ life
## Birds by day and crickets from dusk: how much of each the clock asks for (0..1), by the day cycle's phase.
static func life_of(phase: String) -> Vector2:
	match phase:
		"day":
			return Vector2(1.0, 0.0)
		"dawn":
			return Vector2(0.7, 0.2)
		"dusk":
			return Vector2(0.5, 0.8)
		"night":
			return Vector2(0.0, 1.0)
	return Vector2(1.0, 0.0)


func _life(frame: int, feet: Vector3) -> void:
	var land: Node = voice.get("land")
	var day: Variant = land.get_meta(&"tl_home_day") if land != null and land.has_meta(&"tl_home_day") else null
	var w := life_of(str((day as Node).call("phase_name")) if day is Node else "day")
	if frame >= _next_bird:
		var hb := absi(hash([frame, 7]))
		_next_bird = frame + roundi((50 + hb % 110) / maxf(w.x, 0.25))
		if w.x > 0.0:
			voice.call("cue", &"amb_day", _round(feet, hb, 9.0, 22.0) + Vector3(0, 4.0 + hb % 5, 0), -2.0 + 6.0 * log(w.x) / log(10.0))
	if frame >= _next_cricket:
		var hc := absi(hash([frame, 13]))
		if _train <= 0:
			_train = 3
		_train -= 1
		_next_cricket = frame + (7 if _train > 0 else roundi((30 + hc % 45) / maxf(w.y, 0.25)))
		if w.y > 0.0:
			voice.call("cue", &"amb_night", _round(feet, hc, 5.0, 14.0), 6.0 * log(w.y) / log(10.0))


static func _round(feet: Vector3, h: int, near: float, far: float) -> Vector3:
	var a := float(h % 3600) / 3600.0 * TAU
	var r := near + float((h / 3600) % 1000) / 1000.0 * (far - near)
	return feet + Vector3(cos(a) * r, 0.0, sin(a) * r)


# ------------------------------------------------------------------ parts
func _feet() -> Variant:
	if feet_at.is_valid():
		return feet_at.call()
	var v := _visitor()
	return v.get("feet") if v != null and v.is_inside_tree() else null


func _grounded() -> bool:
	if grounded_at.is_valid():
		return bool(grounded_at.call())
	var v := _visitor()
	return v != null and str(v.get("mode")) in ["ground", "slope"]


func _visitor() -> Node3D:
	var land: Node = voice.get("land")
	var view: Node = land.get_parent() if land != null else null
	var v: Variant = view.get("visitor") if view != null else null
	return v if v is Node3D and is_instance_valid(v) else null


func _build() -> RefCounted:
	var land: Node = voice.get("land")
	var b: Variant = land.get_meta(&"tl_build") if land != null and land.has_meta(&"tl_build") else null
	return b if b is RefCounted else null


## The village terrain (terrain/village_terrain.gd) when `feet` stand inside it, else null.
func _village(feet: Vector3) -> Object:
	var v := _valley()
	var vt: Variant = v.get("village") if v != null else null
	if vt is Object and vt != null and bool((vt as Object).call("inside", feet.x, feet.z)):
		return vt
	return null


func _valley() -> Object:
	var b := _build()
	var l: RefCounted = b.call("layer", "land") if b != null else null
	if l != null and l.has_method("ground"):
		var g: Variant = l.call("ground")
		if g is Object and g != null and (g as Object).get("valley") != null:
			return (g as Object).get("valley")
	return null
