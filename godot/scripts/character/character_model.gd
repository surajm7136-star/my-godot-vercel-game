extends Node3D
class_name CharacterModel
## Procedural humanoid built from primitives. Sized by CharacterRules.compute_body and coloured from a CharacterAppearance,
## ported in spirit from src/render/characterModel.js. Placeholder art: no animation yet, and no glasses, watch,
## gloves, headwear, mask, backpack or accessories yet. It faces +Z, matching the player's facing yaw. Feet are at y = 0.

const _SEGMENTS := 12

var appearance: Dictionary = {}


func _ready() -> void:
	if appearance.is_empty():
		apply(CharacterAppearance.default_appearance())


## Rebuilds the body for a new appearance. Safe to call again at any time.
func apply(input: Dictionary) -> void:
	appearance = CharacterAppearance.sanitize(input)
	for child in get_children():
		remove_child(child)
		child.free()

	var a := appearance
	var d := CharacterRules.compute_body(a)
	var k: float = d["height"] / 1.78
	var m: float = a["muscle"]
	var skin := _material(a["skinTone"], 0.85)
	var lip := _material(_darken(a["skinTone"]), 0.8)
	var top := _finished(a["topColor"], a["topFinish"])
	var bottom := _finished(a["bottomColor"], a["bottomFinish"])
	var shoes := _material(a["shoesColor"], 0.85)
	var hair := _material(a["hairColor"], 0.9)
	var white := _material(0xf2f2ee, 0.4)
	var iris := _material(a["eyeColor"], 0.4)
	var dark := _material(0x15181a, 0.6)

	var hip_y: float = d["legLen"]
	var leg_r: float = d["legR"]
	var hip_x: float = d["waistHalfW"] * 0.62
	var legs_short := CharacterRules.legs_of(a) == "short"
	var sleeves_short := CharacterRules.sleeves_of(a) == "short"

	# Legs and feet, at the hips
	for sx in [1.0, -1.0]:
		var x: float = sx * hip_x
		_cylinder(Vector3(x, hip_y - d["thighLen"] / 2.0, 0.0), leg_r, d["thighLen"], bottom)
		var shin_y: float = hip_y - d["thighLen"] - d["shinLen"] / 2.0
		_cylinder(Vector3(x, shin_y, 0.0), leg_r * 0.9, d["shinLen"], skin if legs_short else bottom)
		_box(Vector3(x, d["footH"], leg_r * 1.1), Vector3(leg_r * 2.0, d["footH"] * 2.0, leg_r * 4.4), shoes)

	# Pelvis, waist and chest
	_sphere(Vector3(0.0, hip_y + 0.02 * k, 0.0), Vector3(d["waistHalfW"] * 1.05, 0.09 * k, d["waistHalfD"] * 1.05), bottom)
	var torso_base: float = hip_y
	_sphere(Vector3(0.0, torso_base + d["torsoLen"] * 0.2, 0.0), Vector3(d["waistHalfW"], d["torsoLen"] * 0.24, d["waistHalfD"]), top)
	_sphere(Vector3(0.0, torso_base + d["torsoLen"] * 0.66, 0.0), Vector3(d["chestHalfW"], d["torsoLen"] * 0.36, d["chestHalfD"]), top)

	# Arms: sleeves in the top colour, short sleeves end at the elbow
	var shoulder_y: float = torso_base + d["torsoLen"] - 0.05 * k
	var arm_r: float = d["armR"]
	for sx in [1.0, -1.0]:
		var x: float = sx * d["shoulderHalf"]
		var upper: float = d["upperArmLen"]
		var fore: float = d["foreArmLen"]
		var elbow_y: float = shoulder_y - upper
		_cylinder(Vector3(x, shoulder_y - upper / 2.0, 0.0), arm_r, upper, top)
		_cylinder(Vector3(x, elbow_y - fore / 2.0, 0.0), arm_r * 0.9, fore, skin if sleeves_short else top)
		_sphere(Vector3(x, elbow_y - fore - d["handLen"] / 2.0, 0.0), Vector3(arm_r * 1.1, d["handLen"] * 0.6, arm_r * 1.2), skin)

	# Neck and head (the head centre sits above the neck)
	var neck_top: float = torso_base + d["torsoLen"] + d["neckLen"]
	_cylinder(Vector3(0.0, torso_base + d["torsoLen"] + d["neckLen"] / 2.0, 0.0), 0.035 * k * (1.0 + 0.15 * m), d["neckLen"] * 1.15, skin)
	var head_w := 0.1 * k
	var head_h: float = d["headLen"] * 0.55
	var head_d := 0.11 * k
	var head_y := neck_top + head_h
	_sphere(Vector3(0.0, head_y, 0.0), Vector3(head_w, head_h, head_d), skin)

	# Face: eyes and nose, on the +Z side
	var eye_r := head_w * 0.2
	for sx in [1.0, -1.0]:
		var ex: float = sx * head_w * 0.45
		var ey := head_y + head_h * 0.1
		var ez := head_d * 0.92
		_sphere(Vector3(ex, ey, ez), Vector3.ONE * eye_r, white)
		_sphere(Vector3(ex, ey, ez + eye_r * 0.5), Vector3.ONE * eye_r * 0.55, iris)
	_box(Vector3(0.0, head_y - head_h * 0.1, head_d * 1.0), Vector3(head_w * 0.25, head_h * 0.3, head_w * 0.2), skin)
	_box(Vector3(0.0, head_y - head_h * 0.5, head_d * 0.85), Vector3(head_w * 0.6, head_h * 0.1, head_w * 0.1), lip)

	# Hair: a cap over the top and back, a back piece for long styles, a full crown for afro
	var style: String = a["hairStyle"]
	if style == "curly_afro":
		_sphere(Vector3(0.0, head_y + head_h * 0.28, -head_d * 0.1), Vector3(head_w * 1.4, head_h * 1.35, head_d * 1.4), hair)
	elif style != "bald":
		_sphere(Vector3(0.0, head_y + head_h * 0.3, -head_d * 0.15), Vector3(head_w * 1.06, head_h * 0.72, head_d * 0.95), hair)
		if style.begins_with("long") or style.begins_with("medium"):
			_sphere(Vector3(0.0, head_y - head_h * 0.6, -head_d * 0.5), Vector3(head_w * 1.1, head_h * 1.4, head_d * 0.9), hair)


