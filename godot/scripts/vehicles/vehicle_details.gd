extends CityMeshBuilder
class_name VehicleDetails
## Extra detail for each vehicle: trim, lights, mirrors, exhausts, and for the car and bike the seats and dashboard.
## Everything goes into one vertex-coloured mesh per vehicle, so it costs one draw call.
##
## Parameter block: sizes are metres and match the shapes in vehicle.gd. Colours are sRGB hex. Nothing is random, so
## the same vehicle always builds the same mesh. Along the vehicle, -z is the front and +z is the rear, as in vehicle.gd.

const SIDES := 8  # faces around each cylinder
const CHROME := 0xc9cfd6
const TRIM := 0x1a1d21
const LEATHER := 0x2b2620
const DASH := 0x14171a
const DARK_METAL := 0x2a2e33
const WHITE := 0xf2f2ee
const RED_LIGHT := 0xc0241c
const GREEN_LIGHT := 0x2fbf4f
const WHITE_LIGHT := 0xfff2c0


## Builds the detail mesh for one vehicle kind. body_hex is the paint colour, for trim that should match the body.
static func build(kind: String, body_hex: int) -> ArrayMesh:
	var d := VehicleDetails.new()
	match kind:
		"bike":
			d.bike(body_hex)
		"car":
			d.car(body_hex)
		"helicopter":
			d.helicopter(body_hex)
		"jet":
			d.jet(body_hex)
	return d.to_array_mesh()


static func colour(hex: int) -> Color:
	return Color8((hex >> 16) & 255, (hex >> 8) & 255, hex & 255)


## Solid box centred on c with size s.
func cube(c: Vector3, s: Vector3, hex: int) -> void:
	box(c.x, c.y - s.y * 0.5, c.z, s.x, s.y, s.z, colour(hex), true, true)


## Cylinder centred on c, along axis, with the given radius and length.
func cyl(c: Vector3, axis: Vector3, radius: float, length: float, hex: int) -> void:
	var ax := axis.normalized()
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u)
	var col := colour(hex)
	var top := c + ax * length * 0.5
	var bottom := c - ax * length * 0.5
	for i in SIDES:
		var a0 := TAU * float(i) / float(SIDES)
		var a1 := TAU * float(i + 1) / float(SIDES)
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var outward := (d0 + d1).normalized()
		_oriented_quad(bottom + d0 * radius, bottom + d1 * radius, top + d1 * radius, top + d0 * radius, col, outward)
		_oriented_tri(top, top + d0 * radius, top + d1 * radius, col, ax)
		_oriented_tri(bottom, bottom + d1 * radius, bottom + d0 * radius, col, -ax)


## Quad whose normal points along out. The corners may come in either winding.
func _oriented_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) >= 0.0:
		quad(a, b, c, d, col)
	else:
		quad(a, d, c, b, col)


## Triangle whose normal points along out. The corners may come in either winding.
func _oriented_tri(a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) >= 0.0:
		tri(a, b, c, col)
	else:
		tri(a, c, b, col)


## Motorbike: tank stripes, tail light, mirrors, chrome exhaust, grips, foot pegs, seat piping and headlight rim.
func bike(body: int) -> void:
	cube(Vector3(0.0, 0.9, -0.9), Vector3(0.14, 0.08, 0.04), RED_LIGHT)
	for side in [-1.0, 1.0]:
		cube(Vector3(side * 0.175, 0.98, -0.12), Vector3(0.01, 0.06, 0.5), WHITE)
		cyl(Vector3(side * 0.2, 1.2, -0.5), Vector3.UP, 0.012, 0.2, DARK_METAL)
		cyl(Vector3(side * 0.2, 1.32, -0.5), Vector3(0.0, 0.0, 1.0), 0.06, 0.02, TRIM)
		cyl(Vector3(side * 0.36, 1.22, -0.62), Vector3(1.0, 0.0, 0.0), 0.03, 0.14, TRIM)
		cube(Vector3(side * 0.26, 0.42, 0.25), Vector3(0.14, 0.03, 0.06), TRIM)
		cyl(Vector3(0.0, 0.9, -0.68) + Vector3(side * 0.04, 0.0, 0.0), Vector3.UP, 0.035, 0.5, CHROME)
	cyl(Vector3(0.24, 0.3, -0.2), Vector3(0.0, 0.0, 1.0), 0.07, 0.9, CHROME)
	cyl(Vector3(0.0, 1.05, -0.9), Vector3(0.0, 0.0, 1.0), 0.1, 0.04, CHROME)
	cube(Vector3(0.0, 0.975, 0.42), Vector3(0.28, 0.01, 0.66), LEATHER)


