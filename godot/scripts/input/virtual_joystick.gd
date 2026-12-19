extends Control
class_name VirtualJoystick
## Left-side virtual joystick. Writes a shaped direction into GameInput.touch_move.
## Multi-touch safe: it only tracks the finger that pressed inside its rectangle.
## The base is fixed at the rectangle centre (not floating), which is easier to learn.

@export var radius: float = 90.0
@export var deadzone: float = 0.15

var _finger: int = -1
var _knob_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Pure helper: converts a pixel offset from the centre into a stick vector.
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


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and get_global_rect().has_point(event.position):
			_finger = event.index
			_update(event.position)
		elif not event.pressed and event.index == _finger:
			_finger = -1
			_knob_offset = Vector2.ZERO
			GameInput.touch_move = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == _finger:
		_update(event.position)


func _update(pos: Vector2) -> void:
	_knob_offset = (pos - get_global_rect().get_center()).limit_length(radius)
	GameInput.touch_move = shape_input(_knob_offset, radius, deadzone)
	queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	draw_circle(centre, radius, Color(1, 1, 1, 0.15))
	draw_arc(centre, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
	draw_circle(centre + _knob_offset, radius * 0.4, Color(1, 1, 1, 0.45))