func _material(hex: int, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _color(hex)
	mat.roughness = roughness
	return mat


func _finished(hex: int, finish: String) -> StandardMaterial3D:
	var mat := _material(hex, 0.85)
	var f: Dictionary = CharacterRules.FINISHES[finish]
	mat.roughness = f["roughness"]
	mat.metalness = f["metalness"]
	return mat


## sRGB hex to linear colour, the same conversion the city uses.
func _color(hex: int) -> Color:
	return Color(_linear((hex >> 16) & 255), _linear((hex >> 8) & 255), _linear(hex & 255))


func _linear(channel: int) -> float:
	return pow(float(channel) / 255.0, 2.2)


func _darken(hex: int) -> int:
	var r := int(((hex >> 16) & 255) * 0.83)
	var g := int(((hex >> 8) & 255) * 0.52)
	var b := int((hex & 255) * 0.52)
	return (r << 16) | (g << 8) | b


func _add(mesh: Mesh, pos: Vector3, scale: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.scale = scale
	node.material_override = mat
	add_child(node)


## Half sizes in metres.
func _sphere(pos: Vector3, half: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = _SEGMENTS
	mesh.rings = _SEGMENTS / 2
	_add(mesh, pos, half * 2.0, mat)


func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	_add(mesh, pos, size, mat)


func _cylinder(pos: Vector3, radius: float, height: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = _SEGMENTS
	_add(mesh, pos, Vector3.ONE, mat)
