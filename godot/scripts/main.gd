extends Node3D
## Stage 1 entry point. Wires the test level, player, camera rig and UI together.
## Keep this file thin: gameplay belongs in the system scripts it connects.

@onready var level: TestLevel = $TestLevel
@onready var player: PlayerController = $Player
@onready var camera_rig: ThirdPersonCamera = $CameraRig
@onready var ui: GameUI = $UI

## Placeholder enemy positions in front of the spawn point (P2). Not final placement.
const ENEMY_SPAWNS: Array[Vector3] = [Vector3(0, 0, -8), Vector3(4, 0, -12), Vector3(-4, 0, -12)]


func _ready() -> void:
	player.global_position = level.get_spawn_position()
	player.set_camera_rig(camera_rig)
	camera_rig.set_target(player)
	player.locomotion_changed.connect(ui.hud.set_locomotion)
	ui.hud.set_locomotion(player.get_locomotion_state())
	var weapon := WeaponController.new()
	add_child(weapon)
	weapon.setup(camera_rig.camera, player)
	weapon.ammo_changed.connect(ui.hud.set_ammo)
	for spawn in ENEMY_SPAWNS:
		var enemy := EnemyTarget.new()
		enemy.position = spawn
		add_child(enemy)
		weapon.track_enemy(enemy)
	if GameInput.should_capture_mouse():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
