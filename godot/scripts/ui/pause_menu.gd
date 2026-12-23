extends Control
class_name PauseMenu
## Full-screen pause overlay. Large buttons so they are easy to tap on a phone.
## Sized from the real view size, not anchors: anchored Controls under a CanvasLayer
## resolved to zero size in the Web build, which hid the menu.
## Quit is hidden on Web builds: get_tree().quit() freezes the page there.

signal resume_requested
signal inventory_requested
signal settings_requested
signal quit_requested

var _dim: ColorRect
var _column: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.0, 0.6)
	add_child(_dim)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 18)
	add_child(_column)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	_column.add_child(title)

	_column.add_child(_make_button("Resume", func(): resume_requested.emit()))
	_column.add_child(_make_button("Inventory", func(): inventory_requested.emit()))
	_column.add_child(_make_button("Settings", func(): settings_requested.emit()))
	if not OS.has_feature("web"):
		_column.add_child(_make_button("Quit", func(): quit_requested.emit()))

	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = view
	_dim.position = Vector2.ZERO
	_dim.size = view
	var wanted := _column.get_combined_minimum_size()
	_column.size = wanted
	_column.position = ((view - wanted) * 0.5).max(Vector2.ZERO)


func _make_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(380.0, 96.0)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(on_pressed)
	return button
