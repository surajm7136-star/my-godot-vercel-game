extends Control
class_name TouchButton
## Multi-touch safe on-screen button. Holds an InputMap action while a finger is down.
## Uses raw touch events instead of Godot's GUI buttons, because GUI buttons only
## respond to the first finger when touch is emulated as mouse input.

@export var action_name: StringName = &"jump"
@export var label: String = "JUMP"

var _finger: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("touch_buttons")


func is_held() -> bool:
	return _finger != -1


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		if _finger != -1:
			_finger = -1
			GameInput.release_action(action_name)
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and get_global_rect().has_point(event.position):
			_finger = event.index
			GameInput.press_action(action_name)
			queue_redraw()
		elif not event.pressed and event.index == _finger:
			_finger = -1
			GameInput.release_action(action_name)
			queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	var radius := minf(size.x, size.y) * 0.5
	var fill := Color(1, 1, 1, 0.6) if is_held() else Color(1, 1, 1, 0.35)
	draw_circle(centre, radius, fill)
	draw_arc(centre, radius, 0.0, TAU, 40, Color(1, 1, 1, 0.95), 4.0)
	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var text_pos := Vector2(0.0, centre.y + font_size * 0.35)
	draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(1, 1, 1, 0.9))
