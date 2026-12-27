extends RefCounted
class_name CarParts
## The car, built from separately named parts. Every part is its own MeshInstance3D, so it can be
## inspected, named and damaged on its own. Each wheel is a Wheel_<corner> node (steers for the front pair)
## holding a Spin node (turns with speed), which holds the tyre, rim, hub, bolts, brake disc and caliper.
##
## Parameter block: sizes are metres. Along the car, -z is the front and +z is the rear, as in vehicle.gd.
## Nothing is random: the same car always builds the same parts with the same names.

const BODY_LOWER_SIZE := Vector3(2.0, 0.7, 4.2)
const BODY_LOWER_Y := 0.55
const ROOF_Y := 1.45
const CABIN_Y := 1.2
const WHEEL_X := 0.95
const WHEEL_Z := 1.4
const WHEEL_Y := 0.4
const WHEEL_RADIUS := 0.4
const WHEEL_WIDTH := 0.3
const STEER_LIMIT := 0.45  # radians the front wheels turn at full lock
const DRIVER_X := -0.45
const PASSENGER_X := 0.45
const SEAT_Z := 0.2

const CHROME := 0xc9cfd6
const TRIM := 0x1a1d21
const LEATHER := 0x2b2620
const DASH := 0x14171a
const DARK_METAL := 0x2a2e33
const GRILLE := 0x222222
const TYRE := 0x1c1c1c
const RIM := 0xb8bec4
const CALIPER := 0xb01e1e
const GLASS := 0x18222c
const SCREEN := 0x0b2a1f
const HEAD_LIGHT := 0xfff2c0
const TAIL_LIGHT := 0xc0241c
const INDICATOR := 0xff9a1a
const PLATE := 0xf2f2ee
const FLOOR := 0x101214

var meshes: Array = []  # every MeshInstance3D, for wreck and damage effects
var spins: Array = []  # one Node3D per wheel that turns with speed
var steer: Array = []  # the two front wheel nodes, which turn with the steering

var _root: Node3D
var _body_hex: int
var _mats: Dictionary = {}


func _init(root: Node3D, body_hex: int) -> void:
	_root = root
	_body_hex = body_hex


## Builds every part under the root and returns the finished parts.
func build() -> CarParts:
	_build_body()
	_build_cabin()
	_build_lights_and_trim()
	_build_interior()
	_build_wheels()
	return self


func _build_body() -> void:
	_box("Body_Lower", _root, Vector3(0.0, BODY_LOWER_Y, 0.0), BODY_LOWER_SIZE, _body_hex)
	_box("Body_Hood", _root, Vector3(0.0, 0.94, -1.4), Vector3(1.85, 0.08, 1.2), _body_hex)
	_box("Body_Trunk", _root, Vector3(0.0, 0.94, 1.6), Vector3(1.85, 0.08, 0.9), _body_hex)
	_box("Body_Roof", _root, Vector3(0.0, ROOF_Y, 0.25), Vector3(1.7, 0.08, 2.0), _body_hex)
	var index := 0
	for x in [-0.85, 0.85]:
		for z in [-0.7, 1.2]:
			_box("Body_Pillar_%d" % index, _root, Vector3(x, CABIN_Y, z), Vector3(0.08, 0.6, 0.08), _body_hex)
			index += 1
	for side in [-1.0, 1.0]:
		var label := "L" if side < 0.0 else "R"
		_box("Body_Sill_" + label, _root, Vector3(side * 1.02, 0.3, 0.2), Vector3(0.06, 0.12, 3.0), TRIM)
		_box("Body_Door_Seam_Front_" + label, _root, Vector3(side * 1.005, 0.6, -0.55), Vector3(0.01, 0.6, 0.02), TRIM)
		_box("Body_Door_Seam_Rear_" + label, _root, Vector3(side * 1.005, 0.6, 0.9), Vector3(0.01, 0.6, 0.02), TRIM)
		_box("Door_Handle_" + label, _root, Vector3(side * 1.01, 0.8, 0.25), Vector3(0.02, 0.04, 0.2), CHROME)
		_box("Mirror_" + label, _root, Vector3(side * 1.12, 1.12, -0.55), Vector3(0.2, 0.12, 0.08), _body_hex)
		_box("Fuel_Cap_" + label, _root, Vector3(side * 1.01, 0.5, 1.5), Vector3(0.02, 0.06, 0.06), DARK_METAL)


