extends RefCounted
class_name CarParts
## The car, built from named parts and drawn with few draw calls. Parts are merged into one vertex-coloured mesh per
## group: Body (paint, trim, lights, dashboard, seats), Glass (cabin and windows, transparent), and one Wheel mesh per
## wheel. Each wheel is a Wheel_<corner> node (the front pair steers) holding a Spin node (turns with speed).
##
## Why merged: each separate mesh node is its own draw call. The city already stopped drawing on a phone once when
## it had too many objects (see city_view.gd), so the car is six meshes, not one per part.
##
## Parameter block: sizes are metres. Along the car, -z is the front and +z is the rear, as in vehicle.gd.
## Nothing is random: the same car always builds the same meshes with the same names.

const WHEEL_RADIUS := 0.4
const WHEEL_WIDTH := 0.3
const WHEEL_X := 0.95
const WHEEL_Z := 1.4
const WHEEL_Y := 0.4
const ROOF_Y := 1.45
const CABIN_Y := 1.2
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
const GLASS_ALPHA := 0.4

var meshes: Array = []  # every MeshInstance3D: Body, Glass, and one per wheel
var spins: Array = []  # one Node3D per wheel that turns with speed
var steer: Array = []  # the two front wheel nodes, which turn with the steering

var _root: Node3D
var _body_hex: int


func _init(root: Node3D, body_hex: int) -> void:
	_root = root
	_body_hex = body_hex


## Builds every group under the root and returns the finished parts.
func build() -> CarParts:
	var body := VehicleDetails.new()
	var glass := VehicleDetails.new()
	_build_body(body)
	_build_cabin(glass)
	_build_lights_and_trim(body)
	_build_interior(body)
	_add_group("Body", _root, body, _opaque_material())
	_add_group("Glass", _root, glass, _glass_material())
	_build_wheels()
	return self


func _build_body(b: VehicleDetails) -> void:
	_box(b, Vector3(0.0, 0.55, 0.0), Vector3(2.0, 0.7, 4.2), _body_hex)
	_box(b, Vector3(0.0, 0.94, -1.4), Vector3(1.85, 0.08, 1.2), _body_hex)
	_box(b, Vector3(0.0, 0.94, 1.6), Vector3(1.85, 0.08, 0.9), _body_hex)
	_box(b, Vector3(0.0, ROOF_Y, 0.25), Vector3(1.7, 0.08, 2.0), _body_hex)
	for x in [-0.85, 0.85]:
		for z in [-0.7, 1.2]:
			_box(b, Vector3(x, CABIN_Y, z), Vector3(0.08, 0.6, 0.08), _body_hex)
	for side in [-1.0, 1.0]:
		_box(b, Vector3(side * 1.02, 0.3, 0.2), Vector3(0.06, 0.12, 3.0), TRIM)
		_box(b, Vector3(side * 1.005, 0.6, -0.55), Vector3(0.01, 0.6, 0.02), TRIM)
		_box(b, Vector3(side * 1.005, 0.6, 0.9), Vector3(0.01, 0.6, 0.02), TRIM)
		_box(b, Vector3(side * 1.01, 0.8, 0.25), Vector3(0.02, 0.04, 0.2), CHROME)
		_box(b, Vector3(side * 1.12, 1.12, -0.55), Vector3(0.2, 0.12, 0.08), _body_hex)
		_box(b, Vector3(side * 1.01, 0.5, 1.5), Vector3(0.02, 0.06, 0.06), DARK_METAL)


