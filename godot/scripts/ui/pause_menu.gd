extends Control
class_name PauseMenu
## Full-screen pause overlay. Large buttons so they are easy to tap on a phone.

signal resume_requested
signal settings_requested
signal quit_requested


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	column.add_child(title)

	column.add_child(_make_button("Resume", func(): resume_requested.emit()))
	column.add_child(_make_button("Settings", func(): settings_requested.emit()))
	column.add_child(_make_button("Quit", func(): quit_requested.emit()))


func _make_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(380.0, 96.0)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(on_pressed)
	return button
