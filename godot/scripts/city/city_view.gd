extends Node3D
## City view (P6). Builds the P5 city data as boxes with collision, plus the P6 ground and road rectangles.
## Buildings, walls and props are one merged mesh for now. Vehicles are drivable and destructible. Enterable buildings
## become one-storey rooms (BuildingInterior). Second floors and building destruction are not built yet.
## Opened from the title page with ?map=city (web) or --map=city (desktop). The default Stage 1 level is unchanged.
## Loot (ammo, medkits, weapons) and vehicles are scattered over reachable ground. Placeholder only: flat vertex colours,
## no facade textures, no shadows. Not yet tested on a phone.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const CAMERA_SCENE := preload("res://scenes/camera/camera_rig.tscn")
const UI_SCRIPT := preload("res://scripts/ui/ui_root.gd")
const CITY_SEED := 4242
const VEHICLE_REACH := 3.5  # metres from the player to the vehicle that E gets into
const SEAT_HIP_HEIGHT := 0.9  # hip height of the character model, so a rider's hips sit on the seat
const CIVILIAN_COUNT := 8
const TRAFFIC_DRIVING := 4  # NPC cars that drive a loop; the rest of the traffic is parked
const TRAFFIC_HALF_LOOP := 10.0  # half the side of a traffic loop, in metres
const LOOT_EXTRA := 36  # random pickups on top of the generator's 18
const SPAWN_HEIGHT := 0.3
const GROUND_HALF := 420.0  # matches the ground rectangle in CityGroundPlan
const GROUND_TOP := 0.06  # top of the sidewalks, the highest ground surface

## Placeholder colours (sRGB hex from the prototype's facade and prop palettes).
const WALL_HEX := {"glass": 0x33485a, "concrete": 0x9a9a94, "brick": 0x8a4f3f, "stucco": 0xd6c9ad, "industrial": 0x7d8587}
const KIND_HEX := {"wall": 0xb8b2a6, "tree": 0x3f6b35, "fence": 0x6b7074, "barrier": 0xd9a441, "lamp": 0x3a3d40, "trafficLight": 0x2b2e31, "sign": 0x3a6fa0, "hydrant": 0xc23b2e, "bench": 0x8a6a45, "bin": 0x3f4a3f}
const INTERIOR_HEX := {"floor": 0x8a8478, "ceiling": 0xd8d2c4, "furniture": 0x7a5c3c, "bed": 0x6d7f9c, "shelf": 0x6b4f33, "glass": 0x9fc6d8}
const DEFAULT_HEX := 0x888888
const MINIMAP_PX := 256  # minimap resolution: about 3.3 m per pixel over the whole city
const MINIMAP_GROUND := Color(0.29, 0.33, 0.27)
const MINIMAP_BUILDING := Color(0.42, 0.43, 0.46)
const MINIMAP_TREE := Color(0.2, 0.36, 0.16)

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
var _cockpit := false  # the view from inside the vehicle being driven
var _marker_timer := 0.0
const VEHICLE_MARKER_INTERVAL := 0.25  # seconds between minimap refreshes, so moving NPC cars stay on the map
const VEHICLE_MARKER_COLOURS := {
	"bike": Color(0.75, 0.5, 1.0),
	"car": Color(1.0, 0.45, 0.35),
	"helicopter": Color(0.35, 0.95, 0.95),
	"jet": Color(0.5, 1.0, 0.45),
}


## One minimap marker per working vehicle, coloured by kind. Wrecks are left off the map.
func _vehicle_markers() -> Array:
	var markers: Array = []
	for node in get_children():
		if node is Vehicle and not node.is_wrecked():
			var v := node as Vehicle
			var p := Vector2(v.global_position.x, v.global_position.z)
			markers.append({"pos": p, "colour": VEHICLE_MARKER_COLOURS.get(v.kind, Color.WHITE)})
	return markers
var _ground_rects: Array = []


func _ready() -> void:
	_add_environment()
	city = CityGenerator.generate(SeededRng.new(CITY_SEED))
	_build_ground()
	_build_objects()
	_spawn_civilians()

	var player: PlayerController = PLAYER_SCENE.instantiate()
	add_child(player)
	(player.model as CharacterModel).apply(CharacterSave.load_appearance())
	BodyChoice.apply_saved(player.model as CharacterModel)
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
	_ui.attach(player, _weapon, _build_minimap_image(), _map_bounds(), [])


## The minimap image: ground rectangles from the same plan as the ground mesh, then every obstacle as a footprint.
func _build_minimap_image() -> Image:
	var img := Image.create_empty(MINIMAP_PX, MINIMAP_PX, false, Image.FORMAT_RGBA8)
	img.fill(MINIMAP_GROUND)
	var bounds := _map_bounds()
	for r in _ground_rects:
		var c: Array = r["color"]
		MinimapRules.fill_world_rect(img, bounds, MINIMAP_PX, r["xa"], r["za"], r["xb"], r["zb"], Color(c[0], c[1], c[2]))
	for o in city["obstacle_list"]:
		var hx: float = o["halfX"]
		var hz: float = o["halfZ"]
		var colour := MINIMAP_TREE if o["kind"] == "tree" else MINIMAP_BUILDING
		MinimapRules.fill_world_rect(img, bounds, MINIMAP_PX, o["x"] - hx, o["z"] - hz, o["x"] + hx, o["z"] + hz, colour)
	return img