func _build_cabin(g: VehicleDetails) -> void:
	_box(g, Vector3(0.0, CABIN_Y, -0.72), Vector3(1.66, 0.5, 0.03), GLASS, Vector3(0.45, 0.0, 0.0))
	_box(g, Vector3(0.0, CABIN_Y, 1.2), Vector3(1.66, 0.45, 0.03), GLASS, Vector3(-0.4, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		_box(g, Vector3(side * 0.9, CABIN_Y, 0.25), Vector3(0.03, 0.42, 1.9), GLASS)


func _build_lights_and_trim(b: VehicleDetails) -> void:
	_box(b, Vector3(0.0, 0.62, -2.12), Vector3(2.1, 0.22, 0.12), GRILLE)
	_box(b, Vector3(0.0, 0.62, 2.12), Vector3(2.1, 0.22, 0.12), GRILLE)
	_box(b, Vector3(0.0, 0.62, -2.18), Vector3(0.9, 0.12, 0.03), TRIM)
	_box(b, Vector3(0.0, 0.7, -2.2), Vector3(0.8, 0.02, 0.02), CHROME)
	_box(b, Vector3(0.0, 0.5, -2.18), Vector3(0.5, 0.14, 0.02), PLATE)
	_box(b, Vector3(0.0, 0.5, 2.18), Vector3(0.5, 0.14, 0.02), PLATE)
	for side in [-1.0, 1.0]:
		_box(b, Vector3(side * 0.62, 0.62, -2.13), Vector3(0.36, 0.16, 0.05), HEAD_LIGHT)
		_box(b, Vector3(side * 0.62, 0.62, 2.13), Vector3(0.36, 0.16, 0.05), TAIL_LIGHT)
		_box(b, Vector3(side * 0.95, 0.62, -2.13), Vector3(0.1, 0.08, 0.05), INDICATOR)
		_box(b, Vector3(side * 0.95, 0.62, 2.13), Vector3(0.1, 0.08, 0.05), INDICATOR)
	b.cyl(Vector3(0.55, 0.2, 2.16), Vector3.BACK, 0.06, 0.12, CHROME)
	b.cyl(Vector3(0.7, 1.8, 1.2), Vector3.UP, 0.01, 0.7, TRIM)


func _build_interior(b: VehicleDetails) -> void:
	_box(b, Vector3(0.0, 0.22, 0.2), Vector3(1.7, 0.04, 3.4), FLOOR)
	_box(b, Vector3(0.0, 1.0, -0.55), Vector3(1.7, 0.22, 0.42), DASH)
	_box(b, Vector3(0.25, 1.16, -0.42), Vector3(0.4, 0.18, 0.03), SCREEN, Vector3(-0.5, 0.0, 0.0))
	_box(b, Vector3(0.0, 1.36, -0.25), Vector3(0.3, 0.07, 0.04), DASH)
	b.cyl(Vector3(DRIVER_X, 1.02, -0.48), Vector3.BACK, 0.03, 0.4, DARK_METAL)
	b.cyl(Vector3(DRIVER_X, 1.08, -0.62), Vector3.BACK, 0.18, 0.03, TRIM)
	b.cyl(Vector3(DRIVER_X, 1.08, -0.62), Vector3.BACK, 0.05, 0.04, CHROME)
	_box(b, Vector3(0.0, 0.98, -0.2), Vector3(0.1, 0.2, 0.1), DARK_METAL)
	for x in [DRIVER_X, PASSENGER_X]:
		_box(b, Vector3(x, 0.92, SEAT_Z), Vector3(0.5, 0.14, 0.52), LEATHER)
		_box(b, Vector3(x, 1.15, 0.42), Vector3(0.5, 0.5, 0.12), LEATHER)
		_box(b, Vector3(x, 1.42, 0.42), Vector3(0.28, 0.16, 0.1), LEATHER)
	_box(b, Vector3(0.0, 0.92, 1.0), Vector3(1.6, 0.14, 0.6), LEATHER)
	_box(b, Vector3(0.0, 1.15, 1.28), Vector3(1.6, 0.5, 0.12), LEATHER)
	_box(b, Vector3(DRIVER_X + 0.15, 1.15, 0.33), Vector3(0.05, 0.5, 0.02), TRIM)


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
	var w := VehicleDetails.new()
	w.cyl(Vector3.ZERO, Vector3.RIGHT, WHEEL_RADIUS, WHEEL_WIDTH, TYRE)
	w.cyl(Vector3(side * 0.01, 0.0, 0.0), Vector3.RIGHT, WHEEL_RADIUS * 0.62, WHEEL_WIDTH * 0.8, RIM)
	w.cyl(Vector3(side * 0.06, 0.0, 0.0), Vector3.RIGHT, WHEEL_RADIUS * 0.6, 0.03, DARK_METAL)
	_box(w, Vector3(side * 0.08, 0.15, 0.0), Vector3(0.06, 0.1, 0.12), CALIPER)
	w.cyl(Vector3(face, 0.0, 0.0), Vector3.RIGHT, 0.07, 0.04, CHROME)
	for i in 5:
		var angle := TAU * float(i) / 5.0
		w.cyl(Vector3(face, cos(angle) * 0.12, sin(angle) * 0.12), Vector3.RIGHT, 0.02, 0.03, CHROME)
	_add_group("Wheel", spin, w, _opaque_material())


## Adds one builder's geometry as a single MeshInstance3D named part_name.
func _add_group(part_name: String, parent: Node3D, b: VehicleDetails, mat: StandardMaterial3D) -> void:
	var mesh := b.to_array_mesh()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	meshes.append(mi)


## A box centred on pos, turned by rot (radians, Euler). Faces point outward.
static func _box(b: VehicleDetails, pos: Vector3, size: Vector3, hex: int, rot: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(rot)
	var col := VehicleDetails.colour(hex)
	var half: Array = [size.x * 0.5, size.y * 0.5, size.z * 0.5]
	var axes: Array = [basis.x, basis.y, basis.z]
	for n_i in 3:
		var n: Vector3 = axes[n_i]
		var u: Vector3 = axes[(n_i + 1) % 3]
		var v: Vector3 = axes[(n_i + 2) % 3]
		var hu: float = half[(n_i + 1) % 3]
		var hv: float = half[(n_i + 2) % 3]
		var hn: float = half[n_i]
		for sign_i in [-1.0, 1.0]:
			var s: float = sign_i
			var c := pos + n * hn * s
			b._oriented_quad(c - u * hu - v * hv, c + u * hu - v * hv, c + u * hu + v * hv, c - u * hu + v * hv, col, n * s)


func _opaque_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	return m


## Tinted, see-through glass: the vertex colour is the glass tint, the material sets the alpha.
func _glass_material() -> StandardMaterial3D:
	var m := _opaque_material()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	m.albedo_color = Color(1.0, 1.0, 1.0, GLASS_ALPHA)
	return m
