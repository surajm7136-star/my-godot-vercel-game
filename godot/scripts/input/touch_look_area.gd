extends Control
class_name TouchLookArea
## Right-side drag area for camera orbit. Adds drag pixels to GameInput.touch_look_delta.
## Ignores touches that start on a TouchButton, so buttons never rotate the camera.

var _finger: int = -1
var _last_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and get_global_rect().has_point(event.position) and not _over_button(event.position):
			_finger = event.index
			_last_pos = event.position
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger:
		GameInput.touch_look_delta += event.position - _last_pos
		_last_pos = event.position


func _over_button(pos: Vector2) -> bool:
	for button in get_tree().get_nodes_in_group("touch_buttons"):
		if button is Control and button.is_visible_in_tree() and button.get_global_rect().has_point(pos):
			return true
	return false