## Car: grille, splitter, diffuser, exhaust tips, door seams, handles, mirrors, antenna, roof rails, and the
## interior: dashboard, steering wheel, two front seats, a rear bench and a rear-view mirror.
func car(body: int) -> void:
	cube(Vector3(0.0, 0.78, -2.115), Vector3(0.9, 0.16, 0.03), TRIM)
	cube(Vector3(0.0, 0.78, -2.13), Vector3(0.8, 0.02, 0.02), CHROME)
	cube(Vector3(0.0, 0.28, -2.16), Vector3(2.0, 0.04, 0.2), TRIM)
	cube(Vector3(0.0, 0.3, 2.14), Vector3(1.8, 0.12, 0.14), TRIM)
	cube(Vector3(0.0, 0.5, 2.12), Vector3(1.0, 0.04, 0.04), CHROME)
	for x in [-0.45, 0.45]:
		cyl(Vector3(x, 0.32, 2.16), Vector3(0.0, 0.0, 1.0), 0.06, 0.12, CHROME)
	for side in [-1.0, 1.0]:
		cube(Vector3(side * 1.005, 0.6, -0.55), Vector3(0.01, 0.6, 0.02), TRIM)
		cube(Vector3(side * 1.005, 0.6, 0.9), Vector3(0.01, 0.6, 0.02), TRIM)
		cube(Vector3(side * 1.01, 0.8, 0.25), Vector3(0.02, 0.04, 0.2), CHROME)
		cube(Vector3(side * 1.12, 1.12, -0.55), Vector3(0.2, 0.12, 0.08), body)
		cube(Vector3(side * 0.8, 1.5, 0.25), Vector3(0.05, 0.03, 1.9), TRIM)
	cyl(Vector3(0.7, 1.8, 1.2), Vector3.UP, 0.01, 0.7, TRIM)
	# Interior
	cube(Vector3(0.0, 1.0, -0.55), Vector3(1.7, 0.22, 0.42), DASH)
	cube(Vector3(0.0, 1.36, -0.25), Vector3(0.3, 0.07, 0.04), DASH)
	cyl(Vector3(-0.45, 1.08, -0.62), Vector3(0.0, 0.4, 1.0), 0.18, 0.03, TRIM)
	for x in [-0.45, 0.45]:
		cube(Vector3(x, 0.92, 0.2), Vector3(0.5, 0.14, 0.52), LEATHER)
		cube(Vector3(x, 1.15, 0.42), Vector3(0.5, 0.5, 0.12), LEATHER)
	cube(Vector3(0.0, 0.92, 1.0), Vector3(1.6, 0.14, 0.6), LEATHER)
	cube(Vector3(0.0, 1.15, 1.28), Vector3(1.6, 0.5, 0.12), LEATHER)


## Helicopter: rotor hub and mast, nav lights, door outlines, a tail light and a tail-rotor shroud.
func helicopter(_body: int) -> void:
	cyl(Vector3(0.0, 2.25, 0.2), Vector3.UP, 0.12, 0.14, DARK_METAL)
	cyl(Vector3(0.0, 1.95, 0.2), Vector3.UP, 0.08, 0.5, DARK_METAL)
	cube(Vector3(-0.98, 1.45, 0.4), Vector3(0.05, 0.08, 0.08), RED_LIGHT)
	cube(Vector3(0.98, 1.45, 0.4), Vector3(0.05, 0.08, 0.08), GREEN_LIGHT)
	for side in [-1.0, 1.0]:
		cube(Vector3(side * 0.99, 1.42, 0.45), Vector3(0.02, 0.6, 0.02), TRIM)
	cube(Vector3(0.0, 1.85, -3.45), Vector3(0.1, 0.1, 0.06), RED_LIGHT)
	cyl(Vector3(0.14, 1.85, -3.3), Vector3(1.0, 0.0, 0.0), 0.46, 0.04, DARK_METAL)


## Fighter jet: missile rails, wingtip lights, exhaust nozzle, intake lips, canopy frame.
func jet(_body: int) -> void:
	for side in [-1.0, 1.0]:
		cyl(Vector3(side * 1.5, 0.76, 0.5), Vector3(0.0, 0.0, 1.0), 0.08, 1.6, DARK_METAL)
		cube(Vector3(side * 2.08, 0.95, 0.5), Vector3(0.1, 0.08, 0.1), RED_LIGHT if side < 0.0 else GREEN_LIGHT)
		cube(Vector3(side * 0.6, 0.85, 0.6), Vector3(0.56, 0.56, 0.05), DARK_METAL)
	cyl(Vector3(0.0, 1.0, 2.9), Vector3(0.0, 0.0, 1.0), 0.5, 0.2, DARK_METAL)
	cube(Vector3(0.0, 1.5, 0.9), Vector3(0.06, 0.05, 0.9), TRIM)
