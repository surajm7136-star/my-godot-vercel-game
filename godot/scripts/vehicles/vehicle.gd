extends CharacterBody3D
class_name Vehicle
## Drivable vehicle built from boxes and cylinders: motorbike, car, helicopter or fighter jet.
## Ground vehicles drive and fall with gravity. Air vehicles fly: throttle moves them forward, jump climbs, crouch descends.
## Only the driver moves a vehicle. A vehicle wrecks when its health runs out.

signal destroyed(vehicle: Vehicle)

const GRAVITY := 20.0

var kind: String = "car"
var spec: Dictionary = {}
var speed: float = 0.0
var heading: float = 0.0
var altitude: float = 0.0
var health: float = 100.0
var driver_on: bool = false
var _sfx: Sfx = null
var _engine: AudioStreamPlayer = null
var _rotor: Node3D = null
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
	if _sfx != null:
		_engine = _sfx.make_loop(_loop_kind())
		add_child(_engine)
		_engine.stop()


func is_wrecked() -> bool:
	return _dead


func set_driver(on: bool) -> void:
	if _dead:
		return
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
	if driver_on:
		var mv: Vector2 = get_node("/root/GameInput").get_move_vector()
		throttle = mv.y
		steer = mv.x
		if Input.is_action_pressed("jump"):
			climb += 1.0
		if Input.is_action_pressed("crouch"):
			climb -= 1.0
	speed = VehicleRules.next_speed(speed, throttle, spec, delta)
	heading = VehicleRules.next_heading(heading, steer, speed, spec, delta)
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
	if get_slide_collision_count() > 0 and _crash_cooldown <= 0.0:
		var damage := VehicleRules.crash_damage(speed)
		if damage > 0.0:
			_crash_cooldown = 0.4
			take_damage(damage, global_position)
			speed *= 0.3
	_update_audio()


func _process(delta: float) -> void:
	if _rotor != null and (driver_on or altitude > 0.5):
		_rotor.rotation.y += delta * (10.0 + absf(speed))


## Damage from a bullet, a punch or a crash. Returns true on the call that wrecks it.
func take_damage(amount: float, at: Vector3) -> bool:
	if _dead:
		return false
	health = maxf(0.0, health - amount)
	if _sfx != null:
		_sfx.play("impact")
	if health > 0.0:
		return false
	_die(at)
	return true


func _die(_at: Vector3) -> void:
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


func _bike(hex: int) -> void:
	_add_box(Vector3(0.0, 0.7, 0.1), Vector3(0.2, 0.4, 1.3), 0x333333)
	_add_box(Vector3(0.0, 0.95, -0.2), Vector3(0.3, 0.25, 0.5), hex)
	_add_box(Vector3(0.0, 1.0, 0.35), Vector3(0.3, 0.12, 0.6), 0x222222)
	_add_box(Vector3(0.0, 1.2, -0.55), Vector3(0.7, 0.06, 0.06), 0x111111)
	_add_wheel(Vector3(0.0, 0.35, -0.7), 0.35, 0.15)
	_add_wheel(Vector3(0.0, 0.35, 0.7), 0.35, 0.15)


func _car(hex: int) -> void:
	_add_box(Vector3(0.0, 0.6, 0.0), Vector3(2.0, 0.8, 4.2), hex)
	_add_box(Vector3(0.0, 1.3, 0.2), Vector3(1.7, 0.6, 2.0), 0x1a1f24)
	for x in [-0.95, 0.95]:
		for z in [-1.4, 1.4]:
			_add_wheel(Vector3(x, 0.4, z), 0.4, 0.3)
	for x in [-0.6, 0.6]:
		_add_box(Vector3(x, 0.6, -2.12), Vector3(0.3, 0.2, 0.05), 0xfff2c0)


func _helicopter(hex: int) -> void:
	_add_box(Vector3(0.0, 1.4, 0.0), Vector3(1.8, 1.4, 2.6), hex)
	_add_box(Vector3(0.0, 1.3, -1.7), Vector3(1.2, 1.0, 0.8), hex)
	_add_box(Vector3(0.0, 1.7, 2.2), Vector3(0.4, 0.4, 2.4), hex)
	_add_box(Vector3(0.0, 2.2, 3.3), Vector3(0.1, 0.9, 0.5), hex)
	for x in [-0.8, 0.8]:
		_add_box(Vector3(x, 0.2, 0.0), Vector3(0.1, 0.1, 3.0), 0x222222)
	_rotor = Node3D.new()
	_rotor.position = Vector3(0.0, 2.6, 0.0)
	add_child(_rotor)
	var blade := BoxMesh.new()
	blade.size = Vector3(6.0, 0.05, 0.3)
	for angle in [0.0, PI / 2.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = blade
		mi.material_override = _mat(0x111111)
		mi.rotation.y = angle
		_rotor.add_child(mi)


func _jet(hex: int) -> void:
	_add_box(Vector3(0.0, 1.0, 0.0), Vector3(1.2, 1.0, 6.0), hex)
	_add_box(Vector3(0.0, 0.95, -3.6), Vector3(0.6, 0.6, 1.2), hex)
	_add_box(Vector3(0.0, 0.9, 0.2), Vector3(7.0, 0.1, 2.0), hex)
	_add_box(Vector3(0.0, 1.8, 2.6), Vector3(0.1, 1.4, 1.2), hex)
	_add_box(Vector3(0.0, 1.2, 2.5), Vector3(3.0, 0.1, 1.0), hex)
	_add_box(Vector3(0.0, 1.25, -1.0), Vector3(0.9, 0.5, 1.8), 0x1a2a3a)


func _add_box(pos: Vector3, size: Vector3, hex: int) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(hex)
	add_child(mi)
	_meshes.append(mi)


func _add_wheel(pos: Vector3, radius: float, width: float) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = width
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.position = pos
	mi.rotation.z = PI / 2.0
	mi.material_override = _mat(0x202020)
	add_child(mi)
	_meshes.append(mi)


func _mat(hex: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color8((hex >> 16) & 255, (hex >> 8) & 255, hex & 255)
	m.roughness = 0.6
	return m