func _build_cabin() -> void:
	_box("Glass_Windshield", _root, Vector3(0.0, CABIN_Y, -0.72), Vector3(1.66, 0.5, 0.03), GLASS, Vector3(0.45, 0.0, 0.0), true)
	_box("Glass_Rear", _root, Vector3(0.0, CABIN_Y, 1.2), Vector3(1.66, 0.45, 0.03), GLASS, Vector3(-0.4, 0.0, 0.0), true)
	for side in [-1.0, 1.0]:
		var label := "L" if side < 0.0 else "R"
		_box("Glass_Side_" + label, _root, Vector3(side * 0.9, CABIN_Y, 0.25), Vector3(0.03, 0.42, 1.9), GLASS, Vector3.ZERO, true)


func _build_lights_and_trim() -> void:
	_box("Bumper_Front", _root, Vector3(0.0, 0.62, -2.12), Vector3(2.1, 0.22, 0.12), GRILLE)
	_box("Bumper_Rear", _root, Vector3(0.0, 0.62, 2.12), Vector3(2.1, 0.22, 0.12), GRILLE)
	_box("Grille", _root, Vector3(0.0, 0.62, -2.18), Vector3(0.9, 0.12, 0.03), TRIM)
	_box("Grille_Trim", _root, Vector3(0.0, 0.7, -2.2), Vector3(0.8, 0.02, 0.02), CHROME)
	_box("Plate_Front", _root, Vector3(0.0, 0.5, -2.18), Vector3(0.5, 0.14, 0.02), PLATE)
	_box("Plate_Rear", _root, Vector3(0.0, 0.5, 2.18), Vector3(0.5, 0.14, 0.02), PLATE)
	for side in [-1.0, 1.0]:
		var label := "L" if side < 0.0 else "R"
		_box("Headlight_" + label, _root, Vector3(side * 0.62, 0.62, -2.13), Vector3(0.36, 0.16, 0.05), HEAD_LIGHT, Vector3.ZERO, false, true)
		_box("Taillight_" + label, _root, Vector3(side * 0.62, 0.62, 2.13), Vector3(0.36, 0.16, 0.05), TAIL_LIGHT, Vector3.ZERO, false, true)
		_box("Indicator_Front_" + label, _root, Vector3(side * 0.95, 0.62, -2.13), Vector3(0.1, 0.08, 0.05), INDICATOR, Vector3.ZERO, false, true)
		_box("Indicator_Rear_" + label, _root, Vector3(side * 0.95, 0.62, 2.13), Vector3(0.1, 0.08, 0.05), INDICATOR, Vector3.ZERO, false, true)
	_cyl("Exhaust_Pipe", _root, Vector3(0.55, 0.2, 2.16), 0.06, 0.12, CHROME, "z")
	_cyl("Antenna", _root, Vector3(0.7, 1.8, 1.2), 0.01, 0.7, TRIM, "y")


func _build_interior() -> void:
	_box("Floor", _root, Vector3(0.0, 0.22, 0.2), Vector3(1.7, 0.04, 3.4), FLOOR)
	_box("Dashboard", _root, Vector3(0.0, 1.0, -0.55), Vector3(1.7, 0.22, 0.42), DASH)
	_box("Dash_Screen", _root, Vector3(0.25, 1.16, -0.42), Vector3(0.4, 0.18, 0.03), SCREEN, Vector3(-0.5, 0.0, 0.0), false, true)
	_box("Rear_View_Mirror", _root, Vector3(0.0, 1.36, -0.25), Vector3(0.3, 0.07, 0.04), DASH)
	_cyl("Steering_Column", _root, Vector3(DRIVER_X, 1.02, -0.48), 0.03, 0.4, DARK_METAL, "z")
	_cyl("Steering_Wheel", _root, Vector3(DRIVER_X, 1.08, -0.62), 0.18, 0.03, TRIM, "z")
	_cyl("Steering_Hub", _root, Vector3(DRIVER_X, 1.08, -0.62), 0.05, 0.04, CHROME, "z")
	_box("Gear_Shifter", _root, Vector3(0.0, 0.98, -0.2), Vector3(0.1, 0.2, 0.1), DARK_METAL)
	for x in [[DRIVER_X, "Driver"], [PASSENGER_X, "Passenger"]]:
		var seat_x: float = x[0]
		var seat_name: String = x[1]
		_box("Seat_%s_Base" % seat_name, _root, Vector3(seat_x, 0.92, SEAT_Z), Vector3(0.5, 0.14, 0.52), LEATHER)
		_box("Seat_%s_Back" % seat_name, _root, Vector3(seat_x, 1.15, 0.42), Vector3(0.5, 0.5, 0.12), LEATHER)
		_box("Seat_%s_Headrest" % seat_name, _root, Vector3(seat_x, 1.42, 0.42), Vector3(0.28, 0.16, 0.1), LEATHER)
	_box("Rear_Bench_Base", _root, Vector3(0.0, 0.92, 1.0), Vector3(1.6, 0.14, 0.6), LEATHER)
	_box("Rear_Bench_Back", _root, Vector3(0.0, 1.15, 1.28), Vector3(1.6, 0.5, 0.12), LEATHER)
	_box("Seatbelt_Driver", _root, Vector3(DRIVER_X + 0.15, 1.15, 0.33), Vector3(0.05, 0.5, 0.02), TRIM)


