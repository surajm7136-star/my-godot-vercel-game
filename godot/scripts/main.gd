extends Node3D
## Stage 1 entry point. Wires the test level, player, camera rig and UI together.
## Keep this file thin: gameplay belongs in the system scripts it connects.

@onready var level: TestLevel = $TestLevel
@onready var player: PlayerController = $Player
@onready var camera_rig: ThirdPersonCamera = $CameraRig
@onready var ui: GameUI = $UI

## Placeholder enemy positions in front of the spawn point (P2). Not final placement.
const ENEMY_SPAWNS: Array[Vector3] = [Vector3(0, 0, -8), Vector3(4, 0, -12), Vector3(-4, 0, -12)]


var player_health: Dictionary = {}


func _ready() -> void:
	# ?map=city (web) or --map=city (desktop) opens the city view instead. Default is the Stage 1 test level.
	if MapSelect.requested_map() == MapSelect.CITY:
		get_tree().change_scene_to_file.call_deferred("res://scenes/city_view.tscn")
		return
	if MapSelect.requested_map() == MapSelect.VALLEY:
		get_tree().change_scene_to_file.call_deferred("res://scenes/valley_view.tscn")
		return
	player_health = GameHealth.create(Tuning.PLAYER_MAX_HEALTH)
	player.global_position = level.get_spawn_position()
	player.set_camera_rig(camera_rig)
	camera_rig.set_target(player)
	player.locomotion_changed.connect(ui.hud.set_locomotion)
	ui.hud.set_locomotion(player.get_locomotion_state())
	var weapon := WeaponController.new()
	add_child(weapon)
	weapon.setup(camera_rig.camera, player)
	weapon.ammo_changed.connect(ui.hud.set_ammo)
	var nav := GameNavGrid.build(level.obstacles, {"min_x": -Tuning.WORLD_BOUND, "max_x": Tuning.WORLD_BOUND, "min_z": -Tuning.WORLD_BOUND, "max_z": Tuning.WORLD_BOUND})
	for spawn in ENEMY_SPAWNS:
		var enemy := EnemyTarget.new()
		enemy.position = spawn
		add_child(enemy)
		enemy.setup(player, level.obstacles, nav, randf(), randf())
		enemy.attacked_player.connect(_on_enemy_attack)
		weapon.track_enemy(enemy)
	ui.hud.set_health(_health_line())
	if GameInput.should_capture_mouse():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Enemy hits reduce player health. Dying respawns the player at the spawn point with full health.
## This is a placeholder recovery rule, not the final death and respawn design.
func _on_enemy_attack(damage: int) -> void:
	var result: Dictionary = GameHealth.apply_damage(player_health, damage, float(Time.get_ticks_msec()), Tuning.PLAYER_INVULN_MS)
	if result["dead"]:
		GameHealth.heal(player_health, Tuning.PLAYER_MAX_HEALTH)
		player.global_position = level.get_spawn_position()
	ui.hud.set_health(_health_line())


func _health_line() -> String:
	return "HP %d / %d" % [player_health["value"], player_health["max"]]
