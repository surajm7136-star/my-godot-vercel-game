extends Control
class_name InventoryMenu
## Inventory overlay. The Character tab changes face, body, skin, hair, beard and eyes. The Outfit tab sets outfit
## presets and individual clothing pieces. Every choice is applied at once, saved to user:// and emitted for the player.
## Large buttons, sized from the real view size (see PauseMenu). Runs while the game is paused.

signal appearance_changed(appearance: Dictionary)
signal body_changed(body_id: String)
signal freya_outfit_changed(style: String)
signal close_requested

const CHARACTER_FIELDS := ["bodyType", "skinTone", "hairStyle", "hairColor", "eyeColor", "beard", "mustache"]
const OUTFIT_FIELDS := ["top", "topColor", "bottom", "bottomColor", "shoes", "headwear", "headwearColor", "glasses", "backpack", "accessory"]
const TAB_CHARACTER := 0
const TAB_OUTFIT := 1

var _appearance: Dictionary = {}
var _body: String = BodyChoice.PROCEDURAL
var _outfit: String = BodyChoice.ORIGINAL  # Freya's outfit style
var _tab: int = TAB_CHARACTER
var _dim: ColorRect
var _root: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.0, 0.8)
	add_child(_dim)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 12)
	add_child(_root)
	get_viewport().size_changed.connect(_layout)
	_layout()


## Shows the inventory for the appearance the character is wearing now.
func open(appearance: Dictionary, body_id: String, outfit: String) -> void:
	_appearance = CharacterAppearance.sanitize(appearance)
	_body = BodyChoice.resolve(body_id)
	_outfit = BodyChoice.resolve_outfit(outfit)
	visible = true
	_layout()
	_rebuild()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = view
	_dim.position = Vector2.ZERO
	_dim.size = view
	_root.position = Vector2(24.0, 24.0)
	_root.size = view - Vector2(48.0, 48.0)


func _rebuild() -> void:
	for child in _root.get_children():
		child.queue_free()

	var title := _label("INVENTORY", 40)
	_root.add_child(title)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	tabs.add_child(_button("Character", func(): _set_tab(TAB_CHARACTER), _tab == TAB_CHARACTER))
	tabs.add_child(_button("Outfit", func(): _set_tab(TAB_OUTFIT), _tab == TAB_OUTFIT))
	tabs.add_child(_button("Close", func(): close_requested.emit()))
	_root.add_child(tabs)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	if _tab == TAB_CHARACTER:
		_build_character(list)
	else:
		_build_outfit(list)


func _build_character(list: VBoxContainer) -> void:
	list.add_child(_header("Body"))
	var bodies := _flow()
	for id in BodyChoice.available():
		bodies.add_child(_button(BodyChoice.label(id), func(): _choose_body(id), id == _body))
	list.add_child(bodies)
	if _body == BodyChoice.FREYA:
		list.add_child(_note("Freya uses her own look. Choose Procedural to change face, hair and clothes."))
		return

	list.add_child(_header("Face presets"))
	var row := _flow()
	for preset in CharacterSchema.face_presets():
		row.add_child(_button(preset["name"], func(): _commit(InventoryRules.apply_face_preset(_appearance, preset["id"]))))
	list.add_child(row)
	for key in CHARACTER_FIELDS:
		_add_field(list, key)


func _build_outfit(list: VBoxContainer) -> void:
	if _body == BodyChoice.FREYA:
		list.add_child(_header("Freya outfit"))
		var styles := _flow()
		for style in BodyChoice.OUTFITS:
			styles.add_child(_button(BodyChoice.outfit_label(style), func(): _choose_outfit(style), style == _outfit))
		list.add_child(styles)
		list.add_child(_note("Freya's face and hair stay as they are. Choose Procedural in the Character tab to change them."))
		return
	list.add_child(_header("Outfit presets"))
	var row := _flow()
	for preset in CharacterOutfits.presets():
		row.add_child(_button(preset["name"], func(): _commit(InventoryRules.apply_outfit_preset(_appearance, preset["id"]))))
	list.add_child(row)
	for key in OUTFIT_FIELDS:
		_add_field(list, key)


## One field as a row of buttons (enums) or colour swatches (colours). The current value is marked.
func _add_field(list: VBoxContainer, key: String) -> void:
	var field := CharacterSchema.field_by_key(key)
	list.add_child(_header(field["label"]))
	var row := _flow()
	var current = _appearance[key]
	if field["type"] == "color":
		for hex in field["palette"]:
			row.add_child(_swatch(hex, hex == current, func(): _commit(InventoryRules.set_field(_appearance, key, hex))))
	else:
		for option in field["options"]:
			row.add_child(_button(InventoryRules.option_label(option), func(): _commit(InventoryRules.set_field(_appearance, key, option)), option == current))
	list.add_child(row)


func _set_tab(tab: int) -> void:
	_tab = tab
	_rebuild()


func _choose_body(id: String) -> void:
	_body = BodyChoice.resolve(id)
	BodyChoice.save(_body, _outfit)
	body_changed.emit(_body)
	_rebuild()


func _choose_outfit(style: String) -> void:
	_outfit = BodyChoice.resolve_outfit(style)
	BodyChoice.save(_body, _outfit)
	freya_outfit_changed.emit(_outfit)
	_rebuild()


func _commit(next: Dictionary) -> void:
	_appearance = CharacterAppearance.sanitize(next)
	CharacterSave.save_appearance(_appearance)
	appearance_changed.emit(_appearance)
	_rebuild()


func _button(text: String, on_pressed: Callable, selected: bool = false) -> Button:
	var b := Button.new()
	b.text = ("> " if selected else "") + text
	b.custom_minimum_size = Vector2(190.0, 76.0)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(on_pressed)
	return b


func _swatch(hex: int, selected: bool, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(76.0, 76.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color8((hex >> 16) & 255, (hex >> 8) & 255, hex & 255)
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(6 if selected else 2)
	sb.border_color = Color.WHITE if selected else Color(0.1, 0.1, 0.1)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(on_pressed)
	return b


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 10)
	return f


func _header(text: String) -> Label:
	var l := _label(text, 28)
	l.modulate = Color(1.0, 0.85, 0.4)
	return l


func _note(text: String) -> Label:
	var l := _label(text, 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return l


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	return l
