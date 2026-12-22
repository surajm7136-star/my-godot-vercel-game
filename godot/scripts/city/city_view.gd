extends Node3D
## City view (P6). Builds the P5 city data as boxes with collision, plus the P6 ground and road rectangles.
## Every building, wall and prop is its own Destructible body with health: shots and punches damage it, and at zero it
## falls apart into debris. Buildings with room for a doorway are hollowed into one-storey rooms (BuildingInterior).
## Opened from the title page with ?map=city (web) or --map=city (desktop). The default Stage 1 level is unchanged.
## Loot (ammo, medkits, weapons) and vehicles are scattered over reachable ground. Placeholder only: flat vertex colours,
## no facade textures, no shadows. Second floors are not built yet. Not yet tested on a phone.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const CAMERA_SCENE := preload("res://scenes/camera/camera_rig.tscn")
const UI_SCRIPT := preload("res://scripts/ui/ui_root.gd")
const CITY_SEED := 4242
const VEHICLE_REACH := 3.5  # metres from the player to the vehicle that E gets into
const SEAT_HIP_HEIGHT := 0.9  # hip height of the character model, so a rider's hips sit on the seat
const CIVILIAN_COUNT := 8
const LOOT_EXTRA := 36  # random pickups on top of the generator's 18
const SPAWN_HEIGHT := 0.3
const GROUND_HALF := 420.0  # matches the ground rectangle in CityGroundPlan
const GROUND_TOP := 0.06  # top of the sidewalks, the highest ground surface

## Placeholder colours (sRGB hex from the prototype's facade and prop palettes).
const WALL_HEX := {"glass": 0x33485a, "concrete": 0x9a9a94, "brick": 0x8a4f3f, "stucco": 0xd6c9ad, "industrial": 0x7d8587}
const KIND_HEX := {"wall": 0xb8b2a6, "tree": 0x3f6b35, "fence": 0x6b7074, "barrier": 0xd9a441, "lamp": 0x3a3d40, "trafficLight": 0x2b2e31, "sign": 0x3a6fa0, "hydrant": 0xc23b2e, "bench": 0x8a6a45, "bin": 0x3f4a3f}
const INTERIOR_HEX := {"floor": 0x8a8478, "ceiling": 0xd8d2c4, "furniture": 0x7a5c3c, "bed": 0x6d7f9c, "shelf": 0x6b4f33, "glass": 0x9fc6d8}
const DEFAULT_HEX := 0x888888

var city: Dictionary = {}
var _weapon: WeaponController = null
var _health: Dictionary = {}
var _ui = null
var _music_started: bool = false
var _player: PlayerController = null
var _camera_rig: ThirdPersonCamera = null
var _driving: Vehicle = null
var _saved_layer: int = 1
var _saved_mask: int = 1


func _ready() -> void:
	_add_environment()
	city = CityGenerator.generate(SeededRng.new(CITY_SEED))
	_build_ground()
	_build_objects()
	_spawn_civilians()

	var player: PlayerController = PLAYER_SCENE.instantiate()
	add_child(player)
	var camera_rig: ThirdPersonCamera = CAMERA_SCENE.instantiate()
	add_child(camera_rig)
	_ui = CanvasLayer.new()
	_ui.set_script(UI_SCRIPT)
	add_child(_ui)

	var spawn: Dictionary = city["player_spawns"][0]
	player.global_position = Vector3(spawn["x"], SPAWN_HEIGHT, spawn["z"])
	_player = player
	_camera_rig = camera_rig
	player.set_camera_rig(camera_rig)
	camera_rig.set_target(player)
	player.locomotion_changed.connect(_ui.hud.set_locomotion)
	_ui.hud.set_locomotion(player.get_locomotion_state())

	_weapon = WeaponController.new()
	add_child(_weapon)
	_weapon.ammo_changed.connect(_ui.hud.set_ammo)
	_weapon.setup(camera_rig.camera, player)
	_health = GameHealth.create(Tuning.PLAYER_MAX_HEALTH)
	_ui.hud.set_health(_health_line())
	_spawn_loot()
	_spawn_vehicles()


## Vehicles on reachable ground: two bikes, two cars, a helicopter and a fighter jet. The spots use their own seed.
func _spawn_vehicles() -> void:
	var rng := SeededRng.new(CITY_SEED + 3)
	var kinds := ["bike", "bike", "car", "car", "helicopter", "jet"]
	var spots: Array = CityGenerator._pick_points(rng, city["nav"], city["reach"], city["player_spawns"], kinds.size(), 30.0, 12.0)
	var sfx: Sfx = _weapon.sfx
	for i in mini(kinds.size(), spots.size()):
		var v := Vehicle.new()
		v.setup(kinds[i], sfx)
		v.position = Vector3(spots[i].x, GROUND_TOP, spots[i].y)
		v.destroyed.connect(_on_vehicle_destroyed)
		add_child(v)


