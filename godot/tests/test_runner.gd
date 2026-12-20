extends SceneTree
## AUTOMATED TESTS for pure logic only: no rendering, no touch hardware, no autoloads.
## Run from the project folder:
##   godot --headless --path . --script res://tests/test_runner.gd
## Exit code 0 = all passed. Exit code 1 = at least one failure.
##
## These tests do NOT prove that the game runs on screen or on Android.
## Those are covered by the manual checklist in documentation/PROJECT_STATUS.md.

const PureScript := preload("res://scripts/core/pure_math.gd")
const SettingsScript := preload("res://scripts/core/game_settings.gd")

## Every _check() call below. If fewer run (for example because a script failed to load),
## the run fails instead of passing silently.
const EXPECTED_CHECKS := 25

var _passes: int = 0
var _failures: int = 0


func _init() -> void:
	_test_camera_relative_direction()
	_test_speed_selection()
	_test_joystick_shaping()
	_test_joystick_directions()
	_test_settings_sanitising()
	_test_project_gravity()
	print("RESULT: %d passed, %d failed, %d of %d expected checks ran" % [_passes, _failures, _passes + _failures, EXPECTED_CHECKS])
	var incomplete := _passes + _failures != EXPECTED_CHECKS
	quit(1 if (_failures > 0 or incomplete) else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
		print("  PASS  " + label)
	else:
		_failures += 1
		print("  FAIL  " + label)


func _near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func _test_camera_relative_direction() -> void:
	print("camera-relative movement")
	var forward: Vector3 = PureScript.camera_relative_direction(Vector2(0, 1), 0.0)
	_check(_near(forward.z, -1.0) and _near(forward.x, 0.0), "forward at yaw 0 points to -Z")
	var right: Vector3 = PureScript.camera_relative_direction(Vector2(1, 0), 0.0)
	_check(_near(right.x, 1.0) and _near(right.z, 0.0), "right at yaw 0 points to +X")
	var turned: Vector3 = PureScript.camera_relative_direction(Vector2(0, 1), PI * 0.5)
	_check(_near(turned.x, -1.0) and _near(turned.z, 0.0), "forward at yaw 90 deg points to -X")
	var idle: Vector3 = PureScript.camera_relative_direction(Vector2.ZERO, 1.0)
	_check(idle == Vector3.ZERO, "zero input gives zero direction")
	var unit: Vector3 = PureScript.camera_relative_direction(Vector2(0.7, 0.7), 0.4)
	_check(_near(unit.length(), 1.0), "diagonal input is normalised")


func _test_speed_selection() -> void:
	print("locomotion speed selection")
	_check(PureScript.speed_for(0.0, false, 2.5, 5.5, 8.5) == 0.0, "no input means no speed")
	_check(PureScript.speed_for(0.3, true, 2.5, 5.5, 8.5) == 2.5, "light stick walks even when sprinting")
	_check(PureScript.speed_for(1.0, false, 2.5, 5.5, 8.5) == 5.5, "full stick runs")
	_check(PureScript.speed_for(1.0, true, 2.5, 5.5, 8.5) == 8.5, "full stick plus sprint sprints")


func _test_joystick_shaping() -> void:
	print("virtual joystick shaping")
	_check(PureScript.shape_input(Vector2.ZERO, 90.0, 0.15) == Vector2.ZERO, "centre gives zero")
	_check(PureScript.shape_input(Vector2(0, -5), 90.0, 0.15) == Vector2.ZERO, "inside deadzone gives zero")
	var up: Vector2 = PureScript.shape_input(Vector2(0, -90), 90.0, 0.15)
	_check(_near(up.y, 1.0) and _near(up.x, 0.0), "pushing screen-up gives +y (forward)")
	var beyond: Vector2 = PureScript.shape_input(Vector2(0, -500), 90.0, 0.15)
	_check(beyond.length() <= 1.0001, "drag beyond radius is clamped to length 1")


func _test_settings_sanitising() -> void:
	print("settings sanitising")
	_check(_near(float(SettingsScript.sanitize_value("resolution_scale", 2.0)), 1.0), "resolution scale clamps high to 1.0")
	_check(_near(float(SettingsScript.sanitize_value("resolution_scale", 0.1)), 0.5), "resolution scale clamps low to 0.5")
	_check(int(SettingsScript.sanitize_value("graphics_quality", 9)) == 2, "graphics quality clamps to 2")
	_check(int(SettingsScript.sanitize_value("shadow_quality", -4)) == 0, "shadow quality clamps to 0")
	_check(bool(SettingsScript.sanitize_value("invert_y", 1)) == true, "boolean setting converts")
	_check(SettingsScript.sanitize_value("not_a_setting", 1) == null, "unknown key is rejected")


func _test_project_gravity() -> void:
	print("project configuration")
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 0.0)
	_check(gravity > 0.0, "default 3D gravity is configured")
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene", "")
	_check(main_scene == "res://scenes/main.tscn", "main scene is res://scenes/main.tscn")


## Full chain used by the game: joystick pixel offset -> stick vector -> camera-relative
## world direction at yaw 0 (camera looking down -Z). Screen up must mean world -Z (forward).
func _test_joystick_directions() -> void:
	print("joystick direction chain (yaw 0)")
	var down_dir: Vector3 = PureScript.camera_relative_direction(
		PureScript.shape_input(Vector2(0, 90), 90.0, 0.15), 0.0)
	_check(_near(down_dir.z, 1.0) and _near(down_dir.x, 0.0), "push down moves backward (+Z)")
	var left_dir: Vector3 = PureScript.camera_relative_direction(
		PureScript.shape_input(Vector2(-90, 0), 90.0, 0.15), 0.0)
	_check(_near(left_dir.x, -1.0) and _near(left_dir.z, 0.0), "push left moves left (-X)")
	var right_dir: Vector3 = PureScript.camera_relative_direction(
		PureScript.shape_input(Vector2(90, 0), 90.0, 0.15), 0.0)
	_check(_near(right_dir.x, 1.0) and _near(right_dir.z, 0.0), "push right moves right (+X)")
	var diag_dir: Vector3 = PureScript.camera_relative_direction(
		PureScript.shape_input(Vector2(63.64, -63.64), 90.0, 0.15), 0.0)
	_check(diag_dir.x > 0.6 and diag_dir.z < -0.6, "push up-right moves forward-right")
