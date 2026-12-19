extends Control
class_name TouchControls
## Builds the touch overlay: joystick (bottom left), camera drag area (right half),
## jump and sprint (bottom right), interact placeholder, and pause (top right).
## Layout is authored in the 1280x720 reference space. The stretch mode
## (canvas_items + expand) scales it to each phone's screen; anchors keep it on the edges.

@export var force_visible: bool = false  ## Set true to preview the layout on desktop.

const MARGIN := 40.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = force_visible or DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_build()


func _build() -> void:
	var look := TouchLookArea.new()
	_stretch(look, 0.45, 0.0, 1.0, 1.0)
	add_child(look)

	var stick := VirtualJoystick.new()
	stick.radius = 90.0
	_anchor_box(stick, 0.0, 1.0, MARGIN, -MARGIN - 200.0, 200.0, 200.0)
	add_child(stick)

	var jump := _make_button(&"jump", "JUMP")
	_anchor_box(jump, 1.0, 1.0, -(MARGIN + 140.0), -(MARGIN + 140.0), 140.0, 140.0)
	add_child(jump)

	var sprint := _make_button(&"sprint", "RUN")
	_anchor_box(sprint, 1.0, 1.0, -(MARGIN + 140.0 + 20.0 + 110.0), -(MARGIN + 110.0), 110.0, 110.0)
	add_child(sprint)

	var interact := _make_button(&"interact", "USE")
	_anchor_box(interact, 1.0, 1.0, -(MARGIN + 90.0), -(MARGIN + 140.0 + 20.0 + 90.0), 90.0, 90.0)
	add_child(interact)

	var pause := _make_button(&"pause", "II")
	_anchor_box(pause, 1.0, 0.0, -(MARGIN + 80.0), 20.0, 80.0, 80.0)
	add_child(pause)


func _make_button(action: StringName, text: String) -> TouchButton:
	var button := TouchButton.new()
	button.action_name = action
	button.label = text
	return button


## Anchors a control to (ax, ay) with a fixed pixel offset and size.
func _anchor_box(ctrl: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float) -> void:
	ctrl.anchor_left = ax
	ctrl.anchor_right = ax
	ctrl.anchor_top = ay
	ctrl.anchor_bottom = ay
	ctrl.offset_left = ox
	ctrl.offset_top = oy
	ctrl.offset_right = ox + w
	ctrl.offset_bottom = oy + h


func _stretch(ctrl: Control, left: float, top: float, right: float, bottom: float) -> void:
	ctrl.anchor_left = left
	ctrl.anchor_top = top
	ctrl.anchor_right = right
	ctrl.anchor_bottom = bottom
	ctrl.offset_left = 0.0
	ctrl.offset_top = 0.0
	ctrl.offset_right = 0.0
	ctrl.offset_bottom = 0.0

