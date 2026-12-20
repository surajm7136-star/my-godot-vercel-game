extends StaticBody3D
class_name EnemyTarget
## Enemy agent. Movement and attacks come from the ported AI (scripts/ai/enemy_ai.gd):
## it chases the player through the navigation grid and hits on a cooldown.
## Shots from the weapon reduce its health (scripts/gameplay/health.gd). Placeholder capsule, not a final model.

signal died(enemy: EnemyTarget)
signal attacked_player(damage: int)

var health: Dictionary = {}
var alive: bool = true

var _mesh: MeshInstance3D = null
var _shape: CollisionShape3D = null
var _material: StandardMaterial3D = null
var _ai: Dictionary = {}
var _cfg: Dictionary = {}
var _boxes: Array = []
var _nav: Dictionary = {}
var _player: Node3D = null
var _ai_ready := false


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


## Gives the enemy its target, its solid boxes and the navigation grid. Call once after add_child.
## roll1 and roll2 are random values in [0, 1) that set speed and idle phase.
func setup(player: Node3D, boxes: Array, nav: Dictionary, roll1: float, roll2: float) -> void:
	_player = player
	_boxes = boxes
	_nav = nav
	_cfg = Tuning.enemy_ai_cfg()
	_ai = GameEnemyAI.create_enemy(global_position.x, global_position.z, _cfg, roll1, roll2)
	_ai_ready = true


func _physics_process(delta: float) -> void:
	if not alive or not _ai_ready or _player == null:
		return
	var target := {"x": _player.global_position.x, "z": _player.global_position.z}
	var damage := GameEnemyAI.step_enemy(_ai, target, delta, float(Time.get_ticks_msec()), _boxes, _cfg, Tuning.WORLD_BOUND, _nav)
	global_position = Vector3(_ai["x"], 0.0, _ai["z"])
	rotation.y = _ai["yaw"]
	if damage > 0:
		attacked_player.emit(damage)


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
		_ai["alive"] = false
		if _mesh != null:
			_mesh.visible = false
		if _shape != null:
			_shape.set_deferred("disabled", true)
		died.emit(self)
		return "killed"
	return "hit"
