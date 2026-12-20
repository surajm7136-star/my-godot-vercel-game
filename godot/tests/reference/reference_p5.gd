extends RefCounted
class_name ReferenceP5
## Checks the city port (layout, planners, props, spatial index, generator) against the prototype's output.
## The expected values live in p5_city.json, written by gen_p5.mjs, which runs the prototype's JavaScript in Node 22.
## Regenerate the JSON with: node godot/tests/reference/gen_p5.mjs <prototype-root> > godot/tests/reference/p5_city.json
## Do not edit the JSON by hand.

const DATA_PATH := "res://tests/reference/p5_city.json"


static func _data() -> Dictionary:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


## Deep comparison that only looks at keys present in the reference. Numbers match within 1e-9.
static func _same(got: Variant, ref: Variant) -> bool:
	if ref is Dictionary:
		if not got is Dictionary:
			return false
		for k in ref:
			if not got.has(k) or not _same(got[k], ref[k]):
				return false
		return true
	if ref is Array:
		if not got is Array or got.size() != ref.size():
			return false
		for i in ref.size():
			if not _same(got[i], ref[i]):
				return false
		return true
	if ref is float or ref is int:
		if not (got is float or got is int):
			return false
		return absf(float(got) - float(ref)) < 1e-9
	return got == ref


## Index of the first entry that differs, -1 when all match (and the lengths agree).
static func _first_mismatch(got: Array, ref: Array) -> int:
	for i in mini(got.size(), ref.size()):
		if not _same(got[i], ref[i]):
			return i
	if got.size() != ref.size():
		return mini(got.size(), ref.size())
	return -1


static func _v2_dicts(points: Array) -> Array:
	var out := []
	for p in points:
		out.append({"x": p.x, "z": p.y})
	return out


static func _mask_total(mask: PackedByteArray) -> int:
	var total := 0
	for v in mask:
		total += v
	return total


## Each entry: [passed: bool, label: String].
static func checks() -> Array:
	var out := []
	var d := _data()
	if d.is_empty():
		return [[false, "prototype city reference could not be read from " + DATA_PATH]]

	# Seeded PRNG (mulberry32)
	var rng := SeededRng.new(int(d["seed"]))
	var rng_ok := true
	for v in d["rng_first"]:
		if absf(rng.next_float() - float(v)) > 1e-15:
			rng_ok = false
	out.append([rng_ok, "seeded PRNG matches mulberry32 (first 20 values)"])

	# Layout
	var line_coords := []
	var road_widths := []
	for i in 7:
		line_coords.append(CityLayout.line_coord(i))
		road_widths.append(CityLayout.road_width(i))
	out.append([_same(line_coords, d["line_coords"]), "city grid line coordinates match layout.js"])
	out.append([_same(road_widths, d["road_widths"]), "road widths (arterial ring and centre lines) match layout.js"])
	out.append([absf(CityLayout.BOUND - float(d["bound"])) < 1e-9, "walkable bound is 374 m"])
	out.append([_same(CityLayout.all_blocks(), d["blocks"]), "all 36 blocks, their rectangles and districts match layout.js"])
	var chunk_ok := true
	for c in d["chunks"]:
		var got := CityLayout.chunk_of(c["x"], c["z"])
		if got["cx"] != int(c["cx"]) or got["cz"] != int(c["cz"]) or got["id"] != int(c["id"]):
			chunk_ok = false
	out.append([chunk_ok, "chunk lookup matches layout.js"])
	out.append([_same(CityLayout.make_zones(), d["zones"]), "exploration zones and future mission zones match layout.js"])

	# City generation (buildings, props, collision, nav, spawns)
	var city := CityGenerator.generate(SeededRng.new(int(d["seed"])))

	var b_index := _first_mismatch(city["building_specs"], d["buildings"])
	out.append([b_index < 0, "all %d buildings match prototype (tint, seed, footprint, height); first mismatch index %d" % [d["buildings"].size(), b_index]])

	var box_index := _first_mismatch(city["buildings"], d["building_boxes"])
	out.append([box_index < 0, "all building collision boxes match prototype; first mismatch index %d" % box_index])

	var p_index := _first_mismatch(city["props"], d["props"])
	out.append([p_index < 0, "all %d props match prototype (lamps, signals, trees, benches, fences, barriers); first mismatch index %d" % [d["props"].size(), p_index]])

	var s_index := _first_mismatch(city["solid"], d["solid"])
	out.append([s_index < 0, "all prop collision boxes match prototype; first mismatch index %d" % s_index])

	out.append([_same(city["walls"], d["walls"]), "perimeter walls match prototype"])

	var query_ok := true
	var counts: Array = d["spatial_counts"]
	for i in d["spatial_queries"].size():
		var q: Array = d["spatial_queries"][i]
		if city["obstacles"].query(q[0], q[1], q[2], q[3]).size() != int(counts[i]):
			query_ok = false
	out.append([query_ok, "spatial index returns the same boxes as the prototype for %d sample queries" % counts.size()])

	var nav: Dictionary = city["nav"]
	var nav_ref: Dictionary = d["nav"]
	out.append([nav["w"] == int(nav_ref["w"]) and nav["h"] == int(nav_ref["h"]), "city nav grid dimensions match prototype"])
	out.append([_mask_total(nav["blocked"]) == int(nav_ref["blocked"]), "city nav grid blocked cell count matches prototype"])
	out.append([_mask_total(city["reach"]) == int(nav_ref["reach"]), "reachable cell count from the city centre matches prototype"])

	var ps_index := _first_mismatch(city["player_spawns"], d["player_spawns"])
	out.append([ps_index < 0, "player spawns match prototype (%d areas); first mismatch index %d" % [d["player_spawns"].size(), ps_index]])

	var es_index := _first_mismatch(_v2_dicts(city["enemy_spawns"]), d["enemy_spawns"])
	out.append([es_index < 0, "enemy spawns match prototype (%d points); first mismatch index %d" % [d["enemy_spawns"].size(), es_index]])

	var pk_index := _first_mismatch(city["pickup_specs"], d["pickups"])
	out.append([pk_index < 0, "pickups match prototype (%d points, alternating AMMO and MEDKIT); first mismatch index %d" % [d["pickups"].size(), pk_index]])

	return out
