extends RefCounted
class_name PureMath
## Pure, stateless helpers. No autoload references, so headless tests can load this file.

## Converts stick input into a world direction relative to the camera.
## input.x = right, input.y = forward. yaw is the camera rig's Y rotation.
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


## Converts a pixel offset from the joystick centre into a stick vector.
## Screen Y points down, so the output y is flipped: pushing up gives +y (forward).
static func shape_input(offset: Vector2, radius_px: float, dead: float) -> Vector2:
	if radius_px <= 0.0:
		return Vector2.ZERO
	var clamped := offset.limit_length(radius_px)
	var magnitude := clamped.length() / radius_px
	if magnitude <= dead:
		return Vector2.ZERO
	var scaled := clamped.normalized() * ((magnitude - dead) / (1.0 - dead))
	return Vector2(scaled.x, -scaled.y)


## Yaw that turns the character model's forward (+Z) toward a ground direction d (x, z).
## Rotating by yaw about Y maps +Z to (sin yaw, 0, cos yaw), so the yaw is atan2(d.x, d.y).
static func facing_yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)
