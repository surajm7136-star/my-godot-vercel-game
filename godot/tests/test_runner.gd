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
const GameInputScript := preload("res://scripts/input/game_input.gd")
const CivilianScript := preload("res://scripts/npcs/civilian.gd")
const MinimapRulesScript := preload("res://scripts/ui/minimap_rules.gd")
const MinimapScript := preload("res://scripts/ui/minimap.gd")
const InventoryRulesScript := preload("res://scripts/ui/inventory_rules.gd")
const InventoryMenuScript := preload("res://scripts/ui/inventory_menu.gd")
const CharacterSaveScript := preload("res://scripts/character/character_save.gd")
const BodyChoiceScript := preload("res://scripts/character/body_choice.gd")
const VehicleDetailsScript := preload("res://scripts/vehicles/vehicle_details.gd")
const CarPartsScript := preload("res://scripts/vehicles/car_parts.gd")

## Every _check() call below. If fewer run (for example because a script failed to load),
## the run fails instead of passing silently.
const EXPECTED_CHECKS := 206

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
	_test_weapon_catalog()
	_test_facing_and_rooms()
	_test_effects_and_fist()
	_test_vehicles_and_destruction()
	_test_valley_rules()
	_test_minimap_and_inventory()
	_test_vehicle_details()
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
	var bald_model := CharacterModel.new()
	bald_model.apply(bald)
	_check(_count_meshes(bald_model) < with_hair, "bald character has fewer parts than a character with hair")
	bald_model.free()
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


