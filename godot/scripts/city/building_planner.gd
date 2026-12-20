extends RefCounted
class_name BuildingPlanner
## Plans the buildings of one block, ported from src/city/buildings.js.
## Random draws happen in the same order as the prototype so a shared seed gives the same city.
## Footprints stay inside their lot, and lots stay inside the block's buildable rectangle.


## Returns building specs for one block. `id_start` is the number of buildings planned so far.
static func plan_block(block: Dictionary, rng: SeededRng, id_start: int = 0) -> Array:
	var out := []
	var state := {"next_id": id_start}
	var x0: float = block["x0"]
	var x1: float = block["x1"]
	var z0: float = block["z0"]
	var w: float = block["w"]
	var d: float = block["d"]
	var district: String = block["district"]
	var bx: int = block["bx"]
	var bz: int = block["bz"]

	if district == "downtown":
		var gap := 6.0
		var lw := (w - gap) / 2.0
		var ld := (d - gap) / 2.0
		for a in 2:
			for b in 2:
				var lx := x0 + lw / 2.0 + a * (lw + gap)
				var lz := z0 + ld / 2.0 + b * (ld + gap)
				var landmark := bx == 3 and bz == 2 and a == 0 and b == 0
				var f := _fit(rng, lx, lz, lw, ld, lw * rng.range_f(0.72, 0.9), ld * rng.range_f(0.72, 0.9), 0.5)
				_add(out, state, block, rng, _with(
					{
						"kind": "landmark" if landmark else "tower",
						"style": "glass" if landmark else rng.pick(["glass", "glass", "concrete"]),
						"h": 150.0 if landmark else rng.range_f(55.0, 115.0),
						"floorH": 4.0, "roof": "flat", "shop": true, "balconies": false,
					}, f))
	elif district == "commercial":
		var gap := 2.0
		var cols := 3
		var rows := 2
		var lw := (w - gap * (cols - 1)) / cols
		var ld := (d - gap * (rows - 1)) / rows
		for a in cols:
			for b in rows:
				var lx := x0 + lw / 2.0 + a * (lw + gap)
				var lz := z0 + ld / 2.0 + b * (ld + gap)
				var low := rng.next_float() < 0.35
				var f := _fit(rng, lx, lz, lw, ld, lw - rng.range_f(1.5, 4.0), ld - rng.range_f(1.5, 5.0), 0.3)
				_add(out, state, block, rng, _with(
					{
						"kind": "shop" if low else "midrise",
						"style": rng.pick(["brick", "stucco", "concrete"] if low else ["concrete", "brick", "glass"]),
						"h": rng.range_f(6.5, 10.0) if low else rng.range_f(15.0, 34.0),
						"floorH": 4.2 if low else 3.8, "roof": "flat", "shop": true, "balconies": false,
					}, f))
	elif district == "residential":
		var gap := 3.0
		var cols := 4
		var rows := 3
		var lw := (w - gap * (cols - 1)) / cols
		var ld := (d - gap * (rows - 1)) / rows
		for a in cols:
			for b in rows:
				var lx := x0 + lw / 2.0 + a * (lw + gap)
				var lz := z0 + ld / 2.0 + b * (ld + gap)
				var apt := rng.next_float() < 0.22
				var f: Dictionary
				if apt:
					f = _fit(rng, lx, lz, lw, ld, lw - rng.range_f(2.0, 4.0), ld - rng.range_f(5.0, 9.0), 0.4)
				else:
					f = _fit(rng, lx, lz, lw, ld, rng.range_f(11.0, lw - 4.0), rng.range_f(9.0, minf(14.0, ld - 8.0)), 0.8)
				if apt:
					_add(out, state, block, rng, _with(
						{
							"kind": "apartment", "style": rng.pick(["brick", "concrete", "stucco"]),
							"h": rng.range_f(14.0, 21.0), "floorH": 3.1, "roof": "flat", "shop": false, "balconies": true,
						}, f))
				else:
					_add(out, state, block, rng, _with(
						{
							"kind": "house", "style": rng.pick(["stucco", "brick", "stucco"]),
							"h": rng.range_f(6.2, 8.0), "floorH": 3.1, "roof": "gable", "shop": false, "balconies": false,
						}, f))
	elif district == "industrial":
		var gap := 8.0
		var ld := (d - gap) / 2.0
		for b in 2:
			var lz := z0 + ld / 2.0 + b * (ld + gap)
			var f := _fit(rng, x0 + w / 2.0, lz, w, ld, w * rng.range_f(0.56, 0.66), ld * rng.range_f(0.5, 0.62), 0.2)
			_add(out, state, block, rng, _with(
				{
					"kind": "warehouse", "style": "industrial", "h": rng.range_f(10.0, 13.0),
					"floorH": 5.0, "roof": "gable", "shop": false, "balconies": false,
				}, f))
		# Two silos in a fixed strip along the east side, clear of the warehouses and inside the yard fence.
		for k in 2:
			_add(out, state, block, rng, {
				"kind": "silo", "style": "industrial", "x": x1 - 6.5, "z": z0 + 9.0 + k * 12.0, "w": 8.0, "d": 8.0,
				"h": rng.range_f(16.0, 22.0), "floorH": 5.0, "roof": "cone", "shop": false, "balconies": false,
			})
	elif district == "park":
		var cx: float = block["cx"]
		var cz: float = block["cz"]
		_add(out, state, block, rng, {
			"kind": "pavilion", "style": "stucco", "x": cx + 14.0, "z": cz - 14.0, "w": 12.0, "d": 9.0,
			"h": 5.5, "floorH": 3.2, "roof": "gable", "shop": false, "balconies": false,
		})
	return out


## Box used by collision and navigation, from a building spec.
static func to_obstacle(b: Dictionary) -> Dictionary:
	return {
		"x": b["x"], "z": b["z"], "halfX": b["w"] / 2.0, "halfZ": b["d"] / 2.0,
		"height": b["h"], "kind": "building", "id": b["id"], "district": b["district"],
	}


## Centres a footprint in its lot, with an optional random offset. Always draws two random numbers.
static func _fit(rng: SeededRng, lx: float, lz: float, lw: float, ld: float, fw: float, fd: float, jitter: float = 0.0) -> Dictionary:
	var jx := (rng.next_float() - 0.5) * jitter * maxf(0.0, lw - fw)
	var jz := (rng.next_float() - 0.5) * jitter * maxf(0.0, ld - fd)
	return {"x": lx + jx, "z": lz + jz, "w": fw, "d": fd}


## Adds a spec: tint (3 draws) and seed (1 draw) come after the caller's draws, as in the prototype.
static func _add(out: Array, state: Dictionary, block: Dictionary, rng: SeededRng, o: Dictionary) -> void:
	var spec := {
		"id": state["next_id"],
		"district": block["district"],
		"bx": block["bx"],
		"bz": block["bz"],
		"tint": [rng.range_f(0.88, 1.1), rng.range_f(0.88, 1.08), rng.range_f(0.88, 1.08)],
		"seed": floori(rng.next_float() * 1e9),
	}
	state["next_id"] += 1
	spec.merge(o, true)
	out.append(spec)


static func _with(base: Dictionary, extra: Dictionary) -> Dictionary:
	var d := base.duplicate()
	d.merge(extra, true)
	return d