## E (or the USE button) gets in the nearest working vehicle, or gets out of the one being driven.
## While driving, the rider is seated on the vehicle and follows it.
func _process(_delta: float) -> void:
	if _player == null:
		return
	if _driving != null:
		_seat_rider()
	if Input.is_action_just_pressed("interact"):
		if _driving != null:
			_exit_vehicle()
		else:
			_enter_nearest_vehicle()


func _enter_nearest_vehicle() -> void:
	var best: Vehicle = null
	var best_d := VEHICLE_REACH
	for node in get_children():
		if node is Vehicle and not node.is_wrecked():
			var d: float = node.global_position.distance_to(_player.global_position)
			if d < best_d:
				best_d = d
				best = node
	if best == null:
		return
	_driving = best
	best.set_driver(true)
	# The rider stops walking and stops colliding with the vehicle they sit in.
	_saved_layer = _player.collision_layer
	_saved_mask = _player.collision_mask
	_player.collision_layer = 0
	_player.collision_mask = 0
	_player.set_physics_process(false)
	(_player.model as CharacterModel).set_seated(true)
	_camera_rig.set_target(best)
	_seat_rider()


func _seat_rider() -> void:
	var v := _driving
	var seat := v.global_transform * v.seat_point()
	var basis := v.global_transform.basis.rotated(Vector3.UP, PI)  # the model faces +Z, the vehicle faces -Z
	_player.global_transform = Transform3D(basis, seat - Vector3.UP * SEAT_HIP_HEIGHT)


func _exit_vehicle() -> void:
	var v := _driving
	if bool(v.spec["air"]) and v.global_position.y > 1.0:
		return  # land first: an aircraft cannot be left in the air
	var side := v.global_transform.basis.x * 2.0
	_end_driving(v.global_position + side)


func _on_vehicle_destroyed(v: Vehicle) -> void:
	if v == _driving:
		_end_driving(Vector3(v.global_position.x, GROUND_TOP + SPAWN_HEIGHT, v.global_position.z))


func _end_driving(at: Vector3) -> void:
	_driving.set_driver(false)
	_driving = null
	(_player.model as CharacterModel).set_seated(false)
	_player.collision_layer = _saved_layer
	_player.collision_mask = _saved_mask
	_player.set_physics_process(true)
	_player.global_transform = Transform3D(Basis(), at)
	_camera_rig.set_target(_player)


## Background pedestrians, one per enemy spawn point (up to 8). Each has a random appearance from a fixed seed.
func _spawn_civilians() -> void:
	var rng := SeededRng.new(CITY_SEED + 1)
	var spawns: Array = city["enemy_spawns"]
	for i in mini(CIVILIAN_COUNT, spawns.size()):
		var appearance := CharacterAppearance.random(rng)
		add_child(Civilian.create(city["nav"], city["reach"], rng, spawns[i], appearance))


## Generator pickups (ammo and medkits) plus random extra pickups, all on reachable ground.
## The extra spots use their own seed, so the generated city stays the same as the prototype's.
func _spawn_loot() -> void:
	var rng := SeededRng.new(CITY_SEED + 2)
	var spots: Array = []
	for spec in city["pickup_specs"]:
		spots.append({"pos": Vector2(spec["x"], spec["z"]), "kind": spec["type"], "weapon": ""})
	var extra: Array = CityGenerator._pick_points(rng, city["nav"], city["reach"], city["player_spawns"], LOOT_EXTRA, 22.0, 6.0)
	var weapon_ids: Array = WeaponCatalog.ids()
	for pt in extra:
		var roll := rng.next_float()
		var kind := "AMMO" if roll < 0.4 else ("MEDKIT" if roll < 0.7 else "WEAPON")
		var weapon_id := ""
		if kind == "WEAPON":
			weapon_id = rng.pick(weapon_ids)
		spots.append({"pos": pt, "kind": kind, "weapon": weapon_id})
	for s in spots:
		var pickup := LootPickup.new()
		pickup.setup(s["kind"], s["weapon"])
		pickup.position = Vector3(s["pos"].x, 0.6, s["pos"].y)
		pickup.collected.connect(_on_loot_collected)
		add_child(pickup)


func _on_loot_collected(pickup: LootPickup) -> void:
	match pickup.kind:
		"AMMO":
			_weapon.add_ammo(Tuning.PICKUP_AMMO_AMOUNT)
			_weapon.sfx.play("pickup")
		"MEDKIT":
			GameHealth.heal(_health, Tuning.PICKUP_MEDKIT_HEAL)
			_weapon.sfx.play("heal")
			_ui.hud.set_health(_health_line())
		"WEAPON":
			_weapon.pickup_weapon(pickup.weapon_id)
	pickup.queue_free()


