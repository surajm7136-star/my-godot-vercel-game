extends RefCounted
class_name ValleyRules
## Pure rules for the river valley map: terrain height, the river channel, displaced rock shapes, cottage stone courses,
## firefly and foliage variation. All functions are deterministic for a given seed, so they can be tested headless.
## Placeholder tuning: the look is set in valley_view.gd and is not yet checked on a device.

const BASE_HEIGHT := 2.0
const RIDGE_MAX := 30.0
const RIDGE_RATE := 0.02
const CARVE_DEPTH := 3.0
const RIVER_WIDTH := 4.0
const TERRAIN_NOISE := 4.0
const ROCK_AMPLITUDE := 0.25


## Integer hash to [0, 1]. Multipliers are kept small enough that the products stay inside a 64-bit int.
static func hash2(ix: int, iz: int, seed_value: int) -> float:
	var h := (ix * 73856093) ^ (iz * 19349663) ^ (seed_value * 83492791)
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h & 0xffff) / 65535.0


static func hash3(ix: int, iy: int, iz: int, seed_value: int) -> float:
	var h := (ix * 73856093) ^ (iy * 2654435761) ^ (iz * 19349663) ^ (seed_value * 83492791)
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h & 0xffff) / 65535.0


## Smooth value noise in 2D, range [0, 1].
static func noise2(x: float, z: float, seed_value: int) -> float:
	var xi := floori(x)
	var zi := floori(z)
	var fx := x - float(xi)
	var fz := z - float(zi)
	var u := fx * fx * (3.0 - 2.0 * fx)
	var v := fz * fz * (3.0 - 2.0 * fz)
	var a := hash2(xi, zi, seed_value)
	var b := hash2(xi + 1, zi, seed_value)
	var c := hash2(xi, zi + 1, seed_value)
	var d := hash2(xi + 1, zi + 1, seed_value)
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)


## Smooth value noise in 3D, range [0, 1]. Used for rock displacement.
static func noise3(p: Vector3, seed_value: int) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var fx := p.x - float(ix)
	var fy := p.y - float(iy)
	var fz := p.z - float(iz)
	var u := fx * fx * (3.0 - 2.0 * fx)
	var v := fy * fy * (3.0 - 2.0 * fy)
	var w := fz * fz * (3.0 - 2.0 * fz)
	var c00 := lerpf(hash3(ix, iy, iz, seed_value), hash3(ix + 1, iy, iz, seed_value), u)
	var c10 := lerpf(hash3(ix, iy + 1, iz, seed_value), hash3(ix + 1, iy + 1, iz, seed_value), u)
	var c01 := lerpf(hash3(ix, iy, iz + 1, seed_value), hash3(ix + 1, iy, iz + 1, seed_value), u)
	var c11 := lerpf(hash3(ix, iy + 1, iz + 1, seed_value), hash3(ix + 1, iy + 1, iz + 1, seed_value), u)
	return lerpf(lerpf(c00, c10, v), lerpf(c01, c11, v), w)


## The river winds left and right as it runs along z.
static func river_x(z: float) -> float:
	return 6.0 * sin(z * 0.05)


## How far the valley wall rises at a given distance from the river centre.
static func ridge(dx: float) -> float:
	return minf(RIDGE_MAX, RIDGE_RATE * dx * dx)


## How deep the river channel is cut at a given distance from the river centre.
static func channel(dx: float) -> float:
	return CARVE_DEPTH * exp(-dx * dx / (2.0 * RIVER_WIDTH * RIVER_WIDTH))


## Terrain height at a world position. A valley with a carved river, rising walls and rolling noise.
static func height(x: float, z: float, seed_value: int) -> float:
	var dx := x - river_x(z)
	var rolling := (noise2(x * 0.05, z * 0.05, seed_value) * 2.0 - 1.0) * TERRAIN_NOISE
	return BASE_HEIGHT + ridge(dx) + rolling - channel(dx)


## A rock is a sphere whose radius changes with direction. The result stays within base * (1 +/- ROCK_AMPLITUDE).
static func rock_radius(dir: Vector3, seed_value: int, base: float) -> float:
	var n := noise3(dir * 2.0, seed_value)
	return base * (1.0 + ROCK_AMPLITUDE * (2.0 * n - 1.0))


## Point on a rock's surface for a latitude row i and longitude column j of a rings x segs grid.
static func rock_point(i: int, j: int, rings: int, segs: int, seed_value: int, base: float) -> Vector3:
	var theta := PI * float(i) / float(rings)
	var phi := TAU * float(j) / float(segs)
	var dir := Vector3(sin(theta) * cos(phi), cos(theta), sin(theta) * sin(phi))
	return dir * rock_radius(dir, seed_value, base)


## Stone block centres for one cottage wall, laid in courses. Odd courses are shifted half a block (running bond).
## Each entry is a Vector3 (x, y, z) at the block's centre, relative to the wall's middle on the ground.
static func cottage_courses(width: float, height_total: float, course_h: float, block_w: float) -> Array:
	var out: Array = []
	var rows := int(height_total / course_h)
	var cols := int(ceili(width / block_w))
	for row in rows:
		var y := course_h * (float(row) + 0.5)
		var shift := block_w * 0.5 if row % 2 == 1 else 0.0
		for col in cols:
			var x := -width * 0.5 + block_w * (float(col) + 0.5) + shift
			if absf(x) <= width * 0.5 + 0.001:
				out.append(Vector3(x, y, 0.0))
	return out


## A bobbing position per firefly, spread inside a square of half-size bound and between 0.5 and 3.5 m high.
static func firefly_position(i: int, bound: float, seed_value: int) -> Vector3:
	var x := (hash2(i, 1, seed_value) * 2.0 - 1.0) * bound
	var z := (hash2(i, 2, seed_value) * 2.0 - 1.0) * bound
	var y := 0.5 + hash2(i, 3, seed_value) * 3.0
	return Vector3(x, y, z)


## Per-plant variation: scale 0.8 to 1.2, a yaw turn, and a tint strength. Different plants get different values.
static func foliage_variant(i: int, seed_value: int) -> Dictionary:
	return {
		"scale": 0.8 + 0.4 * hash2(i, 4, seed_value),
		"yaw": TAU * hash2(i, 5, seed_value),
		"tint": hash2(i, 6, seed_value),
	}


## Water texture scroll offset. Wraps every 1.0, so it can run forever without growing.
static func flow_offset(time_s: float, speed: float) -> float:
	return fposmod(time_s * speed, 1.0)
