extends Node3D
class_name TestLevel
## TEMPORARY primitive test environment. Not the production map.
## Builds a ground plane, buildings, a ramp and crates at runtime with a fixed seed,
## so the layout is deterministic and easy to delete when the real city arrives.

const SPAWN_POSITION := Vector3(0.0, 0.3, 10.0)
const HALF_EXTENT := 80.0
const BUILDING_VIEW_DISTANCE := 200.0

## Solid axis-aligned boxes for enemy AI and navigation: {x, z, halfX, halfZ, height}.
var obstacles: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	_add_box(Vector3(0.0, -0.5, 0.0), Vector3(HALF_EXTENT * 2.0, 1.0, HALF_EXTENT * 2.0), Color(0.36, 0.42, 0.33), Vector3.ZERO, 0.0, false)

	for i in 14:
		var size := Vector3(rng.randf_range(4.0, 9.0), rng.randf_range(4.0, 14.0), rng.randf_range(4.0, 9.0))
		var pos := Vector3(rng.randf_range(-55.0, 55.0), size.y * 0.5, rng.randf_range(-55.0, 55.0))
		if _in_spawn_zone(pos):
			continue
		var tint := Color(0.55, 0.52, 0.48).lerp(Color(0.3, 0.32, 0.38), rng.randf())
		_add_box(pos, size, tint, Vector3.ZERO, BUILDING_VIEW_DISTANCE)

	# A tilted slab to test ground detection and walking onto slopes.
	_add_box(Vector3(-10.0, 0.8, -4.0), Vector3(4.0, 0.3, 8.0), Color(0.6, 0.45, 0.3), Vector3(-0.3, 0.0, 0.0), 0.0, false)

	# Crates to test small obstacle collision and jumping onto them.
	for offset in [Vector3(4, 0.5, 2), Vector3(5.2, 0.5, 2.4), Vector3(4.6, 1.5, 2.2)]:
		_add_box(offset, Vector3(1.0, 1.0, 1.0), Color(0.5, 0.36, 0.2))


func get_spawn_position() -> Vector3:
	return SPAWN_POSITION


func _in_spawn_zone(pos: Vector3) -> bool:
	return absf(pos.x) < 6.0 and absf(pos.z - SPAWN_POSITION.z) < 8.0


func _add_box(pos: Vector3, size: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, view_distance: float = 0.0, solid_for_ai: bool = true) -> void:
	if solid_for_ai:
		obstacles.append({"x": pos.x, "z": pos.z, "halfX": size.x * 0.5, "halfZ": size.z * 0.5, "height": size.y})
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation = rot

	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	mesh_instance.material_override = material
	if view_distance > 0.0:
		mesh_instance.visibility_range_end = view_distance

	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape

	body.add_child(mesh_instance)
	body.add_child(shape_node)
	add_child(body)
