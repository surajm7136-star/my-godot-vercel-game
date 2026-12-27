extends Node3D
class_name ThirdPersonCamera
## Third-person camera rig. It sits outside the player so it can smooth its own motion.
## Child layout: SpringArm3D (distance and wall collision) -> Camera3D.
## Orbit sources: mouse (while the cursor is captured), one-finger touch drag,
## and two-finger pinch for zoom. Mouse wheel also zooms on desktop.
##
## Known Stage 1 limitation: with two fingers down, the look area may also rotate.

@export var follow_speed: float = 12.0
@export var pivot_height: float = 1.6
@export var mouse_orbit_speed: float = 0.003
@export var touch_orbit_speed: float = 0.004
@export var elevation_min_deg: float = -10.0
@export var elevation_max_deg: float = 70.0
@export var distance_min: float = 2.0
@export var distance_max: float = 8.0
@export var distance_default: float = 4.5
@export var zoom_step: float = 0.6
@export var zoom_smoothing: float = 8.0
@export var pinch_zoom_speed: float = 0.02

@onready var _arm: SpringArm3D = $SpringArm
@onready var camera: Camera3D = $SpringArm/Camera

var _target: Node3D = null
var _yaw: float = 0.0
var _cockpit := false
var _cockpit_local := Vector3.ZERO
var _elevation: float = deg_to_rad(15.0)
var _distance: float = 4.5
var _distance_goal: float = 4.5
var _touches: Dictionary = {}
var _pinch_last_distance: float = -1.0


func _ready() -> void:
	_distance = distance_default
	_distance_goal = distance_default
	_arm.spring_length = _distance
	camera.make_current()


func set_target(node: Node3D) -> void:
	_target = node
	snap_to_target()


## Jumps the rig to the target without smoothing (use at spawn or after teleports).
func snap_to_target() -> void:
	if _target != null:
		global_position = _target.global_position + Vector3.UP * pivot_height


## Inside view: the camera sits at eye_local (in the target's space) and starts facing the target's nose.
func set_cockpit(on: bool, eye_local: Vector3 = Vector3.ZERO) -> void:
	_cockpit = on
	_cockpit_local = eye_local
	if on and _target != null:
		_yaw = _target.rotation.y


func is_cockpit() -> bool:
	return _cockpit


func get_yaw() -> float:
	return _yaw


func _process(delta: float) -> void:
	var look := GameInput.consume_touch_look()
	if look != Vector2.ZERO:
		_orbit(look, touch_orbit_speed * float(GameSettings.get_value("touch_sensitivity")))

	if _target == null:
		return
	if _cockpit:
		global_position = _target.global_transform * _cockpit_local
		_arm.spring_length = 0.0
		rotation.y = _yaw
		_arm.rotation.x = -_elevation
		return
	var goal := _target.global_position + Vector3.UP * pivot_height
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	_distance = lerpf(_distance, _distance_goal, 1.0 - exp(-zoom_smoothing * delta))
	_arm.spring_length = _distance
	rotation.y = _yaw
	_arm.rotation.x = -_elevation


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_orbit(event.relative, mouse_orbit_speed * float(GameSettings.get_value("camera_sensitivity")))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_by(-zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_by(zoom_step)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
			_pinch_last_distance = -1.0
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() == 2:
			var keys := _touches.keys()
			var distance: float = (_touches[keys[0]] - _touches[keys[1]]).length()
			if _pinch_last_distance > 0.0:
				_zoom_by((_pinch_last_distance - distance) * pinch_zoom_speed)
			_pinch_last_distance = distance


func _orbit(pixels: Vector2, sensitivity: float) -> void:
	var invert := -1.0 if bool(GameSettings.get_value("invert_y")) else 1.0
	_yaw -= pixels.x * sensitivity
	_elevation = clampf(
		_elevation + pixels.y * sensitivity * invert,
		deg_to_rad(elevation_min_deg),
		deg_to_rad(elevation_max_deg)
	)


func _zoom_by(amount: float) -> void:
	_distance_goal = clampf(_distance_goal + amount, distance_min, distance_max)
