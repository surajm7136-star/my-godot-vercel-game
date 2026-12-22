extends RefCounted
class_name Effects
## Short-lived visuals: a brass shell thrown out of the gun, and a spark burst where a bullet hits.
## Both are plain boxes and spheres, freed when their tween ends. They need a node in the scene tree.

const SHELL_LIFE := 0.6
const SPARK_LIFE := 0.12


static func shell(parent: Node, from: Vector3, right: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.012, 0.03)
	var mi := _node(mesh, Color(0.85, 0.68, 0.25), false)
	parent.add_child(mi)
	mi.global_position = from
	var side := Vector3(right.x, 0.0, right.z).normalized()
	var apex := from + side * 0.4 + Vector3.UP * 0.5
	var ground := Vector3(from.x + side.x * 0.9, 0.02, from.z + side.z * 0.9)
	var tween := mi.create_tween()
	tween.tween_property(mi, "global_position", apex, 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(mi, "global_position", ground, 0.25).set_ease(Tween.EASE_IN)
	tween.tween_interval(SHELL_LIFE)
	tween.tween_callback(mi.queue_free)


static func sparks(parent: Node, at: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.04
	mesh.height = 0.08
	var mi := _node(mesh, Color(1.0, 0.8, 0.4), true)
	parent.add_child(mi)
	mi.global_position = at
	var tween := mi.create_tween()
	tween.tween_property(mi, "scale", Vector3.ONE * 2.0, SPARK_LIFE)
	tween.tween_callback(mi.queue_free)


static func _node(mesh: Mesh, colour: Color, unshaded: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour
	mi.material_override = mat
	return mi
