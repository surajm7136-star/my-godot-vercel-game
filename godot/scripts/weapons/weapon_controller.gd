extends Node
class_name WeaponController
## Connects the ported weapon rules (scripts/gameplay/weapon.gd) to the game.
## F or the FIRE button fires; R or the RELOAD button reloads.
## A shot is a hitscan ray from the camera centre, excluding the player.
## There are no enemies yet, so a shot only counts as an impact on whatever it hits.

signal ammo_changed(text: String)

var impacts: int = 0

var _weapon: Dictionary = {}
var _camera: Camera3D = null
var _player: CollisionObject3D = null
var _status: String = ""


func setup(camera: Camera3D, player: CollisionObject3D) -> void:
	_camera = camera
	_player = player
	_weapon = GameWeapon.create({
		"mag_size": Tuning.WEAPON_MAG_SIZE,
		"start_reserve": Tuning.WEAPON_START_RESERVE,
		"fire_interval_ms": Tuning.WEAPON_FIRE_INTERVAL_MS,
		"reload_ms": Tuning.WEAPON_RELOAD_MS,
	})
	_publish()


func _physics_process(_delta: float) -> void:
	var now := float(Time.get_ticks_msec())
	if Input.is_action_just_pressed("reload"):
		if GameWeapon.start_reload(_weapon, now):
			_status = "RELOADING"
	if GameWeapon.update(_weapon, now) == "reloaded":
		_status = ""
	if Input.is_action_just_pressed("fire"):
		var result := GameWeapon.try_fire(_weapon, now)
		if result == "fired":
			_status = ""
			_shoot()
		elif result == "empty":
			_status = "EMPTY - press R"
	_publish()


func _shoot() -> void:
	if _camera == null:
		return
	var space := _camera.get_world_3d().direct_space_state
	var origin := _camera.global_position
	var direction := -_camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * Tuning.WEAPON_RANGE)
	if _player != null:
		query.exclude = [_player.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		impacts += 1


func _publish() -> void:
	if _weapon.is_empty():
		return
	var status := _status
	if _weapon["reloading"]:
		status = "RELOADING"
	ammo_changed.emit("AMMO %d / %d%s   impacts %d" % [
		_weapon["ammo"], _weapon["reserve"],
		("   " + status) if status != "" else "", impacts,
	])
