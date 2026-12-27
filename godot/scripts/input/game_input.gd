extends Node
## Autoload "GameInput". Single entry point for player movement input.
##
## Keyboard and gamepad use InputMap actions registered in code (so project.godot
## has no hand-edited InputMap block). Touch widgets write into touch_move and
## touch_look_delta, and press/release named actions. Gameplay code therefore
## never needs to know whether input came from a touchscreen or a keyboard.

## Actions that exist only on touch screens (the car pedals and the camera view button).
const TOUCH_ONLY_ACTIONS := [&"drive_gas", &"drive_brake", &"camera_view"]

const KEY_BINDINGS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"sprint": [KEY_SHIFT],
	"crouch": [KEY_C],
	"prone": [KEY_Z],
	"interact": [KEY_E],
	"fire": [KEY_F],
	"reload": [KEY_R],
	"weapon_1": [KEY_1],
	"weapon_2": [KEY_2],
	"weapon_3": [KEY_3],
	"weapon_next": [KEY_Q],
	"drop_weapon": [KEY_X],
	"pause": [KEY_ESCAPE],
}

## Virtual stick from the touch joystick. x = right, y = forward, each -1..1.
var touch_move: Vector2 = Vector2.ZERO
## Pixels dragged on the touch look area since the camera last consumed them.
var touch_look_delta: Vector2 = Vector2.ZERO
## Diagnostics: how many finger-down events reached the game. Shown in the HUD.
var touch_press_count: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_actions()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		touch_press_count += 1


func _register_actions() -> void:
	for action_name in TOUCH_ONLY_ACTIONS:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
	for action_name in KEY_BINDINGS:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for keycode in KEY_BINDINGS[action_name]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action_name, event)


## Keyboard plus touch stick, combined and clamped. x = right, y = forward, length <= 1.
func get_move_vector() -> Vector2:
	var keys := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	return (keys + touch_move).limit_length(1.0)


## Used by touch buttons to hold an action (for example "jump" or "sprint").
func press_action(action: StringName) -> void:
	Input.action_press(action)


func release_action(action: StringName) -> void:
	Input.action_release(action)


## True only for native desktop builds with a mouse. Web and touch devices never capture
## the mouse: browsers show a pointer-lock banner and it breaks touch play.
func should_capture_mouse() -> bool:
	return not (OS.has_feature("web") or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())


## Returns accumulated look drag in pixels and clears it.
func consume_touch_look() -> Vector2:
	var delta := touch_look_delta
	touch_look_delta = Vector2.ZERO
	return delta
