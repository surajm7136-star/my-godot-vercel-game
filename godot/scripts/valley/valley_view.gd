extends Node3D
## River valley map, stage 1. Shaped terrain with a carved river, a flowing river surface, displaced rocks and one stone
## cottage built course by course from instanced blocks. Lighting: shadow-mapped sun, fog, bloom and colour adjustment.
## Not built yet: the waterfall, moss, foliage, PBR detail textures, mist, fireflies and the sunset cycle.
## Shape rules live in ValleyRules and are tested headless. Look and performance are not yet checked on a device.
## Opened with ?map=valley (web) or --map=valley (desktop).

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const CAMERA_SCENE := preload("res://scenes/camera/camera_rig.tscn")
const UI_SCRIPT := preload("res://scripts/ui/ui_root.gd")
const SEED := 7
const SIZE := 120.0
const GRID := 48
const CELL := SIZE / float(GRID)
const WATER_Y := 0.0
const WATER_HALF_WIDTH := 4.0
const ROCK_COUNT := 6
const ROCK_RINGS := 12
const ROCK_SEGS := 16
const COTTAGE_POS := Vector2(-22.0, -18.0)
const COTTAGE_W := 6.0
const COTTAGE_H := 3.0
const COURSE_H := 0.5
const BLOCK_W := 1.0
const WALL_T := 0.5
const SHOWCASE_PATH := "res://assets/characters/showcase.glb"
const SHOWCASE_POS := Vector2(-8.0, 24.0)
const MINIMAP_PX := 128  # about 1 m per pixel over the 120 m valley

var _heights := PackedFloat32Array()
var _water_mat: ShaderMaterial = null
var _player: PlayerController = null
var _camera_rig: ThirdPersonCamera = null


func _ready() -> void:
	_add_environment()
	_heights = _sample_heights()
	_build_terrain()
	_build_river()
	_build_rocks()
	_build_cottage()
	_build_showcase()
	_spawn_player()


func _process(_delta: float) -> void:
	if _water_mat != null:
		_water_mat.set_shader_parameter("flow", ValleyRules.flow_offset(Time.get_ticks_msec() / 1000.0, 0.15))


func _sample_heights() -> PackedFloat32Array:
	var n := GRID + 1
	var out := PackedFloat32Array()
	out.resize(n * n)
	for zi in n:
		for xi in n:
			out[zi * n + xi] = ValleyRules.height(_grid_x(xi), _grid_z(zi), SEED)
	return out


func _grid_x(xi: int) -> float:
	return -SIZE * 0.5 + float(xi) * CELL


func _grid_z(zi: int) -> float:
	return -SIZE * 0.5 + float(zi) * CELL


func _build_terrain() -> void:
	var n := GRID + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in GRID:
		for xi in GRID:
			var corners := [Vector2i(xi, zi), Vector2i(xi + 1, zi), Vector2i(xi, zi + 1), Vector2i(xi + 1, zi + 1)]
			for c in [corners[0], corners[2], corners[1], corners[1], corners[2], corners[3]]:
				var h := _heights[c.y * n + c.x]
				st.set_color(_ground_colour(h))
				st.add_vertex(Vector3(_grid_x(c.x), h, _grid_z(c.y)))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)
	# Collision comes from the same triangles as the visible ground, so the two cannot drift apart.
	_add_trimesh_collision(mi)


## Adds collision from a mesh's triangles, on both faces. Concave collision is one-sided by default, so a character
## could fall through the ground from above or get stuck when approaching from below.
func _add_trimesh_collision(mi: MeshInstance3D) -> void:
	mi.create_trimesh_collision()
	for body in mi.get_children():
		if body is StaticBody3D:
			for col in body.get_children():
				if col is CollisionShape3D and col.shape is ConcavePolygonShape3D:
					col.shape.backface_collision = true


## Low ground is wet green-brown, higher ground greyer. Placeholder until PBR materials are added.
func _ground_colour(h: float) -> Color:
	var t := clampf((h + 2.0) / 20.0, 0.0, 1.0)
	return Color(0.22, 0.32, 0.16).lerp(Color(0.42, 0.42, 0.36), t)


