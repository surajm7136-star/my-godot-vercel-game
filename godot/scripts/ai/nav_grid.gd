extends RefCounted
class_name GameNavGrid
## Navigation grid and A* ported from src/city/navgrid.js (Three.js prototype 0.6.0-dev).
## A nav grid is a Dictionary: {cell, min_x, min_z, w, h, blocked: PackedByteArray}.
## The port mirrors the JS exactly (heap order, Float32 cost storage, smoothing), so paths match.


static func build(boxes: Array, bounds: Dictionary, cell: float = 2.0, radius: float = 0.7) -> Dictionary:
	var w := int(ceil((bounds["max_x"] - bounds["min_x"]) / cell))
	var h := int(ceil((bounds["max_z"] - bounds["min_z"]) / cell))
	var blocked := PackedByteArray()
	blocked.resize(w * h)
	blocked.fill(0)
	var nav := {"cell": cell, "min_x": bounds["min_x"], "min_z": bounds["min_z"], "w": w, "h": h, "blocked": blocked}
	for b in boxes:
		var ix0 := maxi(0, int(floor((b["x"] - b["halfX"] - radius - nav["min_x"]) / cell)))
		var ix1 := mini(w - 1, int(floor((b["x"] + b["halfX"] + radius - nav["min_x"]) / cell)))
		var iz0 := maxi(0, int(floor((b["z"] - b["halfZ"] - radius - nav["min_z"]) / cell)))
		var iz1 := mini(h - 1, int(floor((b["z"] + b["halfZ"] + radius - nav["min_z"]) / cell)))
		for iz in range(iz0, iz1 + 1):
			for ix in range(ix0, ix1 + 1):
				var cx: float = nav["min_x"] + (ix + 0.5) * cell
				var cz: float = nav["min_z"] + (iz + 0.5) * cell
				if absf(cx - b["x"]) < b["halfX"] + radius and absf(cz - b["z"]) < b["halfZ"] + radius:
					blocked[iz * w + ix] = 1
	return nav


static func cell_of(nav: Dictionary, x: float, z: float) -> Vector2i:
	return Vector2i(floori((x - nav["min_x"]) / nav["cell"]), floori((z - nav["min_z"]) / nav["cell"]))


static func cell_centre(nav: Dictionary, ix: int, iz: int) -> Vector2:
	return Vector2(nav["min_x"] + (ix + 0.5) * nav["cell"], nav["min_z"] + (iz + 0.5) * nav["cell"])


static func in_grid(nav: Dictionary, ix: int, iz: int) -> bool:
	return ix >= 0 and iz >= 0 and ix < nav["w"] and iz < nav["h"]


## Walkable cells reachable from (x, z) by 4-way steps, as one byte per cell (1 = reachable). Ported from reachableMask.
static func reachable_mask(nav: Dictionary, x: float, z: float) -> PackedByteArray:
	var w: int = nav["w"]
	var mask := PackedByteArray()
	mask.resize(w * nav["h"])
	mask.fill(0)
	var s = nearest_walkable(nav, x, z, 6)
	if s == null:
		return mask
	var start := cell_of(nav, s.x, s.y)
	var queue := [start.y * w + start.x]
	mask[queue[0]] = 1
	var head := 0
	while head < queue.size():
		var idx: int = queue[head]
		head += 1
		var cx: int = idx % w
		var cz: int = floori(float(idx) / float(w))
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cx + step.x
			var nz: int = cz + step.y
			if not in_grid(nav, nx, nz):
				continue
			var ni := nz * w + nx
			if mask[ni] == 0 and nav["blocked"][ni] == 0:
				mask[ni] = 1
				queue.append(ni)
	return mask


## True when (x, z) lies in a cell marked in mask.
static func mask_has(nav: Dictionary, mask: PackedByteArray, x: float, z: float) -> bool:
	var c := cell_of(nav, x, z)
	return in_grid(nav, c.x, c.y) and mask[c.y * nav["w"] + c.x] == 1


static func is_walkable(nav: Dictionary, x: float, z: float) -> bool:
	var c := cell_of(nav, x, z)
	return in_grid(nav, c.x, c.y) and nav["blocked"][c.y * nav["w"] + c.x] == 0


## Nearest walkable cell centre within max_ring cells, or null.
static func nearest_walkable(nav: Dictionary, x: float, z: float, max_ring: int = 6) -> Variant:
	var c := cell_of(nav, x, z)
	for r in range(0, max_ring + 1):
		var best: Variant = null
		var bd := INF
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var ix := c.x + dx
				var iz := c.y + dz
				if not in_grid(nav, ix, iz) or nav["blocked"][iz * nav["w"] + ix] != 0:
					continue
				var p := cell_centre(nav, ix, iz)
				var d := (p.x - x) * (p.x - x) + (p.y - z) * (p.y - z)
				if d < bd:
					bd = d
					best = p
		if best != null:
			return best
	return null


