extends RefCounted
class_name CityGenerator
## Builds the playable city data (buildings, props, collision index, nav grid, spawns, pickups, zones),
## ported from src/city/generate.js. Pure data: no nodes, no rendering. Rendering is a later milestone.

const WALL := 4.0  # perimeter wall thickness


static func generate(rng: SeededRng) -> Dictionary:
	var blocks := CityLayout.all_blocks()

	# Buildings first (block order), then props, then the random spawns, so the draw order matches the prototype.
	var buildings := []
	var building_boxes := []
	for b in blocks:
		for spec in BuildingPlanner.plan_block(b, rng, buildings.size()):
			buildings.append(spec)
			building_boxes.append(BuildingPlanner.to_obstacle(spec))
	var placed := PropPlacer.place(blocks, rng)

	var e := CityLayout.BOUND + WALL / 2.0  # perimeter wall centre line
	var l := CityLayout.BOUND * 2.0 + WALL * 2.0
	var walls := [
		_wall(0.0, -e, l / 2.0, WALL / 2.0), _wall(0.0, e, l / 2.0, WALL / 2.0),
		_wall(-e, 0.0, WALL / 2.0, l / 2.0), _wall(e, 0.0, WALL / 2.0, l / 2.0),
	]
	var obstacle_list: Array = building_boxes + placed["solid"] + walls
	var obstacles := SpatialIndex.create(obstacle_list, 16.0)
	var bounds := {
		"min_x": -CityLayout.BOUND - 2.0, "max_x": CityLayout.BOUND + 2.0,
		"min_z": -CityLayout.BOUND - 2.0, "max_z": CityLayout.BOUND + 2.0,
	}
	var nav := GameNavGrid.build(obstacle_list, bounds, 2.0, 0.7)
	var reach := GameNavGrid.reachable_mask(nav, CityLayout.line_coord(3), CityLayout.line_coord(3))

	# Player spawns: one near the middle of each of eight areas, snapped to reachable ground.
	var targets := [[2, 2], [4, 1], [1, 3], [0, 0], [5, 1], [4, 4], [3, 5], [1, 5]]
	var player_spawns := []
	for t in targets:
		var r := CityLayout.block_rect(t[0], t[1])
		var p = GameNavGrid.nearest_walkable(nav, r["cx"] - 1.0, r["cz"] + 8.0, 40)
		if p != null and GameNavGrid.mask_has(nav, reach, p.x, p.y):
			player_spawns.append({
				"x": p.x, "z": p.y, "yaw": atan2(-p.x, -p.y), "area": "%d,%d" % [t[0], t[1]],
			})

	var enemy_spawns := _pick_points(rng, nav, reach, player_spawns, 16, 40.0, 45.0)
	var pickup_points := _pick_points(rng, nav, reach, player_spawns, 18, 28.0, 6.0)
	var pickup_specs := []
	for i in pickup_points.size():
		var pt: Vector2 = pickup_points[i]
		pickup_specs.append({"x": pt.x, "z": pt.y, "type": "MEDKIT" if i % 2 == 1 else "AMMO"})

	return {
		"map": "city", "bound": CityLayout.BOUND,
		"buildings": building_boxes, "building_specs": buildings,
		"props": placed["props"], "solid": placed["solid"], "walls": walls,
		"obstacles": obstacles, "obstacle_list": obstacle_list,
		"nav": nav, "reach": reach,
		"enemy_spawns": enemy_spawns, "pickup_specs": pickup_specs, "player_spawns": player_spawns,
		"zones": CityLayout.make_zones(), "blocks": blocks,
	}


static func _wall(x: float, z: float, half_x: float, half_z: float) -> Dictionary:
	return {"x": x, "z": z, "halfX": half_x, "halfZ": half_z, "height": 6.0, "kind": "wall"}


## Random reachable ground points with minimum spacing, away from the player spawns.
## Each try draws two numbers even when rejected, as in the prototype.
static func _pick_points(rng: SeededRng, nav: Dictionary, reach: PackedByteArray, player_spawns: Array, count: int, min_spacing: float, min_from_spawn: float) -> Array:
	var out: Array = []
	var tries := 0
	while out.size() < count and tries < 6000:
		tries += 1
		var rx := (rng.next_float() - 0.5) * 2.0 * (CityLayout.BOUND - 6.0)
		var rz := (rng.next_float() - 0.5) * 2.0 * (CityLayout.BOUND - 6.0)
		if not GameNavGrid.mask_has(nav, reach, rx, rz):
			continue
		var c := GameNavGrid.cell_of(nav, rx, rz)
		var pt := GameNavGrid.cell_centre(nav, c.x, c.y)  # cell centres are guaranteed clear
		var near_spawn := false
		for s in player_spawns:
			if Vector2(s["x"] - pt.x, s["z"] - pt.y).length() < min_from_spawn:
				near_spawn = true
				break
		if near_spawn:
			continue
		var too_close := false
		for p in out:
			if Vector2(p.x - pt.x, p.y - pt.y).length() < min_spacing:
				too_close = true
				break
		if too_close:
			continue
		out.append(pt)
	return out
