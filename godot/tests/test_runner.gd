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
const HealthScript := preload("res://scripts/gameplay/health.gd")
const WeaponScript := preload("res://scripts/gameplay/weapon.gd")
const TuningScript := preload("res://scripts/gameplay/tuning.gd")
## Preloading makes CI compile a script, so a parse error fails the build.
## Scripts that use the GameInput/GameSettings autoloads cannot compile in headless --script mode
## (autoloads are not registered there), so they are verified in the Web build instead.
const WeaponControllerScript := preload("res://scripts/weapons/weapon_controller.gd")
const EnemyTargetScript := preload("res://scripts/npcs/enemy_target.gd")
const ReferenceP3 := preload("res://tests/reference/reference_p3.gd")
const ReferenceP4 := preload("res://tests/reference/reference_p4.gd")
const ReferenceP5 := preload("res://tests/reference/reference_p5.gd")
const ReferenceP6 := preload("res://tests/reference/reference_p6.gd")
const ReferenceP7 := preload("res://tests/reference/reference_p7.gd")
const CivilianScript := preload("res://scripts/npcs/civilian.gd")

## Every _check() call below. If fewer run (for example because a script failed to load),
## the run fails instead of passing silently.
const EXPECTED_CHECKS := 73

var _passes: int = 0
var _failures: int = 0


func _init() -> void:
	_test_camera_relative_direction()
	_test_speed_selection()
	_test_joystick_shaping()
	_test_joystick_directions()
	_test_health()
	_test_weapon()
	_test_tuning()
	_test_scripts_compile()
	_test_reference_p3()
	_test_reference_p4()
	_test_reference_p5()
	_test_reference_p6()
	_test_reference_p7()
	_test_map_select_and_mesh()
	_test_character_model()
	_test_stance()
	_test_enemy_target()
	_test_settings_sanitising()
	_test_project_gravity()
	print("RESULT: %d passed, %d failed, %d of %d expected checks ran" % [_passes, _failures, _passes + _failures, EXPECTED_CHECKS + _reference_total()])
	var incomplete := _passes + _failures != EXPECTED_CHECKS + _reference_total()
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


func _test_health() -> void:
	print("health (ported from prototype)")
	var h: Dictionary = HealthScript.create(100)
	var r1: Dictionary = HealthScript.apply_damage(h, 30, 1000.0, 500.0)
	_check(r1["applied"] and h["value"] == 70, "damage reduces health")
	var r2: Dictionary = HealthScript.apply_damage(h, 30, 1200.0, 500.0)
	_check(not r2["applied"] and h["value"] == 70, "damage inside invulnerability window is ignored")
	var r3: Dictionary = HealthScript.apply_damage(h, 200, 2000.0, 500.0)
	_check(r3["applied"] and r3["dead"] and h["value"] == 0, "lethal damage kills and clamps to zero")
	var r4: Dictionary = HealthScript.apply_damage(h, 10, 9000.0, 500.0)
	_check(not r4["applied"] and r4["dead"], "dead player takes no further damage")
	var h2: Dictionary = HealthScript.create(100)
	HealthScript.apply_damage(h2, 50, 0.0, 0.0)
	HealthScript.heal(h2, 80)
	_check(h2["value"] == 100, "heal caps at max health")


func _test_scripts_compile() -> void:
	print("scripts compile")
	_check(WeaponControllerScript != null, "weapon_controller.gd compiles")


func _test_enemy_target() -> void:
	print("enemy target (P2 placeholder)")
	var e = EnemyTargetScript.new()
	_check(e.take_hit(35) == "hit" and e.alive, "first weapon hit damages enemy and keeps it alive")
	_check(e.take_hit(35) == "killed" and not e.alive, "second hit kills enemy")
	_check(e.take_hit(35) == "ignored", "shots on a dead enemy are ignored")
	_check(e.health["value"] == 0, "dead enemy health stays at zero")
	e.free()


func _reference_total() -> int:
	return ReferenceP3.checks().size() + ReferenceP4.checks().size() + ReferenceP5.checks().size() + ReferenceP6.checks().size() + ReferenceP7.checks().size()


