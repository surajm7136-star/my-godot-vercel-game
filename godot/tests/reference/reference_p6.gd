extends RefCounted
class_name ReferenceP6
## Checks the ground and road port (roadGeometry.js) against the prototype, rectangle by rectangle.
## Expected values come from p6_ground.json, written by gen_p6.mjs (runs the prototype in Node 22). Do not edit by hand.

const DATA_PATH := "res://tests/reference/p6_ground.json"


## Each entry: [passed: bool, label: String].
static func checks() -> Array:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		return [[false, "prototype ground reference could not be read from " + DATA_PATH]]
	var d = JSON.parse_string(file.get_as_text())
	if not d is Dictionary:
		return [[false, "prototype ground reference is not valid JSON"]]
	var out := []
	var rects := CityGroundPlan.build(CityLayout.all_blocks())
	var ref: Array = d["rects"]

	var first_bad := -1
	for i in mini(rects.size(), ref.size()):
		if not _same_rect(rects[i], ref[i]):
			first_bad = i
			break
	var same_count := rects.size() == ref.size()
	out.append([same_count and first_bad < 0, "all %d ground, lot, sidewalk, asphalt, marking and crosswalk rectangles match roadGeometry.js; first mismatch index %d" % [ref.size(), first_bad]])

	var mb := CityMeshBuilder.new()
	mb.add_ground_rects(rects)
	out.append([mb.triangle_count() == int(d["triangles"]), "ground mesh has %d triangles, as in the prototype" % int(d["triangles"])])

	var all_up := true
	for n in mb.normals:
		if n.y < 0.999:
			all_up = false
			break
	out.append([all_up, "every ground triangle faces up (normal +Y)"])
	return out


static func _same_rect(got: Dictionary, ref: Dictionary) -> bool:
	for k in ["xa", "za", "xb", "zb", "y"]:
		if absf(float(got[k]) - float(ref[k])) > 1e-9:
			return false
	var c: Array = got["color"]
	var rc: Array = ref["color"]
	for i in 3:
		if absf(float(c[i]) - float(rc[i])) > 1e-9:
			return false
	return true
