extends CharacterBody3D
class_name Vehicle
## Drivable vehicle built from boxes, cylinders and spheres: motorbike, car, helicopter or fighter jet.
## Ground vehicles drive and fall with gravity; Space is the handbrake. Air vehicles fly; Space climbs and C descends.
## Only the driver moves a vehicle. A vehicle wrecks when its health runs out.

signal destroyed(vehicle: Vehicle)

const GRAVITY := 20.0
const GLASS_HEX := 0x18222c

var kind: String = "car"
var spec: Dictionary = {}
var speed: float = 0.0
var heading: float = 0.0
var altitude: float = 0.0
var health: float = 100.0
var driver_on: bool = false

const EYE_ABOVE_SEAT := 0.7  # metres from the seat to the rider's eyes
const CAR_EYE_ABOVE_SEAT := 0.25  # the car's roof is low, so the driver's eyes sit closer to the seat

var _wheel_spins: Array = []
## NPC driving: a looping route of world (x, z) points. An NPC car stops being on autopilot when a player gets in.
var autopilot := false
var _route: Array = []
var _route_index := 0
var _stuck_time := 0.0
const NPC_CRUISE := 0.6  # throttle an NPC drives at
const NPC_WAYPOINT_REACH := 4.0  # metres from a waypoint before it counts as reached
const NPC_STUCK_SECONDS := 2.5  # stopped this long against something: skip to the next waypoint
var _front_wheels: Array = []
var _steer_visual := 0.0
var _sfx: Sfx = null
var _engine: AudioStreamPlayer = null
var _rotor: Node3D = null
var _tail_rotor: Node3D = null
var _dead: bool = false
var _crash_cooldown: float = 0.0
var _meshes: Array = []
var _size: Vector3 = Vector3.ONE


func setup(vehicle_kind: String, sfx: Sfx) -> void:
	kind = vehicle_kind
	spec = VehicleRules.CATALOG[kind]
	health = float(spec["health"])
	_sfx = sfx
	_size = _collision_size()
	var shape := BoxShape3D.new()
	shape.size = _size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0.0, _size.y * 0.5, 0.0)
	add_child(col)
	var hex := int(spec["colour"])
	match kind:
		"bike":
			_bike(hex)
		"car":
			_car(hex)
		"helicopter":
			_helicopter(hex)
		_:
			_jet(hex)
	if kind != "car":
		_add_detail_mesh(kind, hex)
	if _sfx != null:
		_engine = _sfx.make_loop(_loop_kind())
		add_child(_engine)
		_engine.stop()


func is_wrecked() -> bool:
	return _dead


## Where a rider sits, in this vehicle's local space (feet level with the vehicle's seat height).
func seat_point() -> Vector3:
	if kind == "car":
		return Vector3(CarParts.DRIVER_X, _seat_height(), CarParts.SEAT_Z)
	return Vector3(0.0, _seat_height(), 0.0)


## Where the rider's eyes are, in this vehicle's local space, for the inside camera.
func eye_point() -> Vector3:
	var above := CAR_EYE_ABOVE_SEAT if kind == "car" else EYE_ABOVE_SEAT
	return seat_point() + Vector3(0.0, above, 0.0)


## Gives an NPC vehicle a looping route. An empty route leaves it parked.
func set_route(points: Array) -> void:
	_route = points
	_route_index = 0
	autopilot = not points.is_empty()


