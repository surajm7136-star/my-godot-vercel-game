extends RefCounted
class_name CityMeshBuilder
## Triangle soup builder ported from src/city/meshBuilder.js. Flat shaded. Normals follow the prototype; vertex order is
## reversed for Godot's clockwise front faces.
## Output is plain arrays so a caller can turn them into an ArrayMesh with add_surface_from_arrays.

var positions := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


func triangle_count() -> int:
	return positions.size() / 3


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9:
		return  # degenerate: skip
	n = n.normalized()
	# The prototype's winding is counter-clockwise from the normal side. Godot treats clockwise as front,
	# so the vertices are emitted as a, c, b. The normal still comes from the original order.
	for p in [a, c, b]:
		positions.append(p)
		normals.append(n)
		colors.append(color)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a, b, c, color)
	tri(a, c, d, color)


## Axis-aligned box centred at (cx, cz), standing from y0 up to y0 + h. Side faces always; top and bottom optional.
func box(cx: float, y0: float, cz: float, w: float, h: float, d: float, color: Color, top: bool = true, bottom: bool = false) -> void:
	var x0 := cx - w / 2.0
	var x1 := cx + w / 2.0
	var y1 := y0 + h
	var z0 := cz - d / 2.0
	var z1 := cz + d / 2.0
	quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), color)  # +z
	quad(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), color)  # -z
	quad(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), color)  # +x
	quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), color)  # -x
	if top:
		quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), color)
	if bottom:
		quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), color)


## Horizontal rectangle facing up at height y. Accepts corners in any order.
func floor_rect(xa: float, za: float, xb: float, zb: float, y: float, color: Color) -> void:
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var z0 := minf(za, zb)
	var z1 := maxf(za, zb)
	quad(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), color)


## Adds every rectangle from CityGroundPlan.build(). Each rectangle carries a linear RGB colour array.
func add_ground_rects(rects: Array) -> void:
	for r in rects:
		var c: Array = r["color"]
		floor_rect(r["xa"], r["za"], r["xb"], r["zb"], r["y"], Color(c[0], c[1], c[2]))


## Builds an ArrayMesh from the collected triangles (no indices, one surface).
func to_array_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if positions.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