func _map_bounds() -> Rect2:
	return Rect2(-GROUND_HALF, -GROUND_HALF, GROUND_HALF * 2.0, GROUND_HALF * 2.0)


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
	_spawn_traffic(spots, sfx)


## NPC traffic: cars and bikes spread over the reachable ground. The first TRAFFIC_DRIVING of them drive a small loop
## around their spot; the rest are parked. Their own seed keeps the spots the same on every run.
func _spawn_traffic(player_vehicle_spots: Array, sfx: Sfx) -> void:
	var rng := SeededRng.new(CITY_SEED + 4)
	var kinds := ["car", "car", "bike", "car", "car", "bike", "car", "bike"]
	var avoid: Array = city["player_spawns"].duplicate()
	avoid.append_array(player_vehicle_spots)
	var spots: Array = CityGenerator._pick_points(rng, city["nav"], city["reach"], avoid, kinds.size(), 30.0, 12.0)
	for i in mini(kinds.size(), spots.size()):
		var spot: Vector2 = spots[i]
		var v := Vehicle.new()
		v.setup(kinds[i], sfx)
		v.position = Vector3(spot.x, GROUND_TOP, spot.y)
		v.destroyed.connect(_on_vehicle_destroyed)
		add_child(v)
		if i < TRAFFIC_DRIVING:
			var h := TRAFFIC_HALF_LOOP
			var route: Array = [
				spot + Vector2(-h, -h), spot + Vector2(h, -h), spot + Vector2(h, h), spot + Vector2(-h, h)]
			v.set_route(route)


## E (or the USE button) gets in the nearest working vehicle, or gets out of the one being driven.
## While driving, the rider is seated on the vehicle and follows it.
func _process(delta: float) -> void:
	if _player == null:
		return
	_marker_timer -= delta
	if _marker_timer <= 0.0:
		_marker_timer = VEHICLE_MARKER_INTERVAL
		_ui.minimap.set_markers(_vehicle_markers())
	if _driving != null:
		_seat_rider()
		if Input.is_action_just_pressed("camera_view"):
			_toggle_cockpit()
		_ui.touch.set_speed_kmh(VehicleRules.kmh(_driving.speed))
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
	_ui.touch.set_vehicle_mode(true, bool(best.spec["air"]))
	_seat_rider()


## VIEW switches between the chase camera and the view from the driver's seat.
func _toggle_cockpit() -> void:
	_cockpit = not _cockpit
	_camera_rig.set_cockpit(_cockpit, _driving.eye_point())
	(_player.model as CharacterModel).visible = not _cockpit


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
	_cockpit = false
	_camera_rig.set_cockpit(false)
	(_player.model as CharacterModel).visible = true
	_ui.touch.set_vehicle_mode(false)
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
	_ground_rects = CityGroundPlan.build(city["blocks"])
	ground.add_ground_rects(_ground_rects)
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


## Buildings, walls and props: one visual mesh and one StaticBody3D, as before. Enterable buildings become rooms.
## Per-object meshes were tried and removed: after that change the whole world stopped drawing on the device.
func _build_objects() -> void:
	var visual := CityMeshBuilder.new()
	var body := StaticBody3D.new()
	var obstacles: Array = city["obstacle_list"]
	var specs: Array = city["building_specs"]
	var nav: Dictionary = city["nav"]
	var reach: PackedByteArray = city["reach"]
	var rooms := 0
	for i in obstacles.size():
		var o: Dictionary = obstacles[i]
		var colour: Color
		if o["kind"] == "building":
			var spec: Dictionary = specs[i]
			var base := _hex(WALL_HEX.get(spec["style"], DEFAULT_HEX))
			var tint: Array = spec["tint"]
			colour = Color(minf(1.0, base.r * tint[0]), minf(1.0, base.g * tint[1]), minf(1.0, base.b * tint[2]))
			var parts := BuildingInterior.plan(o, BuildingInterior.door_side(o, nav, reach))
			if not parts.is_empty():
				rooms += 1
				for p in parts:
					_add_part(visual, body, p, colour)
				continue
		else:
			colour = _hex(KIND_HEX.get(o["kind"], DEFAULT_HEX))
		_add_box(visual, body, o["x"], 0.0, o["z"], o["halfX"] * 2.0, o["height"], o["halfZ"] * 2.0, colour, false, true)

	city["rooms"] = rooms
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = visual.to_array_mesh()
	mesh_instance.material_override = _vertex_material()
	add_child(mesh_instance)
	add_child(body)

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
