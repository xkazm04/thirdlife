extends RefCounted
## Heights and solid tops of the valley (the ground the planes skid on).

var data: Dictionary
var radius: float
var ceiling: float


func setup(d: Dictionary, top: float) -> void:
	data = d
	radius = float(d["radius"])
	ceiling = top


func height_at(x: float, z: float) -> float:
	var h: float = 0.0
	for hill: Dictionary in data["hills"]:
		var u: float = Vector2(x - float(hill["c"][0]), z - float(hill["c"][1])).length() / float(hill["r"])
		if u < 1.0:
			h = maxf(h, float(hill["h"]) * sqrt(1.0 - u * u))
	return h


func top_at(x: float, z: float) -> float:
	var h: float = height_at(x, z)
	for o: Dictionary in data["obstacles"]:
		if absf(x - float(o["center"][0])) <= float(o["half"][0]) and absf(z - float(o["center"][1])) <= float(o["half"][1]):
			h = maxf(h, float(o["top"]))
	return h