## Stage B: the firearm catalogue, the three-slot inventory, automatic cadence and the new key bindings.
func _test_weapon_catalog() -> void:
	print("weapon catalogue, inventory and bindings")
	var ids: Array = WeaponCatalog.ids()
	var complete := true
	for id in ids:
		for field in WeaponCatalog.REQUIRED_FIELDS:
			if not WeaponCatalog.get_def(id).has(field):
				complete = false
	_check(complete, "every weapon has every required field")
	_check(ids.size() == 16, "catalogue holds 16 firearms (%d)" % ids.size())
	var cats := {}
	for id in ids:
		cats[WeaponCatalog.get_def(id)["category"]] = true
	_check(cats.size() == 7, "catalogue covers pistol, smg, rifle, shotgun, sniper, dmr and lmg (%d categories)" % cats.size())
	var p: Dictionary = WeaponCatalog.get_def("pistol_standard")
	_check(p["mag"] == TuningScript.WEAPON_MAG_SIZE and p["reserve"] == TuningScript.WEAPON_START_RESERVE and p["fire_interval_ms"] == TuningScript.WEAPON_FIRE_INTERVAL_MS and p["reload_ms"] == TuningScript.WEAPON_RELOAD_MS, "standard pistol matches the prototype tuning")
	_check(WeaponCatalog.get_def("smg_compact")["auto"] and not WeaponCatalog.get_def("rifle_semi")["auto"], "automatic and semi-automatic flags are set")
	_check(int(WeaponCatalog.get_def("shotgun_pump")["pellets"]) == 8 and int(p["pellets"]) == 1, "shotguns fire several pellets, a pistol fires one")
	_check(WeaponCatalog.get_def("no_such_gun").is_empty(), "unknown id gives an empty definition")
	_check(WeaponCatalog.spread_offset(0.0, 0.0, 5.0) == Vector2.ZERO, "zero random input gives no spread")
	var edge := WeaponCatalog.spread_offset(9.0, -9.0, 2.0)
	_check(is_equal_approx(edge.x, deg_to_rad(2.0)) and is_equal_approx(edge.y, -deg_to_rad(2.0)), "spread is clamped to its cone")
	var inv: Dictionary = WeaponInventory.create()
	_check(WeaponInventory.current_id(inv) == "" and inv["current"] == -1, "a new inventory is empty with nothing equipped")
	WeaponInventory.pickup(inv, "a")
	WeaponInventory.pickup(inv, "b")
	var r3: Dictionary = WeaponInventory.pickup(inv, "c")
	_check(r3["slot"] == 2 and inv["slots"] == ["a", "b", "c"] and inv["current"] == 2, "pickups fill slots in order and equip the newest")
	var r4: Dictionary = WeaponInventory.pickup(inv, "d")
	_check(r4["replaced"] == "c" and r4["slot"] == 2 and inv["slots"][2] == "d", "a full inventory replaces the equipped slot")
	_check(WeaponInventory.drop(inv, 2) == "d" and inv["slots"][2] == "" and inv["current"] == 0, "dropping the equipped slot equips the next filled slot")
	_check(WeaponInventory.drop(inv, 2) == "", "dropping an empty slot does nothing")
	_check(not WeaponInventory.switch_to(inv, 2, 0.0, 300.0), "cannot switch to an empty slot")
	_check(WeaponInventory.switch_to(inv, 1, 1000.0, 300.0) and WeaponInventory.current_id(inv) == "b", "switching to a filled slot equips it")
	_check(WeaponInventory.is_switching(inv, 1100.0) and not WeaponInventory.is_switching(inv, 1300.0), "switch delay holds until 300 ms have passed")
	_check(not WeaponInventory.switch_to(inv, 1, 2000.0, 300.0), "switching to the equipped slot does nothing")
	_check(WeaponInventory.cycle(inv, 1, 2000.0, 300.0) and inv["current"] == 0, "next weapon skips the empty slot and wraps")
	_check(WeaponInventory.cycle(inv, -1, 3000.0, 300.0) and inv["current"] == 1, "previous weapon skips the empty slot and wraps back")
	var solo: Dictionary = WeaponInventory.create()
	WeaponInventory.pickup(solo, "x")
	_check(not WeaponInventory.cycle(solo, 1, 0.0, 300.0), "cycling with one weapon changes nothing")
	var smg: Dictionary = WeaponCatalog.get_def("smg_compact")
	var gun: Dictionary = GameWeapon.create({"mag_size": smg["mag"], "start_reserve": smg["reserve"], "fire_interval_ms": smg["fire_interval_ms"], "reload_ms": smg["reload_ms"]})
	_check(GameWeapon.try_fire(gun, 0.0) == "fired" and GameWeapon.try_fire(gun, 40.0) == "cooldown" and GameWeapon.try_fire(gun, 85.0) == "fired", "a held automatic weapon fires again once its interval passes")
	var bindings: Dictionary = GameInputScript.KEY_BINDINGS
	var keys: Array = []
	var unique := true
	for action in bindings:
		for key in bindings[action]:
			if keys.has(key):
				unique = false
			keys.append(key)
	_check(unique, "no two actions share a key")
	_check(bindings.has("weapon_1") and bindings.has("weapon_2") and bindings.has("weapon_3") and bindings.has("weapon_next") and bindings.has("drop_weapon"), "weapon slot, next and drop actions are bound")
	_check(WeaponCatalog.STARTING_LOADOUT.all(func(id): return not WeaponCatalog.get_def(id).is_empty()), "every starting weapon exists in the catalogue")