## Background music starts on the first tap or key press, because browsers block audio until then.
func _input(event: InputEvent) -> void:
	if _music_started or _weapon == null or _weapon.sfx == null:
		return
	var pressed := (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) and event.is_pressed()
	if pressed:
		_weapon.sfx.start_music()
		_music_started = true


func _health_line() -> String:
	return "HP %d / %d" % [_health["value"], _health["max"]]


func _add_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.7, 0.78, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.66)
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = false  # shadows are off until the mobile budget is profiled
	add_child(sun)


func _build_ground() -> void:
	var ground := CityMeshBuilder.new()
	ground.add_ground_rects(CityGroundPlan.build(city["blocks"]))
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = ground.to_array_mesh()
	mesh_instance.material_override = _vertex_material()
	add_child(mesh_instance)

	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(GROUND_HALF * 2.0, 0.4, GROUND_HALF * 2.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, GROUND_TOP - 0.2, 0.0)
	body.add_child(collider)
	add_child(body)


## Buildings, walls and props: each one is its own Destructible body with its own mesh, so it can be damaged and
## destroyed alone. Enterable buildings become rooms built from BuildingInterior parts.
func _build_objects() -> void:
	var obstacles: Array = city["obstacle_list"]
	var specs: Array = city["building_specs"]
	var nav: Dictionary = city["nav"]
	var reach: PackedByteArray = city["reach"]
	var rooms := 0
	for i in obstacles.size():
		var o: Dictionary = obstacles[i]
		var obstacle_kind: String = o["kind"]
		var height: float = o["height"]
		var size := Vector3(o["halfX"] * 2.0, height, o["halfZ"] * 2.0)
		var visual := CityMeshBuilder.new()
		var body := Destructible.new()
		var colour: Color
		var built_rooms := false
		if obstacle_kind == "building":
			var spec: Dictionary = specs[i]
			var base := _hex(WALL_HEX.get(spec["style"], DEFAULT_HEX))
			var tint: Array = spec["tint"]
			colour = Color(minf(1.0, base.r * tint[0]), minf(1.0, base.g * tint[1]), minf(1.0, base.b * tint[2]))
			var parts := BuildingInterior.plan(o, BuildingInterior.door_side(o, nav, reach))
			if not parts.is_empty():
				rooms += 1
				built_rooms = true
				for p in parts:
					_add_part(visual, body, p, colour)
		else:
			colour = _hex(KIND_HEX.get(obstacle_kind, DEFAULT_HEX))
		if not built_rooms:
			_add_box(visual, body, o["x"], 0.0, o["z"], size.x, height, size.z, colour, false, true)
		var kind_name := obstacle_kind if obstacle_kind == "building" or obstacle_kind == "wall" else "prop"
		body.setup(kind_name, Destructible.max_health_for(kind_name, height), size, Vector3(o["x"], 0.0, o["z"]), colour)
		var mi := MeshInstance3D.new()
		mi.mesh = visual.to_array_mesh()
		mi.material_override = _vertex_material()
		body.add_visual(mi)
		body.hit.connect(_on_object_hit)
		body.destroyed.connect(_on_object_destroyed)
		add_child(body)
	city["rooms"] = rooms


func _on_object_hit(_at: Vector3, _kind: String) -> void:
	if _weapon != null and _weapon.sfx != null:
		_weapon.sfx.play("impact")


func _on_object_destroyed(_at: Vector3, kind: String) -> void:
	if _weapon == null or _weapon.sfx == null:
		return
	_weapon.sfx.play("boom" if kind == "building" or kind == "wall" else "impact")


## One interior part from BuildingInterior.plan. Floors are visual only; everything else also collides.
func _add_part(visual: CityMeshBuilder, body: StaticBody3D, p: Dictionary, wall_colour: Color) -> void:
	var kind: String = p["kind"]
	var colour := wall_colour
	if INTERIOR_HEX.has(kind):
		colour = _hex(INTERIOR_HEX[kind])
	var bottom := kind == "ceiling" or kind == "cap"
	_add_box(visual, body, p["cx"], p["y0"], p["cz"], p["w"], p["h"], p["d"], colour, bottom, kind != "floor")


func _add_box(visual: CityMeshBuilder, body: StaticBody3D, cx: float, y0: float, cz: float, w: float, h: float, d: float, colour: Color, bottom: bool, collide: bool) -> void:
	visual.box(cx, y0, cz, w, h, d, colour, true, bottom)
	if not collide:
		return
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, d)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(cx, y0 + h / 2.0, cz)
	body.add_child(collider)


func _vertex_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	return mat


## sRGB hex to linear RGB, the same conversion as CityGroundPlan.
func _hex(value: int) -> Color:
	return Color(_linear((value >> 16) & 255), _linear((value >> 8) & 255), _linear(value & 255))


func _linear(channel: int) -> float:
	return pow(float(channel) / 255.0, 2.2)
