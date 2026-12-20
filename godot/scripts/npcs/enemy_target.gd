extends StaticBody3D
class_name EnemyTarget
## P2 placeholder enemy: a stationary red capsule that takes weapon damage and dies.
## It has no AI yet (P4). It is not a final character model.
## Health comes from the ported GameHealth rules. Shots that hit a wall never reach it,
## because the physics ray returns the nearest collider.

signal died(enemy: EnemyTarget)

var health: Dictionary = {}
var alive: bool = true

var _mesh: MeshInstance3D = null
var _shape: CollisionShape3D = null
var _material: StandardMaterial3D = null


func _init() -> void:
	health = GameHealth.create(Tuning.ENEMY_HEALTH)


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.8, 0.2, 0.2)

	var capsule := CapsuleMesh.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	_mesh = MeshInstance3D.new()
	_mesh.mesh = capsule
	_mesh.material_override = _material
	_mesh.position = Vector3(0.0, 0.9, 0.0)
	add_child(_mesh)

	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	_shape = CollisionShape3D.new()
	_shape.shape = shape
	_shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(_shape)


## Applies damage. Returns "hit", "killed" or "ignored" (already dead).
func take_hit(damage: int) -> String:
	if not alive:
		return "ignored"
	var result: Dictionary = GameHealth.apply_damage(health, damage, 0.0, 0.0)
	if not result["applied"]:
		return "ignored"
	var fraction := float(health["value"]) / float(health["max"])
	if _material != null:
		_material.albedo_color = Color(0.25 + 0.55 * fraction, 0.2 * fraction, 0.2 * fraction)
	if result["dead"]:
		alive = false
		if _mesh != null:
			_mesh.visible = false
		if _shape != null:
			_shape.set_deferred("disabled", true)
		died.emit(self)
		return "killed"
	return "hit"