## Facing (the model's +Z must turn toward the travel direction) and enterable building rooms.
func _test_facing_and_rooms() -> void:
	print("character facing and enterable buildings")
	_check(_near(PureMath.facing_yaw(Vector2(0, 1)), 0.0), "moving toward +Z faces the model's forward (yaw 0)")
	_check(Vector3(0, 0, 1).rotated(Vector3.UP, PureMath.facing_yaw(Vector2(-1, 0))).is_equal_approx(Vector3(-1, 0, 0)), "moving toward -X turns the model to face -X (not opposite)")
	_check(Vector3(0, 0, 1).rotated(Vector3.UP, PureMath.facing_yaw(Vector2(1, 0))).is_equal_approx(Vector3(1, 0, 0)), "moving toward +X turns the model to face +X")
	var big := {"x": 0.0, "z": 0.0, "halfX": 8.0, "halfZ": 6.0, "height": 3.5}
	var parts := BuildingInterior.plan(big, -1)
	_check(parts.is_empty(), "a building with no walkable side stays solid")
	parts = BuildingInterior.plan(big, 0)
	var has_door := false
	for p in parts:
		if p["kind"] == "lintel" and is_equal_approx(p["w"], BuildingInterior.DOOR_W) and is_equal_approx(p["y0"], BuildingInterior.DOOR_H):
			has_door = true
	_check(has_door, "the doorway has a lintel above it, 2.0 m wide and starting at 2.4 m")
	var tall := BuildingInterior.plan({"x": 0.0, "z": 0.0, "halfX": 8.0, "halfZ": 6.0, "height": 9.0}, 2)
	var caps := 0
	for p in tall:
		if p["kind"] == "cap":
			caps += 1
	_check(caps == 1 and BuildingInterior.plan(big, 2).filter(func(p): return p["kind"] == "cap").is_empty(), "a tall building keeps a solid cap above the room, a low one has none")
	var furnished := 0
	for p in parts:
		if p["kind"] == "furniture":
			furnished += 1
	var small_parts := BuildingInterior.plan({"x": 0.0, "z": 0.0, "halfX": 1.3, "halfZ": 1.3, "height": 3.5}, 0)
	var small_furniture := 0
	for p in small_parts:
		if p["kind"] == "furniture":
			small_furniture += 1
	_check(furnished == 3 and small_furniture == 0, "roomy rooms get a table and two chairs, small rooms get none")
	var fits := true
	for p in parts:
		var hx := 8.0 + 0.01
		var hz := 6.0 + 0.01
		if p["cx"] - p["w"] / 2.0 < -hx or p["cx"] + p["w"] / 2.0 > hx or p["cz"] - p["d"] / 2.0 < -hz or p["cz"] + p["d"] / 2.0 > hz or p["y0"] + p["h"] > 3.5 + 0.01:
			fits = false
	_check(fits, "every room part sits inside its building's footprint and height")
	_check(BuildingInterior.plan({"x": 0.0, "z": 0.0, "halfX": 1.0, "halfZ": 6.0, "height": 3.5}, 0).is_empty(), "a building too thin for a doorway stays solid")


