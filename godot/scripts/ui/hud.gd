extends Label
class_name HUD
## Top-left diagnostics: FPS, frame time, draw calls, locomotion state, and ammo.
## Refreshes four times per second to keep its own cost negligible.

var _state_text: String = "idle"
var _ammo_text: String = ""
var _health_text: String = ""
var _refresh_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(16.0, 12.0)
	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 6)


func set_locomotion(state: StringName) -> void:
	_state_text = String(state)


func set_ammo(ammo_line: String) -> void:
	_ammo_text = ammo_line


func set_health(health_line: String) -> void:
	_health_text = health_line


func _process(delta: float) -> void:
	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = 0.25
	var stats := PerformanceMonitor.snapshot()
	var view := get_viewport().get_visible_rect().size
	text = "FPS %d  |  %.1f ms  |  draw calls %d\nState: %s\nweb=%s mobile=%s touch=%s\ntaps=%d  view=%dx%d\n%s\n%s" % [
		stats["fps"], stats["frame_ms"], stats["draw_calls"], _state_text,
		OS.has_feature("web"), OS.has_feature("mobile"), DisplayServer.is_touchscreen_available(),
		GameInput.touch_press_count, view.x, view.y, _ammo_text, _health_text
	]