## True when the straight segment crosses no blocked cell.
static func line_clear(nav: Dictionary, ax: float, az: float, bx: float, bz: float) -> bool:
	var len := sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az))
	var steps := maxi(1, int(ceil(len / (nav["cell"] * 0.5))))
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		if not is_walkable(nav, ax + (bx - ax) * t, az + (bz - az) * t):
			return false
	return true


class MinHeap:
	var a: Array = []

	func push(k: float, v: int) -> void:
		a.append([k, v])
		var i := a.size() - 1
		while i > 0:
			var p := (i - 1) >> 1
			if a[p][0] <= a[i][0]:
				break
			var tmp = a[p]
			a[p] = a[i]
			a[i] = tmp
			i = p

	func pop() -> int:
		var top = a[0]
		var last = a.pop_back()
		if a.size() > 0:
			a[0] = last
			var i := 0
			while true:
				var m := i
				var l := 2 * i + 1
				var r := l + 1
				if l < a.size() and a[l][0] < a[m][0]:
					m = l
				if r < a.size() and a[r][0] < a[m][0]:
					m = r
				if m == i:
					break
				var tmp = a[m]
				a[m] = a[i]
				a[i] = tmp
				i = m
		return top[1]


## 8-way A*, no corner cutting. Returns waypoints as Array of Vector2 (start excluded), or null.
static func find_path(nav: Dictionary, sx: float, sz: float, gx: float, gz: float, max_expand: int = 40000) -> Variant:
	var s: Variant = nearest_walkable(nav, sx, sz, 3)
	var g: Variant = nearest_walkable(nav, gx, gz, 6)
	if s == null or g == null:
		return null
	var sc := cell_of(nav, s.x, s.y)
	var gc := cell_of(nav, g.x, g.y)
	var W: int = nav["w"]
	var start := sc.y * W + sc.x
	var goal := gc.y * W + gc.x
	if start == goal:
		return [g]
	var total: int = nav["w"] * nav["h"]
	var gs := PackedFloat32Array()
	gs.resize(total)
	gs.fill(INF)
	var from := PackedInt32Array()
	from.resize(total)
	from.fill(-1)
	var closed := PackedByteArray()
	closed.resize(total)
	closed.fill(0)
	var heap := MinHeap.new()
	gs[start] = 0.0
	heap.push(0.0, start)
	var dirs := [[1, 0, 1.0], [-1, 0, 1.0], [0, 1, 1.0], [0, -1, 1.0], [1, 1, 1.4142], [1, -1, 1.4142], [-1, 1, 1.4142], [-1, -1, 1.4142]]
	var expanded := 0
	var found := false
	while heap.a.size() > 0:
		var cur := heap.pop()
		if closed[cur] != 0:
			continue
		closed[cur] = 1
		if cur == goal:
			found = true
			break
		expanded += 1
		if expanded > max_expand:
			return null
		var cx := cur % W
		var cz := cur / W
		for d in dirs:
			var dx: int = d[0]
			var dz: int = d[1]
			var nx := cx + dx
			var nz := cz + dz
			if not in_grid(nav, nx, nz):
				continue
			var ni := nz * W + nx
			if nav["blocked"][ni] != 0 or closed[ni] != 0:
				continue
			if dx != 0 and dz != 0 and (nav["blocked"][cz * W + nx] != 0 or nav["blocked"][nz * W + cx] != 0):
				continue
			var ng: float = gs[cur] + float(d[2])
			if ng < gs[ni]:
				gs[ni] = ng
				from[ni] = cur
				var adx := absi(nx - gc.x)
				var adz := absi(nz - gc.y)
				var h := float(maxi(adx, adz)) + 0.4142 * float(mini(adx, adz))
				heap.push(ng + h, ni)
	if not found:
		return null
	var cells: Array = []
	var c := goal
	while c != -1:
		cells.append(c)
		c = from[c]
	cells.reverse()
	var pts: Array = []
	for cell_index in cells:
		pts.append(cell_centre(nav, cell_index % W, cell_index / W))
	# String-pulling: skip waypoints while the straight line stays clear.
	var out: Array = []
	var anchor := 0
	while anchor < pts.size() - 1:
		var far := anchor + 1
		var j := pts.size() - 1
		while j > anchor + 1:
			if line_clear(nav, pts[anchor].x, pts[anchor].y, pts[j].x, pts[j].y):
				far = j
				break
			j -= 1
		out.append(pts[far])
		anchor = far
	return out