func set_driver(on: bool) -> void:
	if _dead:
		return
	if on:
		autopilot = false
	driver_on = on
	if _engine == null:
		return
	if on:
		_engine.play()
	else:
		_engine.stop()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var throttle := 0.0
	var steer := 0.0
	var climb := 0.0
	var handbrake := false
	if driver_on:
		var mv: Vector2 = get_node("/root/GameInput").get_move_vector()
		var pedal := 0.0
		if Input.is_action_pressed("drive_gas"):
			pedal += 1.0
		if Input.is_action_pressed("drive_brake"):
			pedal -= 1.0
		throttle = clampf(mv.y + pedal, -1.0, 1.0)
		steer = mv.x
		if bool(spec["air"]):
			if Input.is_action_pressed("jump"):
				climb += 1.0
			if Input.is_action_pressed("crouch"):
				climb -= 1.0
		else:
			handbrake = Input.is_action_pressed("jump")
	elif autopilot:
		var ai := _autopilot_inputs(delta)
		throttle = ai.y
		steer = ai.x
	if handbrake:
		speed = VehicleRules.next_handbrake(speed, spec, delta)
	else:
		speed = VehicleRules.next_speed(speed, throttle, spec, delta)
	heading = VehicleRules.next_heading(heading, steer, speed, spec, delta)
	_steer_visual = steer
	rotation.y = heading
	var fwd := VehicleRules.forward_of(heading)
	if bool(spec["air"]):
		altitude = VehicleRules.next_altitude(altitude, climb, spec, delta)
		velocity = fwd * speed + Vector3.UP * clampf((altitude - global_position.y) * 4.0, -20.0, 20.0)
	else:
		velocity.x = fwd.x * speed
		velocity.z = fwd.z * speed
		velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	_crash_cooldown -= delta
	if _crash_cooldown <= 0.0 and _hit_wall():
		var damage := VehicleRules.crash_damage(speed)
		if damage > 0.0:
			_crash_cooldown = 0.4
			take_damage(damage, global_position)
			speed *= 0.3
	_update_audio()


func _process(delta: float) -> void:
	_animate_wheels(delta)
	if _rotor != null and (driver_on or altitude > 0.5):
		_rotor.rotation.y += delta * (14.0 + absf(speed) * 0.5)
	if _tail_rotor != null and (driver_on or altitude > 0.5):
		_tail_rotor.rotation.x += delta * 30.0


## Damage from a bullet, a punch or a crash. Returns true on the call that wrecks it.
func take_damage(amount: float, _at: Vector3) -> bool:
	if _dead:
		return false
	health = maxf(0.0, health - amount)
	if _sfx != null:
		_sfx.play("impact")
	if health > 0.0:
		return false
	_die()
	return true


func _die() -> void:
	_dead = true
	driver_on = false
	if _engine != null:
		_engine.stop()
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
	for m in _meshes:
		m.visible = false
	Effects.debris(get_parent(), global_position + Vector3.UP, _size, Color8(40, 40, 40), Destructible.debris_count(_size))
	if _sfx != null:
		_sfx.play("boom")
	destroyed.emit(self)


func _update_audio() -> void:
	if _engine == null or not driver_on:
		return
	var s := clampf(absf(speed) / float(spec["max_speed"]), 0.0, 1.0)
	_engine.pitch_scale = 0.8 + 0.9 * s
	_engine.volume_db = -12.0 + 9.0 * s


func _loop_kind() -> String:
	match kind:
		"bike":
			return "engine_bike"
		"car":
			return "engine_car"
		"helicopter":
			return "rotor"
	return "jet"


func _collision_size() -> Vector3:
	match kind:
		"bike":
			return Vector3(0.7, 1.3, 2.0)
		"car":
			return Vector3(2.0, 1.5, 4.2)
		"helicopter":
			return Vector3(2.2, 2.4, 3.4)
	return Vector3(2.2, 1.6, 5.0)


func _seat_height() -> float:
	match kind:
		"bike":
			return 1.0
		"car":
			return 0.95
		"helicopter":
			return 1.3
	return 1.1


## Motorbike: frame, tank, seat, fork, bars, two spoked wheels, exhaust and headlight.
func _bike(hex: int) -> void:
	_add_box(Vector3(0.0, 0.62, 0.05), Vector3(0.12, 0.12, 1.25), 0x3a3f46)
	_add_box(Vector3(0.0, 0.98, -0.12), Vector3(0.34, 0.26, 0.58), hex)
	_add_box(Vector3(0.0, 0.95, 0.42), Vector3(0.3, 0.12, 0.7), 0x1b1b1b)
	_add_box(Vector3(0.0, 0.8, 0.12), Vector3(0.14, 0.14, 0.6), 0x2a2a2a)
	_add_box(Vector3(0.0, 1.22, -0.62), Vector3(0.7, 0.05, 0.05), 0x161616)
	_add_box(Vector3(0.0, 0.7, -0.78), Vector3(0.1, 0.7, 0.1), 0x555b62)
	_add_cylinder(Vector3(0.22, 0.2, 0.6), 0.05, 0.6, 0x8c9399, "z")
	_add_wheel(Vector3(0.0, 0.35, -0.72), 0.35, 0.14)
	_add_wheel(Vector3(0.0, 0.35, 0.72), 0.35, 0.14)
	_add_sphere(Vector3(0.0, 1.05, -0.9), Vector3(0.12, 0.12, 0.08), 0xfff2c0)