## Fist as the default, procedural sound effects, the bullet streak's placement, and room furniture.
func _test_vehicles_and_destruction() -> void:
	print("vehicle driving rules, destruction health and loop sounds")
	var car: Dictionary = VehicleRules.CATALOG["car"]
	var heli: Dictionary = VehicleRules.CATALOG["helicopter"]
	_check(is_equal_approx(VehicleRules.next_speed(0.0, 1.0, car, 1.0), 11.0), "a car accelerates from rest at its accel rate")
	_check(is_equal_approx(VehicleRules.next_speed(33.0, 1.0, car, 10.0), float(car["max_speed"])), "a car stops at its max speed")
	_check(is_equal_approx(VehicleRules.kmh(float(car["max_speed"])), 120.0), "a car's top speed is exactly 120 km/h")
	_check(VehicleRules.forward_of(VehicleRules.heading_to(-3.0, 0.0)).is_equal_approx(Vector3(-1.0, 0.0, 0.0)), "an NPC car turns to face the offset it is steering toward")
	_check(not VehicleRules.is_wall_hit(Vector3.UP) and VehicleRules.is_wall_hit(Vector3.RIGHT), "driving on the road is not a crash; hitting a wall is")
	_check(is_equal_approx(VehicleRules.next_speed(10.0, 0.0, car, 0.5), 4.0), "a car with no throttle brakes")
	_check(is_equal_approx(VehicleRules.next_speed(5.0, -1.0, car, 0.1), 3.8), "reversing brakes first, then heads to the reverse speed")
	_check(is_equal_approx(VehicleRules.next_heading(0.0, 1.0, 0.0, car, 1.0), 0.0), "a parked vehicle does not turn")
	_check(is_equal_approx(VehicleRules.next_heading(0.0, 1.0, 10.2, car, 0.1), -0.2), "steering turns a moving car at its turn rate")
	_check(is_equal_approx(VehicleRules.next_heading(0.0, 1.0, -10.2, car, 0.1), 0.2), "a reversing car turns the other way")
	_check(is_equal_approx(VehicleRules.next_handbrake(10.0, car, 0.1), 6.4), "the handbrake slows a car much faster than braking")
	_check(VehicleRules.forward_of(0.0).is_equal_approx(Vector3(0.0, 0.0, -1.0)), "heading 0 faces -Z, the way the models are built")
	_check(is_equal_approx(VehicleRules.next_altitude(59.9, 1.0, heli, 1.0), 60.0), "a helicopter stops at its ceiling")
	_check(is_equal_approx(VehicleRules.next_altitude(0.5, -1.0, heli, 1.0), 0.0), "a helicopter stops at the ground")
	_check(is_equal_approx(VehicleRules.crash_damage(4.0), 0.0), "a slow bump does no crash damage")
	_check(is_equal_approx(VehicleRules.crash_damage(16.0), 40.0), "a fast crash does damage in proportion to speed over the threshold")
	_check(is_equal_approx(Destructible.after_damage(30.0, 50.0), 0.0), "destruction health never goes below zero")
	_check(is_equal_approx(Destructible.max_health_for("glass", 0.0), 30.0), "glass is the most fragile kind")
	_check(is_equal_approx(Destructible.max_health_for("building", 10.0), 580.0), "a building's health grows with its height")
	_check(Destructible.debris_count(Vector3.ONE) == 4, "small objects throw at least 4 debris pieces")
	_check(Destructible.debris_count(Vector3.ONE * 100.0) == 18, "large objects throw at most 18 debris pieces")
	_check(SoundBank.to_pcm16(PackedFloat32Array([0.0, 1.0, -1.0])).size() == 6, "PCM16 output is two bytes per sample")
	_check(SoundBank.music_loop().size() == int(SoundBank.MUSIC_SECONDS * SoundBank.RATE), "the music loop is exactly its stated length")
	var loops_ok := true
	for kind in SoundBank.LOOP_KINDS:
		if SoundBank.samples(kind).size() != SoundBank.RATE:
			loops_ok = false
	_check(loops_ok, "every engine and rotor loop is exactly one second, so it repeats cleanly")
	_check(is_equal_approx(Destructible.max_health_for("tree", 3.0), 80.0), "small props such as trees and lamps have light health")
	var quiet_kinds: Array = []
	for kind in SoundBank.KINDS:
		var peak := 0.0
		for v in SoundBank.samples(kind):
			peak = maxf(peak, absf(v))
		if peak < 0.05:
			quiet_kinds.append(kind)
	_check(quiet_kinds.is_empty(), "every one-shot sound is audibly loud (peak above 0.05), none is silent")
	var sfx := Sfx.new()
	sfx._ready()
	_check(sfx._streams.size() == SoundBank.KINDS.size() and sfx._players.size() == Sfx.POOL_SIZE, "the sound player builds every one-shot stream and an 8-voice pool")
	sfx.free()


