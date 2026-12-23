extends CanvasLayer
class_name GameUI
## Root of all UI: HUD, touch overlay, minimap, pause menu, settings menu and inventory. Owns pause state.
## Runs in PROCESS_MODE_ALWAYS so it keeps working while the game tree is paused.

var hud: HUD
var touch: TouchControls
var minimap: Minimap
var pause_menu: PauseMenu
var settings_menu: SettingsMenu
var inventory: InventoryMenu

var _player: PlayerController = null
var _weapon: WeaponController = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	hud = HUD.new()
	add_child(hud)

	touch = TouchControls.new()
	add_child(touch)

	minimap = Minimap.new()
	add_child(minimap)

	settings_menu = SettingsMenu.new()
	settings_menu.visible = false
	add_child(settings_menu)

	pause_menu = PauseMenu.new()
	pause_menu.visible = false
	add_child(pause_menu)

	inventory = InventoryMenu.new()
	inventory.visible = false
	add_child(inventory)

	pause_menu.resume_requested.connect(resume)
	pause_menu.inventory_requested.connect(open_inventory)
	pause_menu.settings_requested.connect(_show_settings)
	pause_menu.quit_requested.connect(_quit)
	settings_menu.back_requested.connect(_show_pause)
	inventory.close_requested.connect(close_inventory)
	inventory.appearance_changed.connect(_on_appearance_changed)
	inventory.body_changed.connect(_on_body_changed)
	inventory.freya_outfit_changed.connect(_on_freya_outfit_changed)


## Called by a map view once the player exists. Gives the minimap its map and the inventory its character.
func attach(player: PlayerController, weapon: WeaponController, map_image: Image, bounds: Rect2, markers: Array) -> void:
	_player = player
	_weapon = weapon
	minimap.set_layout(map_image, bounds)
	minimap.set_markers(markers)


func _process(_delta: float) -> void:
	# Polled rather than read from _unhandled_input, so touch pause (which uses
	# Input.action_press and emits no InputEvent) works too.
	if Input.is_action_just_pressed("pause"):
		toggle_pause()
	if _player != null:
		var pos := _player.global_position
		minimap.set_player(Vector2(pos.x, pos.z), (_player.model as Node3D).rotation.y)


func _unhandled_input(event: InputEvent) -> void:
	# I opens or closes the inventory on desktop.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		if inventory.visible:
			close_inventory()
		elif not get_tree().paused:
			open_inventory()
		return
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
	inventory.visible = false
	if GameInput.should_capture_mouse():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func open_inventory() -> void:
	if _player == null:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_menu.visible = false
	settings_menu.visible = false
	inventory.open((_player.model as CharacterModel).appearance, BodyChoice.load_saved(), BodyChoice.load_outfit())


func close_inventory() -> void:
	inventory.visible = false
	resume()


## The inventory changed the character: rebuild the body, then re-attach the guns the rebuild removed.
func _on_appearance_changed(appearance: Dictionary) -> void:
	if _player == null:
		return
	(_player.model as CharacterModel).apply(appearance)
	if _weapon != null:
		_weapon.refresh_model()


## Switches the player between the procedural body and Freya, then re-attaches the guns.
func _on_body_changed(body_id: String) -> void:
	if _player == null:
		return
	var model := _player.model as CharacterModel
	if body_id == BodyChoice.FREYA:
		model.use_scene(load(BodyChoice.FREYA_PATH))
		model.set_scene_outfit(BodyChoice.load_outfit())
	else:
		model.use_procedural()
	if _weapon != null:
		_weapon.refresh_model()


## Freya's outfit style changed in the inventory.
func _on_freya_outfit_changed(style: String) -> void:
	if _player != null:
		(_player.model as CharacterModel).set_scene_outfit(style)


func _show_pause() -> void:
	settings_menu.visible = false
	inventory.visible = false
	pause_menu.visible = true


func _show_settings() -> void:
	pause_menu.visible = false
	settings_menu.visible = true


func _quit() -> void:
	GameSettings.save_settings()
	get_tree().quit()