func _build_river() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := GRID * 2
	for k in steps:
		var z0 := -SIZE * 0.5 + SIZE * float(k) / float(steps)
		var z1 := -SIZE * 0.5 + SIZE * float(k + 1) / float(steps)
		var c0 := ValleyRules.river_x(z0)
		var c1 := ValleyRules.river_x(z1)
		var a := Vector3(c0 - WATER_HALF_WIDTH, WATER_Y, z0)
		var b := Vector3(c0 + WATER_HALF_WIDTH, WATER_Y, z0)
		var d := Vector3(c1 - WATER_HALF_WIDTH, WATER_Y, z1)
		var e := Vector3(c1 + WATER_HALF_WIDTH, WATER_Y, z1)
		for p in [a, b, d, b, e, d]:
			st.set_uv(Vector2((p.x - (ValleyRules.river_x(p.z) - WATER_HALF_WIDTH)) / (WATER_HALF_WIDTH * 2.0), p.z * 0.05))
			st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = _water_shader()
	mi.material_override = _water_mat
	add_child(mi)


## Flowing surface: scrolling ripples and a Fresnel-like edge lighten. A simple placeholder, not the final water.
func _water_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 water_colour : source_color = vec4(0.18, 0.42, 0.52, 0.85);
uniform float flow = 0.0;
void fragment() {
	vec2 uv = UV + vec2(0.0, -flow);
	float ripple = sin(uv.y * 60.0 + sin(uv.x * 11.0) * 2.0) * 0.5 + 0.5;
	float edge = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = mix(water_colour.rgb, vec3(0.9, 0.95, 1.0), ripple * 0.06 + edge * 0.08);
	ALPHA = water_colour.a;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
}
"""
	return s


func _stone_material(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.92
	mat.metallic = 0.0
	return mat


## Rocks: each one is a sphere whose radius changes with direction (ValleyRules.rock_point).
func _build_rocks() -> void:
	for i in ROCK_COUNT:
		var x := (ValleyRules.hash2(i, 10, SEED) * 2.0 - 1.0) * 40.0
		var z := (ValleyRules.hash2(i, 11, SEED) * 2.0 - 1.0) * 40.0
		var base := 1.2 + ValleyRules.hash2(i, 12, SEED) * 1.5
		var y := ValleyRules.height(x, z, SEED) + base * 0.3
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rock_seed := SEED + i * 31
		for r in ROCK_RINGS:
			for s in ROCK_SEGS:
				var a := ValleyRules.rock_point(r, s, ROCK_RINGS, ROCK_SEGS, rock_seed, base)
				var b := ValleyRules.rock_point(r + 1, s, ROCK_RINGS, ROCK_SEGS, rock_seed, base)
				var c := ValleyRules.rock_point(r, s + 1, ROCK_RINGS, ROCK_SEGS, rock_seed, base)
				var d := ValleyRules.rock_point(r + 1, s + 1, ROCK_RINGS, ROCK_SEGS, rock_seed, base)
				for p in [a, b, c, c, b, d]:
					st.add_vertex(p)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mat := _stone_material(Color(0.42, 0.41, 0.39))
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		mi.position = Vector3(x, y, z)
		add_child(mi)
		_add_trimesh_collision(mi)


## One cottage: four walls of stone blocks laid in courses, a box collider per wall, and a two-slope roof.
func _build_cottage() -> void:
	var base_y := ValleyRules.height(COTTAGE_POS.x, COTTAGE_POS.y, SEED)
	var centre := Vector3(COTTAGE_POS.x, base_y, COTTAGE_POS.y)
	var courses: Array = ValleyRules.cottage_courses(COTTAGE_W, COTTAGE_H, COURSE_H, BLOCK_W)
	var half := COTTAGE_W * 0.5
	var transforms: Array[Transform3D] = []
	for side in 4:
		var turn := Basis(Vector3.UP, float(side) * PI * 0.5)
		for p in courses:
			var local := Vector3(p.x, p.y, half - WALL_T * 0.5)
			transforms.append(Transform3D(turn, centre + turn * local))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var block := BoxMesh.new()
	block.size = Vector3(BLOCK_W * 0.96, COURSE_H * 0.92, WALL_T)
	mm.mesh = block
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var walls := MultiMeshInstance3D.new()
	walls.multimesh = mm
	walls.material_override = _stone_material(Color(0.62, 0.6, 0.56))
	add_child(walls)

	# Solid walls for collision: one box per side.
	var body := StaticBody3D.new()
	for side in 4:
		var turn := Basis(Vector3.UP, float(side) * PI * 0.5)
		var shape := BoxShape3D.new()
		shape.size = Vector3(COTTAGE_W, COTTAGE_H, WALL_T)
		var col := CollisionShape3D.new()
		col.shape = shape
		col.transform = Transform3D(turn, centre + turn * Vector3(0.0, COTTAGE_H * 0.5, half - WALL_T * 0.5))
		body.add_child(col)
	add_child(body)

	# Two roof slopes meeting at a ridge along the x axis.
	for side_sign in [-1.0, 1.0]:
		var roof := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(COTTAGE_W + 0.6, 0.25, COTTAGE_W * 0.62)
		roof.mesh = slab
		roof.material_override = _stone_material(Color(0.3, 0.2, 0.15))
		roof.position = centre + Vector3(0.0, COTTAGE_H + 0.9, side_sign * COTTAGE_W * 0.25)
		roof.rotation.x = -side_sign * 0.55
		add_child(roof)


## Showcase statue: the downloaded character model, if the release has one. It stands near the spawn, faces the spawn
## point, and plays its first animation. Skipped quietly when the file is missing.
func _build_showcase() -> void:
	if not ResourceLoader.exists(SHOWCASE_PATH):
		return
	var scene: PackedScene = load(SHOWCASE_PATH)
	var root := scene.instantiate() as Node3D
	if root == null:
		return
	var x := SHOWCASE_POS.x
	var z := SHOWCASE_POS.y
	root.position = Vector3(x, ValleyRules.height(x, z, SEED), z)
	root.rotation.y = atan2(0.0 - x, 30.0 - z)
	add_child(root)
	var anim := _find_animation_player(root)
	if anim != null and anim.get_animation_list().size() > 0:
		var names := anim.get_animation_list()
		anim.get_animation(names[0]).loop_mode = Animation.LOOP_LINEAR
		anim.play(names[0])


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	(_player.model as CharacterModel).apply(CharacterSave.load_appearance())
	BodyChoice.apply_saved(_player.model as CharacterModel)
	_camera_rig = CAMERA_SCENE.instantiate()
	add_child(_camera_rig)
	var ui = CanvasLayer.new()
	ui.set_script(UI_SCRIPT)
	add_child(ui)

	var spawn_x := 0.0
	var spawn_z := 30.0
	_player.global_position = Vector3(spawn_x, ValleyRules.height(spawn_x, spawn_z, SEED) + 0.3, spawn_z)
	_player.set_camera_rig(_camera_rig)
	_camera_rig.set_target(_player)
	_player.locomotion_changed.connect(ui.hud.set_locomotion)
	ui.hud.set_locomotion(_player.get_locomotion_state())
	var cottage_marker := {"pos": COTTAGE_POS, "colour": Color(1.0, 0.8, 0.4)}
	ui.attach(_player, null, _build_minimap_image(), _map_bounds(), [cottage_marker])


func _map_bounds() -> Rect2:
	return Rect2(-SIZE * 0.5, -SIZE * 0.5, SIZE, SIZE)


## Minimap image from the same height rule as the terrain, with the river drawn in water colour.
func _build_minimap_image() -> Image:
	var img := Image.create_empty(MINIMAP_PX, MINIMAP_PX, false, Image.FORMAT_RGBA8)
	var bounds := _map_bounds()
	var px_size := Vector2(MINIMAP_PX, MINIMAP_PX)
	for py in MINIMAP_PX:
		for px in MINIMAP_PX:
			var w := MinimapRules.map_to_world(Vector2(px + 0.5, py + 0.5), bounds, px_size)
			var colour: Color
			if absf(w.x - ValleyRules.river_x(w.y)) < WATER_HALF_WIDTH:
				colour = Color(0.18, 0.42, 0.52)
			else:
				colour = _ground_colour(ValleyRules.height(w.x, w.y, SEED))
			img.set_pixel(px, py, colour)
	return img


func _add_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.93, 0.7, 0.52)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.45, 0.42)
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.75, 0.6)
	env.fog_density = 0.008
	env.glow_enabled = true
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.1
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-14.0, -60.0, 0.0)
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
