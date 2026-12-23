extends Control
class_name Minimap
## Minimap with the whole map layout and a live position arrow. A tap opens the full-size map; another tap closes it.
## Draws one texture and a few shapes, so it stays cheap on a phone. Sized from the real view size, not anchors.

const CORNER_SIDE := 200.0
const MARGIN := 16.0
const EXPANDED_MARGIN := 24.0
const MOVE_EPS := 0.05
const YAW_EPS := 0.01

var expanded: bool = false
var _texture: Texture2D = null
var _bounds := Rect2()
var _player_pos := Vector2.ZERO
var _player_yaw: float = 0.0
var _has_player: bool = false
var _markers: Array = []  # each entry: {"pos": Vector2 world XZ, "colour": Color}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Joins the touch-button group so the touch look area does not start a camera drag on the map.
	add_to_group("touch_buttons")
	get_viewport().size_changed.connect(_layout)
	_layout()


## The map image covers bounds, given in world metres.
func set_layout(image: Image, bounds: Rect2) -> void:
	_texture = ImageTexture.create_from_image(image)
	_bounds = bounds
	queue_redraw()


func set_markers(markers: Array) -> void:
	_markers = markers
	queue_redraw()


## Called every frame. Redraws only when the player has visibly moved or turned.
func set_player(world_pos: Vector2, yaw: float) -> void:
	if _has_player and world_pos.distance_to(_player_pos) < MOVE_EPS and absf(yaw - _player_yaw) < YAW_EPS:
		return
	_has_player = true
	_player_pos = world_pos
	_player_yaw = yaw
	queue_redraw()


func toggle() -> void:
	expanded = not expanded
	_layout()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var r := MinimapRules.expanded_rect(view, EXPANDED_MARGIN) if expanded else MinimapRules.corner_rect(view, CORNER_SIDE, MARGIN)
	position = r.position
	size = r.size
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Emulated mouse events cover touch taps too, so only the mouse button is handled here.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		toggle()
		accept_event()


func _draw() -> void:
	var frame := Rect2(Vector2.ZERO, size)
	draw_rect(frame, Color(0.05, 0.06, 0.07, 0.85))
	var inner := frame.grow(-3.0)
	if _texture != null:
		draw_texture_rect(_texture, inner, false)
	draw_rect(frame, Color(0.9, 0.9, 0.9, 0.9), false, 2.0)

	for m in _markers:
		var mp: Vector2 = inner.position + MinimapRules.world_to_map(m["pos"], _bounds, inner.size)
		draw_circle(mp, 4.0, m["colour"])

	if _has_player:
		var p: Vector2 = inner.position + MinimapRules.world_to_map(_player_pos, _bounds, inner.size)
		var dir := MinimapRules.facing_dir(_player_yaw)
		draw_line(p, p + dir * 14.0, Color.WHITE, 2.0)
		draw_circle(p, 5.0, Color(1.0, 0.85, 0.2))
		draw_arc(p, 5.0, 0.0, TAU, 16, Color(0.0, 0.0, 0.0, 0.8), 1.5)

	if expanded:
		draw_string(ThemeDB.fallback_font, Vector2(12.0, 26.0), "MAP  -  tap to close", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(8.0, 20.0), "MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 1.0, 1.0, 0.8))
