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
	GameInput.touch_move = PureMath.shape_input(_knob_offset, radius, deadzone)
	queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	draw_circle(centre, radius, Color(1, 1, 1, 0.35))
	draw_arc(centre, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.9), 4.0)
	draw_circle(centre + _knob_offset, radius * 0.4, Color(1, 1, 1, 0.7))
