extends RefCounted
class_name BuildingInterior
## One-storey enterable room for a city building box. Pure geometry: plan() returns part dictionaries and
## city_view turns them into meshes and colliders.
## Each building gets one doorway on a side that faces walkable ground (door_side). Walls are 0.3 m thick,
## the doorway is 2.0 m wide and 2.4 m high, and the room is at most 4 m tall. Taller buildings keep a solid cap above it.
## Each room that is wide enough has a window on each wall without the doorway: a closed glass pane, 1.2 m wide.
## Not yet: stairs and a second floor, several rooms, doors that open and close, NPCs going inside.
## Nav still treats buildings as solid, so NPCs never enter.

const WALL_T := 0.3
const ROOM_H := 4.0
const SLAB := 0.2
const DOOR_W := 2.0
const DOOR_H := 2.4
const MIN_HEIGHT := 3.0
const MIN_HALF := 1.2  # thinner buildings cannot fit a doorway, so they stay solid
const MIN_HALF_FURNISHED := 1.5
const MIN_HALF_BED := 2.5
const WINDOW_W := 1.2
const WINDOW_SILL := 1.0
const WINDOW_TOP := 2.2
const MIN_HALF_WINDOW := 1.5
const PROBE := 2.5

## Outward normals for sides 0 (+Z), 1 (-Z), 2 (+X), 3 (-X).
const SIDE_NORMALS := [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]


## Returns the first side whose outside point (PROBE metres out) is walkable, or -1 if none is.
static func door_side(o: Dictionary, nav: Dictionary, reach: PackedByteArray) -> int:
	if reach.is_empty():
		return -1
	var x: float = o["x"]
	var z: float = o["z"]
	var hx: float = o["halfX"]
	var hz: float = o["halfZ"]
	for s in 4:
		var n: Vector2 = SIDE_NORMALS[s]
		if GameNavGrid.mask_has(nav, reach, x + n.x * (hx + PROBE), z + n.y * (hz + PROBE)):
			return s
	return -1


## Parts for one enterable building with its doorway on `side`. Returns [] when the building cannot be entered.
## Each part: {kind, cx, y0, cz, w, h, d}. Kinds: wall, lintel, ceiling, cap, floor (visual only), furniture.
static func plan(o: Dictionary, side: int) -> Array:
	var parts: Array = []
	var height: float = o["height"]
	var x: float = o["x"]
	var z: float = o["z"]
	var hx: float = o["halfX"]
	var hz: float = o["halfZ"]
	if side < 0 or side > 3 or height < MIN_HEIGHT or minf(hx, hz) < MIN_HALF:
		return parts
	var room_h := minf(height, ROOM_H)
	var wall_top := room_h - SLAB
	for s in 4:
		var along_x := s < 2
		var sign_v: float = 1.0 if s % 2 == 0 else -1.0
		var line: float
		var centre: float
		var half: float
		if along_x:
			line = z + sign_v * (hz - WALL_T / 2.0)
			centre = x
			half = hx
		else:
			line = x + sign_v * (hx - WALL_T / 2.0)
			centre = z
			half = hz
		if s != side and half >= MIN_HALF_WINDOW:
			_window(parts, along_x, line, centre, half, wall_top)
		else:
			_wall(parts, along_x, line, centre, half, s == side, wall_top)
	# Floor is visual only: the ground collider already sits under it, so there is no lip to climb.
	parts.append(_part("floor", x, 0.07, z, hx * 2.0, 0.02, hz * 2.0))
	parts.append(_part("ceiling", x, room_h - SLAB, z, hx * 2.0, SLAB, hz * 2.0))
	if height > ROOM_H:
		parts.append(_part("cap", x, room_h, z, hx * 2.0, height - room_h, hz * 2.0))
	if minf(hx, hz) >= MIN_HALF_FURNISHED:
		parts.append(_part("furniture", x, 0.0, z, 1.2, 0.75, 0.8))
		parts.append(_part("furniture", x, 0.0, z - 0.8, 0.45, 0.45, 0.45))
		parts.append(_part("furniture", x, 0.0, z + 0.8, 0.45, 0.45, 0.45))
	if minf(hx, hz) >= MIN_HALF_BED:
		# The bed stands against the wall opposite the doorway.
		var opp := side ^ 1
		if opp < 2:
			parts.append(_part("bed", x, 0.0, z + (hz - WALL_T - 0.5) * (1.0 if opp == 0 else -1.0), 1.6, 0.6, 1.0))
		else:
			parts.append(_part("bed", x + (hx - WALL_T - 0.5) * (1.0 if opp == 2 else -1.0), 0.0, z, 1.0, 0.6, 1.6))
	if minf(hx, hz) >= MIN_HALF_FURNISHED:
		# A shelf on a side wall, or on the far wall when the doorway is on a side wall.
		if side < 2:
			parts.append(_part("shelf", x + hx - WALL_T - 0.25, 0.0, z, 0.5, 1.8, 1.6))
		else:
			parts.append(_part("shelf", x, 0.0, z + hz - WALL_T - 0.25, 1.6, 1.8, 0.5))
	return parts


static func _wall(parts: Array, along_x: bool, line: float, centre: float, half: float, door: bool, wall_top: float) -> void:
	if door:
		var left := half - DOOR_W / 2.0
		var mid := (half + DOOR_W / 2.0) / 2.0
		_segment(parts, "wall", along_x, line, centre - mid, left, 0.0, wall_top)
		_segment(parts, "wall", along_x, line, centre + mid, left, 0.0, wall_top)
		_segment(parts, "lintel", along_x, line, centre, DOOR_W, DOOR_H, wall_top - DOOR_H)
	else:
		_segment(parts, "wall", along_x, line, centre, half * 2.0, 0.0, wall_top)


## Cuts a window into a solid wall: wall beside it, below the sill and above the head, and a glass pane filling the hole.
static func _window(parts: Array, along_x: bool, line: float, centre: float, half: float, wall_top: float) -> void:
	var lo := WINDOW_W / 2.0
	var side_len := half - lo
	var mid := (half + lo) / 2.0
	_segment(parts, "wall", along_x, line, centre - mid, side_len, 0.0, wall_top)
	_segment(parts, "wall", along_x, line, centre + mid, side_len, 0.0, wall_top)
	_segment(parts, "wall", along_x, line, centre, WINDOW_W, 0.0, WINDOW_SILL)
	_segment(parts, "wall", along_x, line, centre, WINDOW_W, WINDOW_TOP, wall_top - WINDOW_TOP)
	_segment(parts, "glass", along_x, line, centre, WINDOW_W, WINDOW_SILL, WINDOW_TOP - WINDOW_SILL)


static func _segment(parts: Array, kind: String, along_x: bool, line: float, mid: float, length: float, y0: float, h: float) -> void:
	if length <= 0.05 or h <= 0.0:
		return
	if along_x:
		parts.append(_part(kind, mid, y0, line, length, h, WALL_T))
	else:
		parts.append(_part(kind, line, y0, mid, WALL_T, h, length))


static func _part(kind: String, cx: float, y0: float, cz: float, w: float, h: float, d: float) -> Dictionary:
	return {"kind": kind, "cx": cx, "y0": y0, "cz": cz, "w": w, "h": h, "d": d}