## Car: built from named parts in CarParts (body, cabin, glass, lights, interior, four wheels that spin and steer).
func _car(hex: int) -> void:
	var parts := CarParts.new(self, hex).build()
	_meshes.append_array(parts.meshes)
	_wheel_spins = parts.spins
	_front_wheels = parts.steer


func _helicopter(hex: int) -> void:
	_add_sphere(Vector3(0.0, 1.4, 0.2), Vector3(0.95, 0.85, 1.3), hex)
	_add_glass_sphere(Vector3(0.0, 1.55, 1.0), Vector3(0.72, 0.6, 0.6))
	_add_box(Vector3(0.0, 1.55, -1.9), Vector3(0.4, 0.4, 2.8), hex)
	_add_box(Vector3(0.0, 1.85, -3.1), Vector3(0.12, 0.8, 0.5), hex)
	for x in [-0.8, 0.8]:
		_add_box(Vector3(x, 0.45, 0.2), Vector3(0.08, 0.08, 2.4), 0x222222)
		_add_box(Vector3(x * 0.8, 0.7, 0.8), Vector3(0.06, 0.5, 0.06), 0x222222)
		_add_box(Vector3(x * 0.8, 0.7, -0.4), Vector3(0.06, 0.5, 0.06), 0x222222)
	_rotor = Node3D.new()
	_rotor.position = Vector3(0.0, 2.25, 0.2)
	add_child(_rotor)
	var blade := BoxMesh.new()
	blade.size = Vector3(6.4, 0.04, 0.32)
	for angle in [0.0, PI / 2.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = blade
		mi.material_override = _mat(0x111111)
		mi.rotation.y = angle
		_rotor.add_child(mi)
	_tail_rotor = Node3D.new()
	_tail_rotor.position = Vector3(0.14, 1.85, -3.3)
	add_child(_tail_rotor)
	var tail_blade := BoxMesh.new()
	tail_blade.size = Vector3(0.04, 0.9, 0.12)
	var tb := MeshInstance3D.new()
	tb.mesh = tail_blade
	tb.material_override = _mat(0x111111)
	_tail_rotor.add_child(tb)


## Fighter jet: swept delta wings, nose cone, canopy, twin intakes, tail fins and an exhaust glow.
func _jet(hex: int) -> void:
	_add_cylinder(Vector3(0.0, 1.0, 0.0), 0.6, 5.6, hex, "z")
	_add_cone(Vector3(0.0, 1.0, -3.2), 0.6, 1.2, hex)
	_add_glass_sphere(Vector3(0.0, 1.35, 0.9), Vector3(0.5, 0.35, 0.9))
	for side in [-1.0, 1.0]:
		_add_box(Vector3(side * 0.6 * 1.6, 0.9, 0.5), Vector3(2.2, 0.08, 2.4), hex, Vector3(0.0, -side * 0.45, 0.0))
		_add_box(Vector3(side * 0.8, 1.0, -2.2), Vector3(0.35, 0.8, 0.9), hex, Vector3(0.0, 0.0, side * 0.3))
		_add_box(Vector3(side * 0.6, 0.85, 1.4), Vector3(0.5, 0.5, 1.6), 0x2a2e33)
	_add_box(Vector3(0.0, 1.55, -2.2), Vector3(0.1, 0.9, 1.1), hex)
	_add_sphere(Vector3(0.0, 0.95, 3.0), Vector3(0.25, 0.25, 0.25), 0xffaa33)


func _add_box(pos: Vector3, size: Vector3, hex: int, rot: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(hex)
	add_child(mi)
	_meshes.append(mi)


func _add_sphere(pos: Vector3, scale_xyz: Vector3, hex: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_xyz * 2.0
	mi.material_override = _mat(hex)
	add_child(mi)
	_meshes.append(mi)


func _add_cylinder(pos: Vector3, radius: float, length: float, hex: int, axis: String) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = length
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.position = pos
	if axis == "z":
		mi.rotation.x = PI / 2.0
	elif axis == "x":
		mi.rotation.z = PI / 2.0
	mi.material_override = _mat(hex)
	add_child(mi)
	_meshes.append(mi)


func _add_cone(pos: Vector3, radius: float, length: float, hex: int) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = radius
	cyl.height = length
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.position = pos
	mi.rotation.x = -PI / 2.0
	mi.material_override = _mat(hex)
	add_child(mi)
	_meshes.append(mi)


func _add_wheel(pos: Vector3, radius: float, width: float) -> void:
	_add_cylinder(pos, radius, width, 0x1c1c1c, "x")
	_add_cylinder(pos, radius * 0.55, width + 0.02, 0xb8bec4, "x")


func _mat(hex: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color8((hex >> 16) & 255, (hex >> 8) & 255, hex & 255)
	m.roughness = 0.6
	return m


## Tinted, see-through glass, so the seats and dashboard behind it show.
func _glass_mat() -> StandardMaterial3D:
	var m := _mat(GLASS_HEX)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	var c := m.albedo_color
	c.a = 0.4
	m.albedo_color = c
	return m


func _add_glass_box(pos: Vector3, size: Vector3) -> void:
	_add_box(pos, size, GLASS_HEX)
	(_meshes[_meshes.size() - 1] as MeshInstance3D).material_override = _glass_mat()


func _add_glass_sphere(pos: Vector3, scale_xyz: Vector3) -> void:
	_add_sphere(pos, scale_xyz, GLASS_HEX)
	(_meshes[_meshes.size() - 1] as MeshInstance3D).material_override = _glass_mat()


## Trim, lights, mirrors, exhausts and interior parts from VehicleDetails, in one mesh so it adds a single draw call.
func _add_detail_mesh(vehicle_kind: String, hex: int) -> void:
	var mesh := VehicleDetails.build(vehicle_kind, hex)
	if mesh.get_surface_count() == 0:
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	_meshes.append(mi)


## Car wheels turn with the road speed, and the front pair turns with the steering.
func _animate_wheels(delta: float) -> void:
	for spin in _wheel_spins:
		var node := spin as Node3D
		node.rotation.x = wrapf(node.rotation.x + speed * delta / CarParts.WHEEL_RADIUS, -TAU, TAU)
	for hub in _front_wheels:
		(hub as Node3D).rotation.y = _steer_visual * CarParts.STEER_LIMIT


## Steering and throttle for an NPC on its route: x = steer, y = throttle.
func _autopilot_inputs(delta: float) -> Vector2:
	var pos := Vector2(global_position.x, global_position.z)
	var target: Vector2 = _route[_route_index]
	if pos.distance_to(target) < NPC_WAYPOINT_REACH:
		_route_index = (_route_index + 1) % _route.size()
		target = _route[_route_index]
	var to := target - pos
	var wanted := VehicleRules.heading_to(to.x, to.y)
	var diff := wrapf(heading - wanted, -PI, PI)
	var steer := clampf(diff * 2.0, -1.0, 1.0)
	var throttle := NPC_CRUISE if absf(diff) < 1.0 else NPC_CRUISE * 0.5
	if absf(speed) < 0.5:
		_stuck_time += delta
		if _stuck_time > NPC_STUCK_SECONDS:
			_stuck_time = 0.0
			_route_index = (_route_index + 1) % _route.size()
	else:
		_stuck_time = 0.0
	return Vector2(steer, throttle)


## True if the slide touched something steep (a wall, a car, a pillar). Driving on the road also reports
## contacts with the ground, and those are not crashes.
func _hit_wall() -> bool:
	for i in get_slide_collision_count():
		if VehicleRules.is_wall_hit(get_slide_collision(i).get_normal()):
			return true
	return false