func _build_wheels() -> void:
	for x in [-WHEEL_X, WHEEL_X]:
		for z in [-WHEEL_Z, WHEEL_Z]:
			var front: bool = z < 0.0
			var corner := ("F" if front else "R") + ("L" if x < 0.0 else "R")
			_wheel(corner, Vector3(x, WHEEL_Y, z), front)


func _wheel(corner: String, pos: Vector3, front: bool) -> void:
	var hub := Node3D.new()
	hub.name = "Wheel_" + corner
	hub.position = pos
	_root.add_child(hub)
	var spin := Node3D.new()
	spin.name = "Spin"
	hub.add_child(spin)
	spins.append(spin)
	if front:
		steer.append(hub)
	var side := 1.0 if pos.x > 0.0 else -1.0
	var face := side * (WHEEL_WIDTH * 0.5 + 0.02)
	_cyl("Tyre", spin, Vector3.ZERO, WHEEL_RADIUS, WHEEL_WIDTH, TYRE, "x")
	_cyl("Rim", spin, Vector3(side * 0.01, 0.0, 0.0), WHEEL_RADIUS * 0.62, WHEEL_WIDTH * 0.8, RIM, "x")
	_cyl("Brake_Disc", spin, Vector3(side * 0.06, 0.0, 0.0), WHEEL_RADIUS * 0.6, 0.03, DARK_METAL, "x")
	_box("Caliper", spin, Vector3(side * 0.08, 0.15, 0.0), Vector3(0.06, 0.1, 0.12), CALIPER)
	_cyl("Hub", spin, Vector3(face, 0.0, 0.0), 0.07, 0.04, CHROME, "x")
	for i in 5:
		var angle := TAU * float(i) / 5.0
		var bolt := Vector3(face, cos(angle) * 0.12, sin(angle) * 0.12)
		_cyl("Bolt_%d" % i, spin, bolt, 0.02, 0.03, CHROME, "x")


## A box centred on pos. Glass and lights get a transparent or glowing material.
func _box(part_name: String, parent: Node3D, pos: Vector3, size: Vector3, hex: int, rot: Vector3 = Vector3.ZERO, glass := false, light := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _material(hex, glass, light)
	parent.add_child(mi)
	meshes.append(mi)
	return mi


## A cylinder centred on pos. axis is "x", "y" or "z".
func _cyl(part_name: String, parent: Node3D, pos: Vector3, radius: float, length: float, hex: int, axis: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.position = pos
	if axis == "x":
		mi.rotation.z = PI / 2.0
	elif axis == "z":
		mi.rotation.x = PI / 2.0
	mi.material_override = _material(hex, false, false)
	parent.add_child(mi)
	meshes.append(mi)
	return mi


## Materials are shared between parts with the same colour and finish.
func _material(hex: int, glass: bool, light: bool) -> StandardMaterial3D:
	var key := "%x_%s_%s" % [hex, glass, light]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var col := Color8((hex >> 16) & 255, (hex >> 8) & 255, hex & 255)
	m.albedo_color = col
	m.roughness = 0.6
	if glass:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		m.albedo_color = Color(col.r, col.g, col.b, 0.4)
	if light:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.5
	_mats[key] = m
	return m