func _test_minimap_and_inventory() -> void:
	print("minimap and inventory: map maths, panel placement, saved character, inventory rules")
	var bounds := Rect2(-60.0, -60.0, 120.0, 120.0)
	var px := Vector2(128.0, 128.0)
	_check(MinimapRulesScript.world_to_map(Vector2.ZERO, bounds, px).is_equal_approx(Vector2(64.0, 64.0)), "minimap: world origin is the map centre")
	_check(MinimapRulesScript.world_to_map(Vector2(-60.0, -60.0), bounds, px).is_equal_approx(Vector2.ZERO), "minimap: north-west corner is pixel 0,0")
	_check(MinimapRulesScript.world_to_map(Vector2(60.0, 60.0), bounds, px).is_equal_approx(px), "minimap: south-east corner is the far pixel")
	var p := Vector2(30.0, 90.0)
	var round_trip := MinimapRulesScript.world_to_map(MinimapRulesScript.map_to_world(p, bounds, px), bounds, px)
	_check(round_trip.is_equal_approx(p), "minimap: map_to_world inverts world_to_map")
	_check(MinimapRulesScript.facing_dir(0.0).is_equal_approx(Vector2(0.0, 1.0)), "minimap: yaw 0 points down the map, along +Z")
	_check(MinimapRulesScript.facing_dir(PI * 0.5).is_equal_approx(Vector2(1.0, 0.0)), "minimap: yaw 90 degrees points east, along +X")
	var view := Vector2(1280.0, 720.0)
	var corner: Rect2 = MinimapRulesScript.corner_rect(view, 200.0, 16.0)
	_check(corner.end.x <= view.x and corner.position.y >= 0.0 and corner.end.y <= view.y, "minimap: corner panel stays on screen")
	var big: Rect2 = MinimapRulesScript.expanded_rect(view, 24.0)
	_check(big.get_center().is_equal_approx(view * 0.5) and big.size.x == big.size.y and big.size.x <= 720.0, "minimap: expanded map is a centred square")
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	MinimapRulesScript.fill_world_rect(img, Rect2(0.0, 0.0, 8.0, 8.0), 8, 2.0, 2.0, 4.0, 4.0, Color.RED)
	_check(img.get_pixel(3, 3).r > 0.9, "minimap: a world rectangle fills its pixels")
	_check(img.get_pixel(0, 0).r < 0.1 and img.get_pixel(5, 5).r < 0.1, "minimap: pixels outside the rectangle stay unchanged")

	var default_a := CharacterAppearance.default_appearance()
	_check(CharacterAppearance.equal(CharacterSaveScript.parse("not a character"), default_a), "character save: damaged text falls back to the default look")
	var custom := default_a.duplicate()
	custom["hairStyle"] = "long_wavy"
	custom["topColor"] = 0x7a2f2f
	var restored: Dictionary = CharacterSaveScript.parse(CharacterCodec.encode(custom))
	_check(restored["hairStyle"] == "long_wavy" and restored["topColor"] == 0x7a2f2f, "character save: saved text restores hair and outfit colour")

	var bad: Dictionary = InventoryRulesScript.set_field(default_a, "hairStyle", "not_a_style")
	_check(bad["hairStyle"] == default_a["hairStyle"], "inventory: an unknown hairstyle keeps the current one")
	var good: Dictionary = InventoryRulesScript.set_field(default_a, "hairStyle", "long_wavy")
	_check(good["hairStyle"] == "long_wavy" and good["hairColor"] == default_a["hairColor"], "inventory: a change touches only its own field")
	_check(CharacterAppearance.equal(InventoryRulesScript.set_field(default_a, "notAField", 1), default_a), "inventory: an unknown field name changes nothing")
	var face: Dictionary = InventoryRulesScript.apply_face_preset(good, "angular")
	_check(face["eyeShape"] == "narrow" and absf(face["jawWidth"] - 1.15) < 0.001, "inventory: the angular face preset sets its face values")
	_check(face["hairStyle"] == "long_wavy", "inventory: a face preset leaves hair alone")
	var balanced: Dictionary = InventoryRulesScript.apply_face_preset(face, "balanced")
	_check(absf(balanced["jawWidth"] - default_a["jawWidth"]) < 0.0001, "inventory: the balanced face preset resets face values to default")
	var suited: Dictionary = InventoryRulesScript.apply_outfit_preset(good, "formal_suit")
	_check(suited["top"] == "jacket" and suited["hairStyle"] == "long_wavy", "inventory: an outfit preset changes clothing and leaves hair alone")
	_check(CharacterAppearance.equal(InventoryRulesScript.apply_outfit_preset(good, "no_such_outfit"), good), "inventory: an unknown outfit preset changes nothing")
	_check(InventoryRulesScript.option_label("long_wavy") == "Long wavy", "inventory: option labels read as words")
	_check(BodyChoiceScript.resolve("not_a_body") == BodyChoiceScript.PROCEDURAL, "body: an unknown body falls back to procedural")
	_check(BodyChoiceScript.resolve(BodyChoiceScript.PROCEDURAL) == BodyChoiceScript.PROCEDURAL, "body: procedural is always allowed")
	var freya_ok := ResourceLoader.exists(BodyChoiceScript.FREYA_PATH)
	_check(BodyChoiceScript.resolve(BodyChoiceScript.FREYA) == (BodyChoiceScript.FREYA if freya_ok else BodyChoiceScript.PROCEDURAL), "body: Freya is used only when her file is in the build")
	_check(BodyChoiceScript.available().size() == (2 if freya_ok else 1) and BodyChoiceScript.available()[0] == BodyChoiceScript.PROCEDURAL, "body: menu lists procedural first, Freya only when present")
	_check(BodyChoiceScript.label(BodyChoiceScript.FREYA) == "Freya" and BodyChoiceScript.label(BodyChoiceScript.PROCEDURAL) == "Procedural", "body: labels read as names")
	_check(not BodyChoiceScript.load_saved().is_empty(), "body: a saved body always resolves to a usable id")
	_check(BodyChoiceScript.resolve_outfit("not_an_outfit") == BodyChoiceScript.ORIGINAL, "freya outfit: an unknown style falls back to the original look")
	_check(BodyChoiceScript.outfit_colour("sport", "Top") == 0x7a2f2f, "freya outfit: a style colours its clothing piece")
	_check(BodyChoiceScript.outfit_colour(BodyChoiceScript.ORIGINAL, "Top") == -1 and BodyChoiceScript.outfit_colour(BodyChoiceScript.NONE, "Top") == -1, "freya outfit: original and no clothes do not set colours")
	_check(BodyChoiceScript.OUTFITS.has(BodyChoiceScript.NONE) and BodyChoiceScript.CLOTH_PARTS.size() == 4, "freya outfit: the no clothes style and four clothing pieces exist")
	_check(BodyChoiceScript.outfit_label(BodyChoiceScript.NONE) == "No clothes", "freya outfit: the no clothes style has a readable label")
	_check(BodyChoiceScript.outfit_colour("street", "Top") != BodyChoiceScript.outfit_colour("sport", "Top"), "freya outfit: different styles look different")
	_check(BodyChoiceScript.bone_key("DEF-thigh.L") == BodyChoiceScript.bone_key("DEF-thigh_L"), "freya bones: a dot and an underscore name the same bone")
	_check(BodyChoiceScript.bone_key("DEF-thigh.L") != BodyChoiceScript.bone_key("DEF-thigh.R"), "freya bones: left and right bones stay distinct")
	_check(MinimapScript != null and InventoryMenuScript != null and CharacterSaveScript != null, "minimap and inventory scripts compile")


