extends RefCounted
class_name Tracer
## Bullet streak: a short bright bar that travels from the muzzle to the hit point in about 0.05 s, then goes.
## transform_for() is pure, so its orientation can be tested headless. spawn() needs a node in the scene tree.

const LENGTH := 0.5
const TRAVEL_TIME := 0.05


static func transform_for(from: Vector3, to: Vector3) -> Transform3D:
	var d := to - from
	if d.length() < 0.0001:
		return Transform3D(Basis(), from)
	var dir := d.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	var orientation := Basis.looking_at(-dir, up).scaled(Vector3(1.0, 1.0, LENGTH))
	return Transform3D(orientation, from + dir * LENGTH * 0.5)


static func spawn(parent: Node, from: Vector3, to: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.025, 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.92, 0.55)
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_transform = transform_for(from, to)
	var dir := (to - from).normalized()
	var tween := mi.create_tween()
	tween.tween_property(mi, "global_position", to + dir * LENGTH * 0.5, TRAVEL_TIME)
	tween.tween_callback(mi.queue_free)
