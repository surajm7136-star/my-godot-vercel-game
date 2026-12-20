extends RefCounted
class_name SpatialIndex
## Uniform-grid index over axis-aligned boxes {x, z, halfX, halfZ}, ported from src/city/spatial.js.
## Lets collision and shots test only nearby boxes instead of every box in the city.

var all: Array = []
var _cell: float = 16.0
var _grid: Dictionary = {}  # Vector2i -> Array of indices into all


static func create(boxes: Array, cell: float = 16.0) -> SpatialIndex:
	var index := SpatialIndex.new()
	index.all = boxes
	index._cell = cell
	for i in boxes.size():
		var b: Dictionary = boxes[i]
		var x0 := floori((b["x"] - b["halfX"]) / cell)
		var x1 := floori((b["x"] + b["halfX"]) / cell)
		var z0 := floori((b["z"] - b["halfZ"]) / cell)
		var z1 := floori((b["z"] + b["halfZ"]) / cell)
		for ix in range(x0, x1 + 1):
			for iz in range(z0, z1 + 1):
				var k := Vector2i(ix, iz)
				if not index._grid.has(k):
					index._grid[k] = []
				index._grid[k].append(i)
	return index


## Boxes whose cells overlap the query rectangle, each returned once.
func query(min_x: float, min_z: float, max_x: float, max_z: float) -> Array:
	var seen := {}
	var out := []
	for ix in range(floori(min_x / _cell), floori(max_x / _cell) + 1):
		for iz in range(floori(min_z / _cell), floori(max_z / _cell) + 1):
			var k := Vector2i(ix, iz)
			if not _grid.has(k):
				continue
			for i in _grid[k]:
				if not seen.has(i):
					seen[i] = true
					out.append(all[i])
	return out