func _car_part_names(hex: int) -> PackedStringArray:
	var names := PackedStringArray()
	var root := Node3D.new()
	CarPartsScript.new(root, hex).build()
	for node in root.get_children():
		names.append(node.name)
		for child in node.get_children():
			names.append(String(node.name) + "/" + String(child.name))
	return names


func _test_vehicle_details() -> void:
	print("vehicle details: exterior trim and interior parts for each vehicle")
	var kinds := ["bike", "helicopter", "jet"]
	var single_surface := true
	var enough_triangles := true
	for kind in kinds:
		var arrays := (VehicleDetailsScript.build(kind, 0x3a6fb0) as ArrayMesh).surface_get_arrays(0) if VehicleDetailsScript.build(kind, 0x3a6fb0).get_surface_count() > 0 else []
		if VehicleDetailsScript.build(kind, 0x3a6fb0).get_surface_count() != 1:
			single_surface = false
		if arrays.is_empty() or (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3 < 40:
			enough_triangles = false
	_check(single_surface, "vehicle details: every vehicle builds exactly one surface")
	_check(enough_triangles, "vehicle details: every vehicle has at least 40 detail triangles")

	var car_names_a := _car_part_names(0x3a6fb0)
	var car_names_b := _car_part_names(0x3a6fb0)
	_check(car_names_a == car_names_b and car_names_a.size() > 0, "car parts: the same car builds the same named parts every time")
	var car_parts = CarPartsScript.new(Node3D.new(), 0x3a6fb0).build()
	_check(car_parts.spins.size() == 4 and car_parts.steer.size() == 2, "car parts: four spinning wheels, two of which steer")
	_check(car_parts.meshes.size() == 6, "car parts: the car is six draw calls: body, glass and four wheels")

	var cube_detail := VehicleDetailsScript.new()
	cube_detail.cube(Vector3.ZERO, Vector3.ONE, 0x888888)
	var cube_arrays := cube_detail.to_array_mesh().surface_get_arrays(0)
	var cube_ok := _all_normals_outward(cube_arrays)
	_check(cube_ok, "vehicle details: cube faces point outward")

	var cyl_detail := VehicleDetailsScript.new()
	cyl_detail.cyl(Vector3.ZERO, Vector3.UP, 0.5, 1.0, 0x888888)
	_check(_all_normals_outward(cyl_detail.to_array_mesh().surface_get_arrays(0)), "vehicle details: cylinder faces and caps point outward")


## True when every normal points away from the centre (the shape is centred on the origin).
func _all_normals_outward(arrays: Array) -> bool:
	var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	for i in verts.size():
		if normals[i].dot(verts[i]) <= 0.0:
			return false
	return true


func _test_valley_rules() -> void:
	print("valley map: map choice, terrain, rocks, cottage, fireflies and foliage")
	_check(MapSelect.parse_query("?map=valley") == MapSelect.VALLEY, "?map=valley opens the valley map on the web")
	_check(MapSelect.from_args(PackedStringArray(["--map=valley"])) == MapSelect.VALLEY, "--map=valley opens the valley map on desktop")
	_check(MapSelect.parse_query("?map=nope") == MapSelect.TEST, "an unknown map still opens the test level")
	_check(ValleyRules.noise2(1.3, 4.7, 7) == ValleyRules.noise2(1.3, 4.7, 7), "terrain noise is the same every time for a seed")
	var noise_ok := true
	for i in 200:
		var n := ValleyRules.noise2(float(i) * 0.37, float(i) * 0.91, 7)
		if n < 0.0 or n > 1.0:
			noise_ok = false
	_check(noise_ok, "terrain noise stays between 0 and 1")
	var height_ok := true
	for xi in 40:
		for zi in 40:
			var h := ValleyRules.height(float(xi) * 3.0 - 60.0, float(zi) * 3.0 - 60.0, 7)
			if h < -6.0 or h > 40.0:
				height_ok = false
	_check(height_ok, "terrain height stays in a sane range for the valley")
	_check(ValleyRules.channel(0.0) > ValleyRules.channel(8.0), "the river channel is deepest at its centre")
	_check(ValleyRules.ridge(30.0) > ValleyRules.ridge(2.0), "the valley walls rise away from the river")
	var rock_a := ValleyRules.rock_point(3, 5, 12, 16, 9, 1.5)
	var rock_b := ValleyRules.rock_point(3, 5, 12, 16, 9, 1.5)
	_check(rock_a.is_equal_approx(rock_b), "a rock shape is the same every time for the same seed")
	var rock_ok := true
	for i in 50:
		var dir := Vector3(sin(float(i)), cos(float(i) * 0.7), sin(float(i) * 1.3)).normalized()
		var r := ValleyRules.rock_radius(dir, 9, 1.5)
		if r < 1.5 * (1.0 - ValleyRules.ROCK_AMPLITUDE) - 0.001 or r > 1.5 * (1.0 + ValleyRules.ROCK_AMPLITUDE) + 0.001:
			rock_ok = false
	_check(rock_ok, "rock radius stays within its amplitude band")
	_check(is_equal_approx(ValleyRules.flow_offset(1.0, 0.5), ValleyRules.flow_offset(3.0, 0.5)), "water flow repeats every full cycle, so it never grows")
	var courses: Array = ValleyRules.cottage_courses(4.0, 3.0, 0.5, 1.0)
	_check(courses.size() == 24, "a 4 m wall with 0.5 m courses and 1 m blocks has 24 blocks")
	_check(is_equal_approx(courses[0].x, -1.5), "the first course starts half a block in from the corner")
	_check(is_equal_approx(courses[4].x, -1.0), "the next course is shifted half a block (running bond)")
	var inside := 0
	for i in 300:
		var f := ValleyRules.firefly_position(i, 20.0, 7)
		if absf(f.x) <= 20.0 and absf(f.z) <= 20.0 and f.y >= 0.5 and f.y <= 3.5:
			inside += 1
	_check(inside == 300, "every firefly starts inside its hover box")
	var scale_ok := true
	for i in 100:
		var v := ValleyRules.foliage_variant(i, 7)
		if v["scale"] < 0.8 or v["scale"] > 1.2:
			scale_ok = false
	_check(scale_ok, "each plant's scale stays between 0.8 and 1.2, so plants vary")


func _test_effects_and_fist() -> void:
	print("fist, sound effects, bullet streak and room furniture")
	var fist: Dictionary = WeaponCatalog.MELEE[WeaponCatalog.FIST_ID]
	_check(WeaponCatalog.STARTING_LOADOUT.is_empty() and not WeaponCatalog.DATA.has(WeaponCatalog.FIST_ID) and float(fist["damage"]) > 0.0, "unarmed at the start, and the fist is a melee weapon with damage, not a firearm")
	var sounds_ok := true
	for kind in SoundBank.KINDS:
		var s := SoundBank.samples(kind)
		if s.is_empty():
			sounds_ok = false
		for v in s:
			if absf(v) > 1.0:
				sounds_ok = false
	_check(sounds_ok, "every sound effect is non-empty and stays within -1..1")
	var rifle := SoundBank.samples("shot_rifle")
	var quarter := rifle.size() / 4
	var early := 0.0
	var late := 0.0
	for i in quarter:
		early += absf(rifle[i])
		late += absf(rifle[rifle.size() - 1 - i])
	_check(early > late * 4.0, "a gunshot is loud at the start and dies away")
	_check(SoundBank.to_pcm16(rifle).size() == rifle.size() * 2, "sound data is 16-bit, two bytes a sample")
	var tr := Tracer.transform_for(Vector3.ZERO, Vector3(0, 0, 10))
	_check(tr.origin.is_equal_approx(Vector3(0, 0, Tracer.LENGTH * 0.5)), "a bullet streak starts at the muzzle, half its length ahead")
	_check(tr.basis.z.normalized().is_equal_approx(Vector3(0, 0, 1)) and is_equal_approx(tr.basis.z.length(), Tracer.LENGTH), "the streak points at the target and is LENGTH long")
	var inside := BuildingInterior.plan({"x": 0.0, "z": 0.0, "halfX": 8.0, "halfZ": 6.0, "height": 3.5}, 0)
	var beds := 0
	var shelves := 0
	for p in inside:
		if p["kind"] == "bed":
			beds += 1
		if p["kind"] == "shelf":
			shelves += 1
	_check(beds == 1 and shelves == 1, "roomy rooms get a bed and a shelf")
	_check(BuildingInterior.plan({"x": 0.0, "z": 0.0, "halfX": 2.0, "halfZ": 2.0, "height": 3.5}, 0).filter(func(p): return p["kind"] == "bed").is_empty(), "a bed needs a room at least 5 m across")
	var finish_key: String = CharacterRules.FINISHES.keys()[0]
	var probe := CharacterModel.new()
	var fin: StandardMaterial3D = probe._finished(0x808080, finish_key)
	var expected_metal: float = CharacterRules.FINISHES[finish_key]["metalness"]
	probe.free()
	_check(is_equal_approx(fin.metallic, expected_metal), "character clothing finishes set the material's metallic value")
	var p_pistol := SoundBank.shot_params(WeaponCatalog.get_def("pistol_standard"))
	var p_sniper := SoundBank.shot_params(WeaponCatalog.get_def("sniper_bolt"))
	var p_shotgun := SoundBank.shot_params(WeaponCatalog.get_def("shotgun_pump"))
	_check(p_sniper["gain"] > p_pistol["gain"] and p_shotgun["dur"] > p_pistol["dur"], "each weapon has its own shot: a sniper is louder than a pistol, a shotgun's report is longer")
	var music := SoundBank.music_loop()
	_check(music.size() == int(SoundBank.MUSIC_SECONDS * SoundBank.RATE), "the background loop is exactly MUSIC_SECONDS long")
	var glass_big := 0
	for p in BuildingInterior.plan({"x": 0.0, "z": 0.0, "halfX": 8.0, "halfZ": 6.0, "height": 3.5}, 0):
		if p["kind"] == "glass":
			glass_big += 1
	_check(glass_big == 3, "a roomy room has a window on each of its three other walls")
	var glass_small := 0
	for p in BuildingInterior.plan({"x": 0.0, "z": 0.0, "halfX": 1.3, "halfZ": 1.3, "height": 3.5}, 0):
		if p["kind"] == "glass":
			glass_small += 1
	_check(glass_small == 0, "small rooms get no windows")
