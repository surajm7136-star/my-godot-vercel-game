extends RefCounted
class_name PropPlacer
## Places street furniture, trees, fences and barriers, ported from src/city/props.js.
## Returns {props: Array, solid: Array}. Props are visual data; each one also gets a solid box for collision.
## Rotations are multiples of 90 degrees so collision boxes stay axis aligned.

const PROP_DEFS := {
	"lamp": {"hx": 0.2, "hz": 0.2, "h": 7.0},
	"trafficLight": {"hx": 0.2, "hz": 0.2, "h": 6.0},
	"sign": {"hx": 0.12, "hz": 0.12, "h": 3.0},
	"tree": {"hx": 0.35, "hz": 0.35, "h": 6.0},
	"bench": {"hx": 0.9, "hz": 0.35, "h": 0.9},
	"bin": {"hx": 0.35, "hz": 0.35, "h": 1.0},
	"hydrant": {"hx": 0.22, "hz": 0.22, "h": 0.8},
	"barrier": {"hx": 1.5, "hz": 0.4, "h": 1.0},
}
const SW := 4.0


static func place(blocks: Array, rng: SeededRng) -> Dictionary:
	var res := {"props": [], "solid": []}

	# Street lamps: every ~36 m along each road, alternating sides, never inside an intersection.
	for line in range(0, CityLayout.BLOCKS + 1):
		var c := CityLayout.line_coord(line)
		var rw := CityLayout.road_width(line)
		for axis in ["x", "z"]:
			for seg in CityLayout.BLOCKS:
				var s0 := CityLayout.line_coord(seg) + CityLayout.road_width(seg) / 2.0
				var s1 := CityLayout.line_coord(seg + 1) - CityLayout.road_width(seg + 1) / 2.0
				var n := floori((s1 - s0) / 36.0)
				for k in n:
					var t := s0 + 10.0 + k * 36.0 + (((s1 - s0) - n * 36.0) / 2.0)
					var side := 1.0 if (k + seg) % 2 != 0 else -1.0
					var off := side * (rw / 2.0 + 1.2)
					if t > s1 - 6.0:
						continue
					# the lamp arm (+x in model space) must point at the road centre
					if axis == "z":
						_add(res, "lamp", c + off, t, PI if side > 0.0 else 0.0)
					else:
						_add(res, "lamp", t, c + off, PI / 2.0 if side > 0.0 else -PI / 2.0)

	# Traffic lights and a street sign at every inner intersection.
	for i in range(1, CityLayout.BLOCKS):
		for j in range(1, CityLayout.BLOCKS):
			var x := CityLayout.line_coord(i)
			var z := CityLayout.line_coord(j)
			var hx := CityLayout.road_width(i) / 2.0 + 1.4
			var hz := CityLayout.road_width(j) / 2.0 + 1.4
			_add(res, "trafficLight", x + hx, z + hz, PI)
			_add(res, "trafficLight", x - hx, z - hz, 0.0)
			_add(res, "trafficLight", x - hx, z + hz, PI / 2.0)
			_add(res, "trafficLight", x + hx, z - hz, -PI / 2.0)
			_add(res, "sign", x + hx, z - hz - 2.5, 0.0)

	for b in blocks:
		var edges := _edges(b)
		var district: String = b["district"]
		if district == "residential" or district == "commercial":
			# Street trees every ~16 m, kept clear of lamps.
			for e in edges:
				var len: float = (b["x1"] - b["x0"]) if e["dir"] == "x" else (b["z1"] - b["z0"])
				var t := 10.0
				while t < len - 8.0:
					var x: float = b["x0"] + t if e["dir"] == "x" else e["a"][0]
					var z: float = b["z0"] + t if e["dir"] == "z" else e["a"][1]
					if not _near_any(res.props, "lamp", x, z, 4.0):
						_add(res, "tree", x, z, 0.0, {"variant": floori(rng.next_float() * 3.0), "scale": 0.85 + rng.next_float() * 0.4})
					t += 16.0
		if district == "commercial" or district == "downtown":
			for e in edges:
				var len: float = (b["x1"] - b["x0"]) if e["dir"] == "x" else (b["z1"] - b["z0"])
				var t := 22.0
				while t < len - 14.0:
					var x: float = b["x0"] + t if e["dir"] == "x" else e["a"][0]
					var z: float = b["z0"] + t if e["dir"] == "z" else e["a"][1]
					if not _near_any(res.props, "lamp", x, z, 3.5):
						var kind := "bench" if rng.next_float() < 0.5 else "bin"
						_add(res, kind, x, z, 0.0 if e["dir"] == "x" else PI / 2.0)
					t += 38.0
		# Hydrants near block corners.
		if (int(b["bx"]) + int(b["bz"])) % 2 == 0:
			_add(res, "hydrant", b["x0"] + 12.0, b["z0"] - 3.4, 0.0)
		if district == "park":
			var cx: float = b["cx"]
			var cz: float = b["cz"]
			for k in 46:
				var x: float = b["x0"] + 6.0 + rng.next_float() * (b["w"] - 12.0)
				var z: float = b["z0"] + 6.0 + rng.next_float() * (b["d"] - 12.0)
				if absf(x - cx) < 4.0 or absf(z - cz) < 4.0:
					continue  # keep the cross paths clear
				if _near_any(res.props, "tree", x, z, 5.0):
					continue
				if Vector2(x - (cx + 14.0), z - (cz - 14.0)).length() < 12.0:
					continue  # pavilion
				_add(res, "tree", x, z, 0.0, {"variant": floori(rng.next_float() * 3.0), "scale": 0.9 + rng.next_float() * 0.6})
			for d in [[6.0, 0.0, PI / 2.0], [-6.0, 0.0, -PI / 2.0], [0.0, 6.0, 0.0], [0.0, -6.0, PI]]:
				_add(res, "bench", cx + d[0] * 1.7, cz + d[1] * 1.7, d[2])
		if district == "industrial":
			# Chain-link fence along the block edge with a 12 m gate gap in the middle of each side.
			var inset := 1.2
			_fence_run(res, b["x0"] + inset, b["z0"] + inset, b["x1"] - inset, b["z0"] + inset)
			_fence_run(res, b["x0"] + inset, b["z1"] - inset, b["x1"] - inset, b["z1"] - inset)
			_fence_run(res, b["x0"] + inset, b["z0"] + inset, b["x0"] + inset, b["z1"] - inset)
			_fence_run(res, b["x1"] - inset, b["z0"] + inset, b["x1"] - inset, b["z1"] - inset)

	# Roadworks: short rows of barriers along a lane edge (never blocking a whole road).
	for ij in [[1, 2], [4, 3], [2, 5], [5, 2], [3, 1], [1, 4]]:
		var i: int = ij[0]
		var j: int = ij[1]
		var x := CityLayout.line_coord(i) + CityLayout.road_width(i) / 2.0 - 2.4
		var z0 := CityLayout.line_coord(j) + CityLayout.road_width(j) / 2.0 + 16.0
		for k in 3:
			_add(res, "barrier", x, z0 + k * 3.2, PI / 2.0)
	return res


