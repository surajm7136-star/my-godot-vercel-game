extends Node3D
## City view (P6). Builds the P5 city data as placeholder boxes with collision, plus the P6 ground and road rectangles.
## Opened from the title page with ?map=city (web) or --map=city (desktop). The default Stage 1 level is unchanged.
## Placeholder only: flat vertex colours, no facade textures, no shadows. Not yet tested on a phone.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const CAMERA_SCENE := preload("res://scenes/camera/camera_rig.tscn")
const UI_SCRIPT := preload("res://scripts/ui/ui_root.gd")
const CITY_SEED := 4242
const CIVILIAN_COUNT := 8
const SPAWN_HEIGHT := 0.3
const GROUND_HALF := 420.0  # matches the ground rectangle in CityGroundPlan
const GROUND_TOP := 0.06  # top of the sidewalks, the highest ground surface

## Placeholder colours (sRGB hex from the prototype's facade and prop palettes).
const WALL_HEX := {"glass": 0x33485a, "concrete": 0x9a9a94, "brick": 0x8a4f3f, "stucco": 0xd6c9ad, "industrial": 0x7d8587}
const KIND_HEX := {"wall": 0xb8b2a6, "tree": 0x3f6b35, "fence": 0x6b7074, "barrier": 0xd9a441, "lamp": 0x3a3d40, "trafficLight": 0x2b2e31, "sign": 0x3a6fa0, "hydrant": 0xc23b2e, "bench": 0x8a6a45, "bin": 0x3f4a3f}
const DEFAULT_HEX := 0x888888

var city: Dictionary = {}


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
	var ui = CanvasLayer.new()
	ui.set_script(UI_SCRIPT)
	add_child(ui)

	var spawn: Dictionary = city["player_spawns"][0]
	player.global_position = Vector3(spawn["x"], SPAWN_HEIGHT, spawn["z"])
	player.set_camera_rig(camera_rig)
	camera_rig.set_target(player)
	player.locomotion_changed.connect(ui.hud.set_locomotion)
	ui.hud.set_locomotion(player.get_locomotion_state())


## Background pedestrians, one per enemy spawn point (up to 8). Each has a random appearance from a fixed seed.
func _spawn_civilians() -> void:
	var rng := SeededRng.new(CITY_SEED + 1)
	var spawns: Array = city["enemy_spawns"]
	for i in mini(CIVILIAN_COUNT, spawns.size()):
		var appearance := CharacterAppearance.random(rng)
		add_child(Civilian.create(city["nav"], city["reach"], rng, spawns[i], appearance))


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


## Buildings, props and walls: one visual mesh and one StaticBody3D with a box per obstacle.
func _build_objects() -> void:
	var visual := CityMeshBuilder.new()
	var body := StaticBody3D.new()
	var obstacles: Array = city["obstacle_list"]
	var specs: Array = city["building_specs"]
	for i in obstacles.size():
		var o: Dictionary = obstacles[i]
		var colour: Color
		if o["kind"] == "building":
			var spec: Dictionary = specs[i]
			var base := _hex(WALL_HEX.get(spec["style"], DEFAULT_HEX))
			var tint: Array = spec["tint"]
			colour = Color(minf(1.0, base.r * tint[0]), minf(1.0, base.g * tint[1]), minf(1.0, base.b * tint[2]))
		else:
			colour = _hex(KIND_HEX.get(o["kind"], DEFAULT_HEX))
		visual.box(o["x"], 0.0, o["z"], o["halfX"] * 2.0, o["height"], o["halfZ"] * 2.0, colour)

		var shape := BoxShape3D.new()
		shape.size = Vector3(o["halfX"] * 2.0, o["height"], o["halfZ"] * 2.0)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = Vector3(o["x"], o["height"] / 2.0, o["z"])
		body.add_child(collider)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = visual.to_array_mesh()
	mesh_instance.material_override = _vertex_material()
	add_child(mesh_instance)
	add_child(body)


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
