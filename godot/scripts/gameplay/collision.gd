extends RefCounted
class_name GameCollision
## Pure collision helpers ported from src/game/collision.js (Three.js prototype 0.6.0-dev).
## Boxes are Dictionaries {x, z, halfX, halfZ, height}, axis-aligned, standing on y = 0.
## Ray results use -1.0 for "no hit" (the JS version returned null).

static func box_hits_circle(x: float, z: float, r: float, b: Dictionary) -> bool:
	return absf(x - b["x"]) < b["halfX"] + r and absf(z - b["z"]) < b["halfZ"] + r


static func collides_any(x: float, z: float, r: float, boxes: Array) -> bool:
	for b in boxes:
		if box_hits_circle(x, z, r, b):
			return true
	return false


## Axis-separated move so the mover slides along walls. Returns the new position as Vector2(x, z).
static func move_with_collision(x: float, z: float, dx: float, dz: float, r: float, boxes: Array, bound: float) -> Vector2:
	var nx := x
	var nz := z
	var tx := x + dx
	if not collides_any(tx, z, r, boxes):
		nx = clampf(tx, -bound, bound)
	var tz := z + dz
	if not collides_any(nx, tz, r, boxes):
		nz = clampf(tz, -bound, bound)
	return Vector2(nx, nz)


## Slab ray/box test. d must be normalised. Returns distance along the ray, or -1.0 for no hit.
static func ray_box_distance(o: Vector3, d: Vector3, b: Dictionary, max_dist: float) -> float:
	var mn := [b["x"] - b["halfX"], 0.0, b["z"] - b["halfZ"]]
	var mx := [b["x"] + b["halfX"], b["height"], b["z"] + b["halfZ"]]
	var oa := [o.x, o.y, o.z]
	var da := [d.x, d.y, d.z]
	var tmin := 0.0
	var tmax := max_dist
	for i in 3:
		if absf(da[i]) < 1e-9:
			if oa[i] < mn[i] or oa[i] > mx[i]:
				return -1.0
		else:
			var t1: float = (mn[i] - oa[i]) / da[i]
			var t2: float = (mx[i] - oa[i]) / da[i]
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return -1.0
	return tmin


## Nearest hit distance across all boxes, or -1.0 for no hit.
static func nearest_box_hit(o: Vector3, d: Vector3, boxes: Array, max_dist: float) -> float:
	var best := -1.0
	for b in boxes:
		var t := ray_box_distance(o, d, b, max_dist)
		if t >= 0.0 and (best < 0.0 or t < best):
			best = t
	return best
