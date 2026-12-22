extends CharacterBody3D
class_name PlayerController
## Third-person character controller (CharacterBody3D, physics-based).
## Movement is camera-relative: the camera rig supplies its yaw each physics frame.
## Stances (stand, crouch, prone) and landing recovery come from StanceRules.
## Locomotion states: idle, walk, run, sprint, crouch, prone, jump, fall, land.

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
@export var land_recovery_time: float = 0.2
@export var land_speed_factor: float = 0.5

@onready var model: Node3D = $Model
@onready var collision: CollisionShape3D = $CollisionShape3D

var camera_rig: ThirdPersonCamera = null

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _facing_yaw: float = 0.0
var _state: StringName = &"idle"
var _stance: StringName = StanceRules.STAND
var _applied_stance: StringName = &""
var _was_grounded: bool = true
var _peak_fall: float = 0.0
var _land_timer: float = 0.0


func _ready() -> void:
	# Own copy of the capsule, so changing stance does not change the shared resource.
	collision.shape = (collision.shape as CapsuleShape3D).duplicate()
	_apply_stance(StanceRules.STAND)


func set_camera_rig(rig: ThirdPersonCamera) -> void:
	camera_rig = rig


func get_locomotion_state() -> StringName:
	return _state


func get_stance() -> StringName:
	return _stance


func _physics_process(delta: float) -> void:
	var stick := GameInput.get_move_vector()
	var magnitude := minf(stick.length(), 1.0)
	var yaw: float = camera_rig.get_yaw() if camera_rig != null else 0.0
	var sprinting := Input.is_action_pressed("sprint")

	_stance = StanceRules.next_stance(_stance, Input.is_action_just_pressed("crouch"), Input.is_action_just_pressed("prone"))
	if _stance != _applied_stance:
		_apply_stance(_stance)

	var grounded := is_on_floor()

	# Landing: a hard fall starts a short recovery that slows movement.
	if grounded and not _was_grounded and StanceRules.is_hard_landing(_peak_fall):
		_land_timer = land_recovery_time
	_peak_fall = 0.0 if grounded else maxf(_peak_fall, -velocity.y)
	_was_grounded = grounded
	_land_timer = maxf(0.0, _land_timer - delta)

	var can_sprint := sprinting and _stance == StanceRules.STAND
	var target_speed := PureMath.speed_for(magnitude, can_sprint, walk_speed, run_speed, sprint_speed)
	target_speed *= StanceRules.speed_multiplier(_stance)
	if _land_timer > 0.0:
		target_speed *= land_speed_factor
	var target_velocity := PureMath.camera_relative_direction(stick, yaw) * target_speed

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

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and _stance == StanceRules.STAND:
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


## Sets the capsule height and the model squash for a stance. The capsule keeps its feet at y = 0.
func _apply_stance(stance: StringName) -> void:
	var height := StanceRules.capsule_height(stance)
	var shape := collision.shape as CapsuleShape3D
	shape.height = height
	collision.position.y = height / 2.0
	model.scale.y = StanceRules.model_scale_y(stance)
	_applied_stance = stance


func _update_facing(delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() < 0.2:
		return
	# The character model faces +Z, so PureMath.facing_yaw turns +Z toward the direction of travel.
	var desired := PureMath.facing_yaw(flat)
	_facing_yaw = lerp_angle(_facing_yaw, desired, 1.0 - exp(-turn_speed * delta))
	model.rotation.y = _facing_yaw


func _compute_state(grounded: bool, magnitude: float, sprinting: bool) -> StringName:
	if not grounded:
		return &"jump" if velocity.y > 0.0 else &"fall"
	if _land_timer > 0.0:
		return &"land"
	if _stance == StanceRules.PRONE:
		return &"prone"
	if _stance == StanceRules.CROUCH:
		return &"crouch"
	if magnitude < 0.05:
		return &"idle"
	if magnitude < 0.5:
		return &"walk"
	return &"sprint" if sprinting else &"run"


func _set_state(new_state: StringName) -> void:
	if new_state != _state:
		_state = new_state
		locomotion_changed.emit(_state)
