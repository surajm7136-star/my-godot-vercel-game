extends Control
class_name SettingsMenu
## Settings screen: graphics, shadows, render scale, sensitivity, volume, Y inversion.
## Each control writes through GameSettings immediately. Back saves to disk.
## Sized from the real view size, not anchors (see pause_menu.gd for why).

signal back_requested

const QUALITY_NAMES := ["Low", "Medium", "High"]

var _dim: ColorRect
var _scroll: ScrollContainer
var _column: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.0, 0.8)
	add_child(_dim)

	# ScrollContainer keeps every control reachable on short phone screens.
	_scroll = ScrollContainer.new()
	add_child(_scroll)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 10)
	_column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_scroll.add_child(_column)

	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	_column.add_child(title)

	_add_option("Graphics quality", "graphics_quality")
	_add_option("Shadow quality", "shadow_quality")
	_add_slider("Resolution scale", "resolution_scale", 0.5, 1.0, 0.05)
	_add_slider("Camera sensitivity", "camera_sensitivity", 0.2, 3.0, 0.1)
	_add_slider("Touch sensitivity", "touch_sensitivity", 0.2, 3.0, 0.1)
	_add_slider("Master volume", "master_volume", 0.0, 1.0, 0.05)
	_add_check("Invert vertical camera", "invert_y")

	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0.0, 96.0)
	back.add_theme_font_size_override("font_size", 28)
	back.pressed.connect(_on_back)
	_column.add_child(back)

	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = view
	_dim.position = Vector2.ZERO
	_dim.size = view
	_scroll.position = Vector2.ZERO
	_scroll.size = view
	_column.custom_minimum_size = Vector2(minf(640.0, view.x - 40.0), 0.0)


func _add_slider(title: String, key: String, lo: float, hi: float, step: float) -> void:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 22)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.custom_minimum_size = Vector2(0.0, 48.0)
	slider.value = float(GameSettings.get_value(key))
	label.text = "%s: %.2f" % [title, slider.value]
	slider.value_changed.connect(_on_slider_changed.bind(key, label, title))
	_column.add_child(label)
	_column.add_child(slider)


func _add_option(title: String, key: String) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 22)
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(0.0, 56.0)
	for option_name in QUALITY_NAMES:
		option.add_item(option_name)
	option.select(int(GameSettings.get_value(key)))
	option.item_selected.connect(_on_option_selected.bind(key))
	_column.add_child(label)
	_column.add_child(option)


func _add_check(title: String, key: String) -> void:
	var check := CheckBox.new()
	check.text = title
	check.custom_minimum_size = Vector2(0.0, 56.0)
	check.add_theme_font_size_override("font_size", 22)
	check.button_pressed = bool(GameSettings.get_value(key))
	check.toggled.connect(_on_toggled.bind(key))
	_column.add_child(check)


func _on_slider_changed(value: float, key: String, label: Label, title: String) -> void:
	GameSettings.set_value(key, value)
	label.text = "%s: %.2f" % [title, value]


func _on_option_selected(index: int, key: String) -> void:
	GameSettings.set_value(key, index)


func _on_toggled(on: bool, key: String) -> void:
	GameSettings.set_value(key, on)


func _on_back() -> void:
	GameSettings.save_settings()
	back_requested.emit()