## Checks generated from the prototype's own JavaScript output (tests/reference/gen_p3.mjs).
func _test_reference_p3() -> void:
	print("collision and movement vs prototype JavaScript (generated reference)")
	for entry in ReferenceP3.checks():
		_check(entry[0], entry[1])


## Navigation grid, A* and enemy AI vs prototype JavaScript (generated reference).
func _test_reference_p4() -> void:
	print("navigation, A* and enemy AI vs prototype JavaScript (generated reference)")
	for entry in ReferenceP4.checks():
		_check(entry[0], entry[1])


## City layout, planners, props, spatial index and generator vs prototype JavaScript (generated reference).
## Ground and road rectangles vs prototype JavaScript (generated reference).
func _test_reference_p6() -> void:
	print("ground and road geometry vs prototype JavaScript (generated reference)")
	for entry in ReferenceP6.checks():
		_check(entry[0], entry[1])


## Character appearance (schema, codec, outfits, body rules) vs prototype JavaScript (generated reference).
func _test_reference_p7() -> void:
	print("character appearance, codec, outfits and body rules vs prototype JavaScript (generated reference)")
	for entry in ReferenceP7.checks():
		_check(entry[0], entry[1])


## Map selection (?map=city) and the triangle builder.
func _test_map_select_and_mesh() -> void:
	print("map selection and triangle builder")
	_check(MapSelect.parse_query("?map=city") == "city", "?map=city selects the city")
	_check(MapSelect.parse_query("") == MapSelect.TEST, "no query selects the test level")
	_check(MapSelect.parse_query("?map=other&x=1") == MapSelect.TEST, "unknown map name falls back to the test level")
	_check(MapSelect.parse_query("?x=1&map=city") == "city", "map parameter is found among other parameters")
	_check(MapSelect.from_args(PackedStringArray(["--map=city"])) == "city", "--map=city on the command line selects the city")
	var mb := CityMeshBuilder.new()
	mb.box(0.0, 0.0, 0.0, 2.0, 3.0, 4.0, Color(1, 1, 1))
	_check(mb.triangle_count() == 10, "a box with top and no bottom has 10 triangles")
	mb.tri(Vector3.ZERO, Vector3(1, 0, 0), Vector3(2, 0, 0), Color(1, 1, 1))
	_check(mb.triangle_count() == 10, "a degenerate (collinear) triangle is skipped")
	var ground := CityMeshBuilder.new()
	ground.floor_rect(0.0, 0.0, 2.0, 2.0, 0.0, Color(1, 1, 1))
	var p0: Vector3 = ground.positions[0]
	var p1: Vector3 = ground.positions[1]
	var p2: Vector3 = ground.positions[2]
	var emitted := (p1 - p0).cross(p2 - p0).normalized()
	_check(emitted.dot(ground.normals[0]) < -0.99, "ground triangles are clockwise from above (Godot front face), normal still up")


## Stage A player stances: toggles, speed, capsule height, visual squash and hard-landing threshold.
func _test_stance() -> void:
	print("player stances (stand, crouch, prone)")
	_check(StanceRules.next_stance(StanceRules.STAND, true, false) == StanceRules.CROUCH, "crouch from standing")
	_check(StanceRules.next_stance(StanceRules.CROUCH, true, false) == StanceRules.STAND, "crouch again stands up")
	_check(StanceRules.next_stance(StanceRules.STAND, false, true) == StanceRules.PRONE, "prone from standing")
	_check(StanceRules.next_stance(StanceRules.PRONE, false, true) == StanceRules.STAND, "prone again stands up")
	_check(StanceRules.next_stance(StanceRules.PRONE, true, false) == StanceRules.CROUCH, "crouch while prone gets up to a crouch")
	_check(StanceRules.next_stance(StanceRules.CROUCH, false, true) == StanceRules.PRONE, "prone while crouching goes flat")
	_check(StanceRules.speed_multiplier(StanceRules.PRONE) < StanceRules.speed_multiplier(StanceRules.CROUCH) and StanceRules.speed_multiplier(StanceRules.CROUCH) < 1.0, "prone is slower than crouch, which is slower than standing")
	_check(StanceRules.capsule_height(StanceRules.PRONE) >= 0.8 and StanceRules.capsule_height(StanceRules.STAND) == 1.8, "capsule heights stay above 2 x radius (0.8 m) and stand at 1.8 m")
	_check(is_equal_approx(StanceRules.model_scale_y(StanceRules.STAND), 1.0), "standing model is not squashed")
	_check(StanceRules.is_hard_landing(7.0) and not StanceRules.is_hard_landing(2.0), "hard landing starts above 6 m/s and not below")


