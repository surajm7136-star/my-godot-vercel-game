extends RefCounted
class_name CityLayout
## City grid constants and block geometry, ported from src/city/layout.js (Three.js prototype 0.6.0-dev).
## Blocks are plain Dictionaries so they can be compared with the prototype's output.

const BLOCKS := 6
const PITCH := 120.0
const LOCAL := 14.0
const ARTERIAL := 20.0
const SIDEWALK := 4.0
const HALF := 360.0
const CHUNK := 240.0
const BOUND := HALF + ARTERIAL / 2.0 + SIDEWALK  # walkable limit, 374 m

const _ZONE_NAMES := {
	"downtown": ["Meridian Plaza", "Capitol Row", "Glass Quarter", "Landmark Tower"],
	"commercial": ["Market Street", "Arcade Row", "Harbour Mall", "Union Square", "Vine Avenue", "Garment District", "Eastgate", "Westgate"],
	"residential": ["Maple Heights", "Oakridge", "Cedar Court", "Willow Park Homes", "Elm Terrace", "Birchwood", "Pine Hollow", "Lakeview Estates", "Orchard Lane", "Sunset Row", "Fairview", "Hillcrest"],
	"industrial": ["Foundry Yard", "Rail Depot", "Cargo Works", "Tank Farm"],
	"park": ["Central Park", "Riverside Green"],
}
const _MISSIONS := [
	{"name": "Rooftop Rendezvous", "bx": 3, "bz": 2}, {"name": "Warehouse Raid", "bx": 4, "bz": 4}, {"name": "Park Handoff", "bx": 1, "bz": 1},
	{"name": "Apartment Search", "bx": 0, "bz": 4}, {"name": "Mall Standoff", "bx": 1, "bz": 3},
]


static func line_coord(i: int) -> float:
	return -HALF + i * PITCH


static func road_width(i: int) -> float:
	return ARTERIAL if (i == 0 or i == 3 or i == 6) else LOCAL


## Buildable rectangle of block (bx, bz), after roads and sidewalks.
static func block_rect(bx: int, bz: int) -> Dictionary:
	var fx0 := line_coord(bx) + road_width(bx) / 2.0
	var fx1 := line_coord(bx + 1) - road_width(bx + 1) / 2.0
	var fz0 := line_coord(bz) + road_width(bz) / 2.0
	var fz1 := line_coord(bz + 1) - road_width(bz + 1) / 2.0
	var x0 := fx0 + SIDEWALK
	var x1 := fx1 - SIDEWALK
	var z0 := fz0 + SIDEWALK
	var z1 := fz1 - SIDEWALK
	return {
		"bx": bx, "bz": bz, "fx0": fx0, "fx1": fx1, "fz0": fz0, "fz1": fz1,
		"x0": x0, "x1": x1, "z0": z0, "z1": z1,
		"cx": (x0 + x1) / 2.0, "cz": (z0 + z1) / 2.0, "w": x1 - x0, "d": z1 - z0,
	}


static func district_of(bx: int, bz: int) -> String:
	if (bx == 1 and bz == 1) or (bx == 4 and bz == 1):
		return "park"
	if bx >= 2 and bx <= 3 and bz >= 2 and bz <= 3:
		return "downtown"
	if bx >= 4 and bz >= 4:
		return "industrial"
	if bx >= 1 and bx <= 4 and bz >= 1 and bz <= 4:
		return "commercial"
	return "residential"


## All blocks, row by row (bz outer, bx inner), each with a "district" key.
static func all_blocks() -> Array:
	var out := []
	for bz in BLOCKS:
		for bx in BLOCKS:
			var b := block_rect(bx, bz)
			b["district"] = district_of(bx, bz)
			out.append(b)
	return out


static func chunk_of(x: float, z: float) -> Dictionary:
	var n := chunks_per_side()
	var cx := clampi(floori((x + HALF) / CHUNK), 0, n - 1)
	var cz := clampi(floori((z + HALF) / CHUNK), 0, n - 1)
	return {"cx": cx, "cz": cz, "id": cz * n + cx}


static func chunks_per_side() -> int:
	return int(ceil((HALF * 2.0) / CHUNK))


## Exploration zone for every block, plus placeholder mission zones (status "future").
static func make_zones() -> Array:
	var zones := []
	var counters := {}
	for b in all_blocks():
		var district: String = b["district"]
		var names: Array = _ZONE_NAMES[district]
		var n: int = counters.get(district, 0) + 1
		counters[district] = n
		zones.append({
			"id": "zone-%d-%d" % [b["bx"], b["bz"]], "name": names[(n - 1) % names.size()],
			"type": "exploration", "district": district, "x": b["cx"], "z": b["cz"], "r": 48.0,
		})
	for m in _MISSIONS:
		var b := block_rect(m["bx"], m["bz"])
		zones.append({
			"id": "mission-%d-%d" % [m["bx"], m["bz"]], "name": m["name"], "type": "mission", "status": "future",
			"district": district_of(m["bx"], m["bz"]), "x": b["cx"], "z": b["cz"], "r": 30.0,
		})
	return zones
