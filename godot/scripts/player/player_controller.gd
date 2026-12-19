extends CharacterBody3D
class_name PlayerController
## Third-person character controller (CharacterBody3D, physics-based).
## Movement is camera-relative: the camera rig supplies its yaw each physics frame.
## Stage 1 uses a capsule placeholder. Replace the Model child with a rigged character later.

signal locomotion_changed(state: StringName)

@export var walk_speed: float = 2.5
@export var run_speed: float = 5.5
@export var sprint_speed: float = 8.5
@export var ground_acceleration: float = 14.0
@export var air_acceleration: float = 4.0
@export var jump_velocity: float = 5.0
@export var fall_gravity_multiplier: float = 1.4
@export var turn_speed: float = 12.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@onready var model: Node3D = $Model

var camera_rig: ThirdPersonCamera = null

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _facing_yaw: float = 0.0
var _state: StringName = &"idle"


## Converts stick input into a world direction relative to the camera.
## input.x = right, input.y = forward. Pure function, unit-tested in tests/.
static func camera_relative_direction(input: Vector2, yaw: float) -> Vector3:
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var dir := right * input.x + forward * input.y
	if dir.length_squared() < 0.000001:
		return Vector3.ZERO
	return dir.normalized()


## Maps stick magnitude and sprint state to a target ground speed.
static func speed_for(magnitude: float, sprinting: bool, walk: float, run: float, sprint: float) -> float:
	if magnitude < 0.05:
		return 0.0
	if magnitude < 0.5:
		return walk
	return sprint if sprinting else run


func set_camera_rig(rig: ThirdPersonCamera) -> void:
	camera_rig = rig


func get_locomotion_state() -> StringName:
	return _state


func _physics_process(delta: float) -> void:
	var stick := GameInput.get_move_vector()
	var magnitude := minf(stick.length(), 1.0)
	var yaw: float = camera_rig.get_yaw() if camera_rig != null else 0.0
	var sprinting := Input.is_action_pressed("sprint")

	var target_speed := speed_for(magnitude, sprinting, walk_speed, run_speed, sprint_speed)
	var target_velocity := camera_relative_direction(stick, yaw) * target_speed

	var grounded := is_on_floor()

	# Coyote time: a short grace window to jump after walking off a ledge.
	if grounded:
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta

	# Jump buffer: remembers a jump press made slightly before landing.
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer -= delta

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	if not grounded:
		var gravity_scale := fall_gravity_multiplier if velocity.y < 0.0 else 1.0
		velocity.y -= _gravity * gravity_scale * delta

	var accel := ground_acceleration if grounded else air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).lerp(target_velocity, 1.0 - exp(-accel * delta))
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	move_and_slide()

	_update_facing(delta)
	_set_state(_compute_state(is_on_floor(), magnitude, sprinting))


func _update_facing(delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() < 0.2:
		return
	# Godot forward is -Z, so the yaw that faces direction d is atan2(-d.x, -d.z).
	var desired := atan2(-velocity.x, -velocity.z)
	_facing_yaw = lerp_angle(_facing_yaw, desired, 1.0 - exp(-turn_speed * delta))
	model.rotation.y = _facing_yaw


func _compute_state(grounded: bool, magnitude: float, sprinting: bool) -> StringName:
	if not grounded:
		return &"air"
	if magnitude < 0.05:
		return &"idle"
	if magnitude < 0.5:
		return &"walk"
	return &"sprint" if sprinting else &"run"


func _set_state(new_state: StringName) -> void:
	if new_state != _state:
		_state = new_state
		locomotion_changed.emit(_state)
