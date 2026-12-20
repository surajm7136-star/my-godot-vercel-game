extends RefCounted
class_name CityGroundPlan
## Ground, lots, sidewalks, asphalt and road markings as flat rectangles, ported from src/city/roadGeometry.js.
## Rectangles keep the prototype's argument order (corners may be in any order; CityMeshBuilder.floor sorts them).
## Each rectangle is {"xa", "za", "xb", "zb", "y", "color": [r, g, b]} with linear colour, as in the prototype.


static func build(blocks: Array) -> Array:
	var c := colours()
	var out := []
	var ext := CityLayout.BOUND + 6.0
	_rect(out, -ext - 40.0, -ext - 40.0, ext + 40.0, ext + 40.0, -0.02, c["ground"])

	# Lots by district, then sidewalks around them.
	var lot_colour := {"park": c["lawn"], "residential": c["yard"], "commercial": c["paved"], "downtown": c["paved"], "industrial": c["gravel"]}
	for k in blocks:
		var lot: Array = lot_colour[k["district"]]
		_rect(out, k["fx0"], k["fz0"], k["fx1"], k["fz1"], 0.0, lot)
		_rect(out, k["fx0"], k["fz0"], k["x0"], k["fz1"], 0.06, c["sidewalk"])
		_rect(out, k["x1"], k["fz0"], k["fx1"], k["fz1"], 0.06, c["sidewalk"])
		_rect(out, k["x0"], k["fz0"], k["x1"], k["z0"], 0.06, c["sidewalk"])
		_rect(out, k["x0"], k["z1"], k["x1"], k["fz1"], 0.06, c["sidewalk"])
		if k["district"] == "park":
			# cross paths and a central plaza
			_rect(out, k["cx"] - 1.6, k["z0"], k["cx"] + 1.6, k["z1"], 0.06, c["path"])
			_rect(out, k["x0"], k["cz"] - 1.6, k["x1"], k["cz"] + 1.6, 0.06, c["path"])
			_rect(out, k["cx"] - 6.0, k["cz"] - 6.0, k["cx"] + 6.0, k["cz"] + 6.0, 0.06, c["path"])

	# Sidewalk ring outside the outer roads.
	var outer := CityLayout.ARTERIAL / 2.0
	var sw := CityLayout.SIDEWALK
	for s in [-1.0, 1.0]:
		_rect(out, s * (CityLayout.HALF + outer), -ext, s * (CityLayout.HALF + outer + sw), ext, 0.06, c["sidewalk"])
		_rect(out, -ext, s * (CityLayout.HALF + outer), ext, s * (CityLayout.HALF + outer + sw), 0.06, c["sidewalk"])

	# Asphalt along both axes.
	for i in range(0, CityLayout.BLOCKS + 1):
		var cc := CityLayout.line_coord(i)
		var hw := CityLayout.road_width(i) / 2.0
		var e2 := CityLayout.HALF + outer
		_rect(out, cc - hw, -e2, cc + hw, e2, 0.03, c["asphalt"])
		_rect(out, -e2, cc - hw, e2, cc + hw, 0.03, c["asphalt"])

	# Markings: edge lines, centre lines (double yellow on arterials, dashed white on local roads), lane dashes.
	for line in range(0, CityLayout.BLOCKS + 1):
		for k in CityLayout.BLOCKS:
			var s0 := CityLayout.line_coord(k) + CityLayout.road_width(k) / 2.0 + 3.2
			var s1 := CityLayout.line_coord(k + 1) - CityLayout.road_width(k + 1) / 2.0 - 3.2  # stop short of the crosswalks
			_seg(out, line, "z", s0, s1, c)
			_seg(out, line, "x", s0, s1, c)

	# Zebra crosswalks on the east, west, north and south arms of each inner intersection.
	for i in range(1, CityLayout.BLOCKS):
		for j in range(1, CityLayout.BLOCKS):
			var x := CityLayout.line_coord(i)
			var z := CityLayout.line_coord(j)
			var hx := CityLayout.road_width(i) / 2.0
			var hz := CityLayout.road_width(j) / 2.0
			for s in [-1.0, 1.0]:
				var t := -hz + 1.2
				while t < hz - 1.0:
					_rect(out, x + s * (hx + 0.8), z + t, x + s * (hx + 3.6), z + t + 0.5, 0.05, c["white"])
					t += 1.1
				t = -hx + 1.2
				while t < hx - 1.0:
					_rect(out, x + t, z + s * (hz + 0.8), x + t + 0.5, z + s * (hz + 3.6), 0.05, c["white"])
					t += 1.1
	return out


## Linear colours from the prototype's sRGB hex values (sRGB ^ 2.2, as lin() in roadGeometry.js).
static func colours() -> Dictionary:
	return {
		"ground": _lin(0x4a5546), "asphalt": _lin(0x2e3033), "sidewalk": _lin(0x9a9a94), "white": _lin(0xe6e6e0), "yellow": _lin(0xd8b52a),
		"lawn": _lin(0x4f7a3c), "path": _lin(0xb59f78), "paved": _lin(0x77787a), "gravel": _lin(0x8a8478), "yard": _lin(0x5d7a4a),
	}


static func _lin(hex: int) -> Array:
	return [pow(float((hex >> 16) & 255) / 255.0, 2.2), pow(float((hex >> 8) & 255) / 255.0, 2.2), pow(float(hex & 255) / 255.0, 2.2)]


static func _rect(out: Array, xa: float, za: float, xb: float, zb: float, y: float, color: Array) -> void:
	out.append({"xa": xa, "za": za, "xb": xb, "zb": zb, "y": y, "color": color})


## One road line along one axis: edge lines, centre lines and lane dashes between s0 and s1.
static func _seg(out: Array, line: int, axis: String, s0: float, s1: float, c: Dictionary) -> void:
	var cc := CityLayout.line_coord(line)
	var rw := CityLayout.road_width(line)
	var arterial := rw == CityLayout.ARTERIAL
	_strip(out, axis, cc, -(rw / 2.0 - 0.7), 0.15, s0, s1, c["white"])
	_strip(out, axis, cc, rw / 2.0 - 0.7, 0.15, s0, s1, c["white"])
	if arterial:
		_strip(out, axis, cc, -0.2, 0.12, s0, s1, c["yellow"])
		_strip(out, axis, cc, 0.2, 0.12, s0, s1, c["yellow"])
	var lanes := [-5.0, 5.0] if arterial else [0.0]
	for off in lanes:
		var t := s0 + 3.0
		while t + 3.0 < s1 - 3.0:
			_strip(out, axis, cc, off, 0.15, t, t + 3.0, c["white"])
			t += 9.0


static func _strip(out: Array, axis: String, cc: float, off: float, w: float, a: float, b: float, col: Array) -> void:
	if axis == "z":
		_rect(out, cc + off - w / 2.0, a, cc + off + w / 2.0, b, 0.05, col)
	else:
		_rect(out, a, cc + off - w / 2.0, b, cc + off + w / 2.0, 0.05, col)