## Edge lines of a block, offset 2.2 m outside its rectangle. "a" is the start point.
static func _edges(b: Dictionary) -> Array:
	return [
		{"a": [b["x0"], b["z0"] - 2.2], "dir": "x"},
		{"a": [b["x0"], b["z1"] + 2.2], "dir": "x"},
		{"a": [b["x0"] - 2.2, b["z0"]], "dir": "z"},
		{"a": [b["x1"] + 2.2, b["z0"]], "dir": "z"},
	]


static func _fence_run(res: Dictionary, x0: float, z0: float, x1: float, z1: float) -> void:
	var len := Vector2(x1 - x0, z1 - z0).length()
	var horiz := absf(z1 - z0) < 1e-6
	var seg := 6.0
	var t := seg / 2.0
	while t < len:
		if absf(t - len / 2.0) >= 6.5:
			var x := x0 + t if horiz else x0
			var z := z0 if horiz else z0 + t
			_add(res, "fence", x, z, 0.0 if horiz else PI / 2.0, {"def": {"hx": seg / 2.0, "hz": 0.1, "h": 2.2}, "length": seg})
		t += seg


static func _near_any(props: Array, type: String, x: float, z: float, r: float) -> bool:
	for p in props:
		if p["type"] == type and Vector2(p["x"] - x, p["z"] - z).length() < r:
			return true
	return false


static func _add(res: Dictionary, type: String, x: float, z: float, rot: float = 0.0, extra: Dictionary = {}) -> void:
	var p := {"type": type, "x": x, "z": z, "rot": rot, "scale": 1.0, "variant": -1, "length": 0.0}
	p.merge(extra, true)
	res["props"].append({"type": p["type"], "x": p["x"], "z": p["z"], "rot": p["rot"], "scale": p["scale"], "variant": p["variant"], "length": p["length"]})
	var def: Dictionary = extra["def"] if extra.has("def") else PROP_DEFS[type]
	var swap := absf(sin(rot)) > 0.5
	res["solid"].append({
		"x": x, "z": z,
		"halfX": def["hz"] if swap else def["hx"],
		"halfZ": def["hx"] if swap else def["hz"],
		"height": def["h"], "kind": type,
	})