func _count_meshes(node: Node) -> int:
	var n := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		n += _count_meshes(child)
	return n


## The procedural character builds body parts, and bald has fewer parts than short hair.
func _test_character_model() -> void:
	print("procedural character model")
	var model := CharacterModel.new()
	model.apply(CharacterAppearance.default_appearance())
	var with_hair := _count_meshes(model)
	_check(with_hair >= 20, "character model builds at least 20 body parts (%d)" % with_hair)
	var bald := CharacterAppearance.default_appearance()
	bald["hairStyle"] = "bald"
	model.apply(bald)
	_check(_count_meshes(model) < with_hair, "bald character has fewer parts than a character with hair")
	model.free()
	_check(is_equal_approx(CharacterModel.leg_angle(PI / 2.0, 1.0), 0.5), "walk swing peaks at 0.5 rad at full speed")
	_check(CharacterModel.leg_angle(1.0, 0.0) == 0.0, "no swing when standing still")
	_check(CharacterAppearance.validate(CharacterAppearance.random(SeededRng.new(3))).is_empty(), "random NPC appearance is valid")


func _test_reference_p5() -> void:
	print("city layout, buildings, props and generation vs prototype JavaScript (generated reference)")
	for entry in ReferenceP5.checks():
		_check(entry[0], entry[1])


func _test_tuning() -> void:
	print("tuning matches prototype config")
	_check(TuningScript.WEAPON_MAG_SIZE == 12 and TuningScript.WEAPON_START_RESERVE == 60, "weapon mag and reserve match src/config.js")
	_check(TuningScript.WEAPON_FIRE_INTERVAL_MS == 190 and TuningScript.WEAPON_RELOAD_MS == 1150, "weapon timings match src/config.js")
	_check(TuningScript.PLAYER_MAX_HEALTH == 100 and TuningScript.ENEMY_HEALTH == 60, "player and enemy health match src/config.js")


func _test_weapon() -> void:
	print("weapon (ported from prototype)")
	var cfg := {"mag_size": 3, "start_reserve": 4, "fire_interval_ms": 190, "reload_ms": 1000}
	var w: Dictionary = WeaponScript.create(cfg)
	_check(WeaponScript.try_fire(w, 0.0) == "fired" and w["ammo"] == 2, "first shot fires and uses one round")
	_check(WeaponScript.try_fire(w, 100.0) == "cooldown", "shot inside fire interval is blocked")
	_check(WeaponScript.try_fire(w, 300.0) == "fired", "shot after fire interval fires")
	_check(WeaponScript.try_fire(w, 600.0) == "fired" and w["ammo"] == 0, "magazine empties to zero")
	_check(WeaponScript.try_fire(w, 900.0) == "empty", "empty magazine reports empty")
	_check(WeaponScript.start_reload(w, 1000.0), "reload starts when magazine is not full")
	_check(WeaponScript.try_fire(w, 1100.0) == "reloading", "cannot fire while reloading")
	_check(WeaponScript.update(w, 1500.0) == "" and w["reserve"] == 4, "reload not finished before its time")
	_check(WeaponScript.update(w, 2000.0) == "reloaded" and w["ammo"] == 3 and w["reserve"] == 1, "reload fills magazine from reserve")
	_check(not WeaponScript.start_reload(w, 2100.0), "reload refused when magazine is full")
	var w2: Dictionary = WeaponScript.create({"mag_size": 3, "start_reserve": 1, "fire_interval_ms": 0, "reload_ms": 100})
	WeaponScript.try_fire(w2, 0.0)
	WeaponScript.start_reload(w2, 10.0)
	WeaponScript.update(w2, 200.0)
	_check(w2["ammo"] == 3 and w2["reserve"] == 0, "reload with short reserve fills from what is left")
	_check(not WeaponScript.start_reload(w2, 300.0), "reload refused with no reserve left")
