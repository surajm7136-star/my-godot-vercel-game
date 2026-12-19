extends CanvasLayer
class_name GameUI
## Root of all UI: HUD, touch overlay, pause menu and settings menu. Owns pause state.
## Runs in PROCESS_MODE_ALWAYS so it keeps working while the game tree is paused.

var hud: HUD
var touch: TouchControls
var pause_menu: PauseMenu
var settings_menu: SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	hud = HUD.new()
	add_child(hud)

	touch = TouchControls.new()
	add_child(touch)

	settings_menu = SettingsMenu.new()
	settings_menu.visible = false
	add_child(settings_menu)

	pause_menu = PauseMenu.new()
	pause_menu.visible = false
	add_child(pause_menu)

	pause_menu.resume_requested.connect(resume)
	pause_menu.settings_requested.connect(_show_settings)
	pause_menu.quit_requested.connect(_quit)
	settings_menu.back_requested.connect(_show_pause)


func _process(_delta: float) -> void:
	# Polled rather than read from _unhandled_input, so touch pause (which uses
	# Input.action_press and emits no InputEvent) works too.
	if Input.is_action_just_pressed("pause"):
		toggle_pause()


func _unhandled_input(event: InputEvent) -> void:
	# Desktop only: clicking the game captures the mouse for camera control.
	if get_tree().paused or not GameInput.should_capture_mouse():
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func toggle_pause() -> void:
	if get_tree().paused:
		resume()
	else:
		pause()


func pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_pause()


func resume() -> void:
	get_tree().paused = false
	pause_menu.visible = false
	settings_menu.visible = false
	if GameInput.should_capture_mouse():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _show_pause() -> void:
	settings_menu.visible = false
	pause_menu.visible = true


func _show_settings() -> void:
	pause_menu.visible = false
	settings_menu.visible = true


func _quit() -> void:
	GameSettings.save_settings()
	get_tree().quit()
