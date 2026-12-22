extends Control
class_name TouchControls
## Builds the touch overlay: joystick (bottom left), camera drag area (right 55%),
## jump and sprint (bottom right), interact placeholder, and pause (top right).
##
## Layout is computed from the real viewport size and recomputed on resize.
## Controls use explicit position and size, not anchors, because anchored layout
## left the overlay invisible in the Web build on a portrait phone.

const MARGIN := 40.0

var _look: TouchLookArea
var _stick: VirtualJoystick
var _jump: TouchButton
var _sprint: TouchButton
var _use: TouchButton
var _pause: TouchButton
var _fire: TouchButton
var _reload: TouchButton
var _crouch: TouchButton
var _prone: TouchButton
var _wpn: TouchButton
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	_build()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _build() -> void:
	_look = TouchLookArea.new()
	add_child(_look)

	_stick = VirtualJoystick.new()
	_stick.radius = 90.0
	add_child(_stick)

	_jump = _make_button(&"jump", "JUMP")
	_sprint = _make_button(&"sprint", "RUN")
	_use = _make_button(&"interact", "USE")
	_pause = _make_button(&"pause", "II")
	_fire = _make_button(&"fire", "FIRE")
	_reload = _make_button(&"reload", "R")
	_crouch = _make_button(&"crouch", "CROUCH")
	_prone = _make_button(&"prone", "PRONE")
	_wpn = _make_button(&"weapon_next", "WPN")

	_label = Label.new()
	_label.text = "touch controls: on"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)


func _make_button(action: StringName, text: String) -> TouchButton:
	var button := TouchButton.new()
	button.action_name = action
	button.label = text
	add_child(button)
	return button


## Recomputes every control's rectangle from the current view size.
func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = view

	_place(_look, Vector2(view.x * 0.45, 0.0), Vector2(view.x * 0.55, view.y))
	_place(_stick, Vector2(MARGIN, view.y - MARGIN - 200.0), Vector2(200.0, 200.0))
	_place(_jump, Vector2(view.x - MARGIN - 140.0, view.y - MARGIN - 140.0), Vector2(140.0, 140.0))
	_place(_sprint, Vector2(view.x - MARGIN - 140.0 - 20.0 - 110.0, view.y - MARGIN - 110.0), Vector2(110.0, 110.0))
	_place(_use, Vector2(view.x - MARGIN - 90.0, view.y - MARGIN - 140.0 - 20.0 - 90.0), Vector2(90.0, 90.0))
	_place(_pause, Vector2(view.x - MARGIN - 80.0, 20.0), Vector2(80.0, 80.0))
	_place(_fire, Vector2(view.x - MARGIN - 140.0 - 20.0 - 110.0 - 20.0 - 130.0, view.y - MARGIN - 130.0), Vector2(130.0, 130.0))
	_place(_reload, Vector2(view.x - MARGIN - 140.0 - 20.0 - 110.0 - 20.0 - 130.0, view.y - MARGIN - 270.0), Vector2(90.0, 90.0))
	_place(_crouch, Vector2(view.x - MARGIN - 140.0 - 20.0 - 110.0 + 10.0, view.y - MARGIN - 110.0 - 20.0 - 90.0), Vector2(90.0, 90.0))
	_place(_prone, Vector2(view.x - MARGIN - 140.0 - 20.0 - 110.0 - 20.0 - 130.0, view.y - MARGIN - 130.0 - 20.0 - 90.0), Vector2(90.0, 90.0))
	_place(_wpn, Vector2(MARGIN, view.y - MARGIN - 200.0 - 20.0 - 90.0), Vector2(90.0, 90.0))
	_label.position = Vector2(MARGIN, view.y - 34.0)


func _place(ctrl: Control, pos: Vector2, sz: Vector2) -> void:
	ctrl.position = pos
	ctrl.size = sz
