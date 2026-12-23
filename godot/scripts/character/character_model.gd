extends Node3D
class_name CharacterModel
## Procedural humanoid built from primitives. Sized by CharacterRules.compute_body and coloured from a CharacterAppearance,
## ported in spirit from src/render/characterModel.js. Faces +Z, matching the player's facing yaw. Feet are at y = 0.
## Walk cycle: legs and arms swing from hip and shoulder pivots, with a small bob. Speed comes from the parent
## CharacterBody3D's velocity, or from speed_override when the parent is not a physics body (NPCs).
## An imported rig (Freya) can replace the procedural body: the same pivot names then drive her deform bones.
## Placeholder art: no glasses, watch, gloves, headwear, mask, backpack or accessories yet.

const _SEGMENTS := 12
const _STEP_RATE := 2.2  # walk-cycle radians per metre travelled
const _FULL_SPEED := 3.0  # speed (m/s) at which the swing reaches full amplitude
const PUNCH_TIME := 0.26  # seconds for one punch
const HOLD_ANGLE := 1.49  # right arm raised forward when holding a gun, close to horizontal
## Pivot name to the imported rig's bone (Rigify deform bones, from the Freya model).
const SCENE_BONES := {
	"hipL": "DEF-thigh.L", "hipR": "DEF-thigh.R", "kneeL": "DEF-shin.L", "kneeR": "DEF-shin.R",
	"shoulderL": "DEF-upper_arm.L", "shoulderR": "DEF-upper_arm.R", "elbowL": "DEF-forearm.L", "elbowR": "DEF-forearm.R",
	"hand": "DEF-hand.R",
}

## Set to 0 or more to drive the walk cycle directly. Negative means read the parent's velocity.
var speed_override: float = -1.0

var appearance: Dictionary = {}
var _pivots: Dictionary = {}
var _phase: float = 0.0
var _smoothed_speed: float = 0.0
var _held: Node3D = null  # gun in the right hand
var _back: Node3D = null  # gun carried on the back
var _aim: float = 0.0
var _aim_target: float = 0.0
var _punch_t: float = -1.0  # progress through a punch, -1 when idle
var _arm_len: float = 0.6  # shoulder to hand, used to place the gun
var _torso_mid: float = 1.0
var _seated: bool = false  # sitting on a vehicle: legs forward, no walk cycle
var _chest_d: float = 0.1
var _body_scene: Node3D = null  # imported body (Freya) when used; replaces the procedural body
var _bone_targets: Dictionary = {}  # pivot name to an Array of [Skeleton3D, bone index], one per matching skeleton
var _hand_att: BoneAttachment3D = null  # holds the gun in the imported body's right hand
var _scene_outfit: String = BodyChoice.ORIGINAL


func _ready() -> void:
	if appearance.is_empty():
		apply(CharacterAppearance.default_appearance())


## Replaces the procedural body with an imported scene (Freya). The scene is scaled to the character's height and
## stands on the ground. Its rig is posed by the same walk, aim and punch code as the procedural body.
func use_scene(scene: PackedScene) -> void:
	if scene == null:
		return
	var root := scene.instantiate() as Node3D
	if root == null:
		return
	_clear_children()
	var boxes: Array = []
	_collect_boxes(root, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		root.free()
		return
	var box: AABB = boxes[0]
	for b in boxes:
		box = box.merge(b)
	var s := BodyChoice.FREYA_HEIGHT / maxf(box.size.y, 0.001)
	root.scale = Vector3.ONE * s
	root.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
	add_child(root)
	_body_scene = root
	_bone_targets = _find_bone_targets(root)
	if _bone_targets.is_empty():
		push_warning("Freya: no bones matched the pose names, so she will not animate.")
	set_scene_outfit(_scene_outfit)


## Back to the procedural body, built from the current appearance.
func use_procedural() -> void:
	_body_scene = null
	_bone_targets = {}
	_hand_att = null
	apply(appearance)


## Freya's clothes: one of the BodyChoice outfit styles. "none" hides the clothing pieces, and "original" keeps their
## own materials. Kept across body changes, so a new scene starts in the same outfit.
func set_scene_outfit(style: String) -> void:
	_scene_outfit = BodyChoice.resolve_outfit(style)
	if _body_scene == null:
		return
	for part in BodyChoice.CLOTH_PARTS:
		var mesh := _find_cloth_mesh(_body_scene, part)
		if mesh == null:
			continue
		mesh.visible = _scene_outfit != BodyChoice.NONE
		var colour := BodyChoice.outfit_colour(_scene_outfit, part)
		if colour >= 0:
			mesh.material_override = _material(colour, 0.85)
		else:
			mesh.material_override = null


## The clothing mesh for a part, matched by node name or mesh name, so a renamed node still counts.
func _find_cloth_mesh(node: Node, part: String) -> MeshInstance3D:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh_name := mi.mesh.resource_name if mi.mesh != null else ""
		if String(mi.name) == part or String(mi.name).begins_with(part) or mesh_name == part:
			return mi
	for child in node.get_children():
		var found := _find_cloth_mesh(child, part)
		if found != null:
			return found
	return null


func _clear_children() -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	_body_scene = null
	_pivots = {}
	_bone_targets = {}
	_hand_att = null
	_held = null
	_back = null


func _collect_boxes(node: Node, xform: Transform3D, boxes: Array) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		boxes.append(xform * (node as MeshInstance3D).mesh.get_aabb())
	for child in node.get_children():
		if child is Node3D:
			_collect_boxes(child, xform * (child as Node3D).transform, boxes)


## Every skeleton under the scene, matched to the pose bones by name. The importer may rename bones with dots or
## underscores, so both are compared as underscores. A bone can exist in several skeletons, and all of them are posed.
func _find_bone_targets(root: Node) -> Dictionary:
	var targets := {}
	var skeletons: Array = []
	_collect_skeletons(root, skeletons)
	for skel in skeletons:
		for i in (skel as Skeleton3D).get_bone_count():
			var key := BodyChoice.bone_key((skel as Skeleton3D).get_bone_name(i))
			for pivot in SCENE_BONES:
				if key == BodyChoice.bone_key(SCENE_BONES[pivot]):
					if not targets.has(pivot):
						targets[pivot] = []
					targets[pivot].append([skel, i])
	return targets


func _collect_skeletons(node: Node, out: Array) -> void:
	if node is Skeleton3D:
		out.append(node)
	for child in node.get_children():
		_collect_skeletons(child, out)


## Walk-cycle angle for a leg at this phase. blend (0..1) scales the swing down to nothing when standing still.
static func leg_angle(phase: float, blend: float) -> float:
	return sin(phase) * 0.5 * blend


func _process(delta: float) -> void:
	var speed := _measured_speed()
	_smoothed_speed = lerpf(_smoothed_speed, speed, 1.0 - exp(-10.0 * delta))
	var blend := clampf(_smoothed_speed / _FULL_SPEED, 0.0, 1.0)
	_phase = fmod(_phase + _smoothed_speed * delta * _STEP_RATE, TAU)
	var swing := leg_angle(_phase, blend)
	_set_pivot("hipL", swing)
	_set_pivot("hipR", -swing)
	_set_pivot("shoulderL", -swing * 0.8)
	_set_pivot("elbowL", -0.25 * blend)
	_aim = lerpf(_aim, _aim_target, 1.0 - exp(-12.0 * delta))
	var arm_r := lerpf(swing * 0.8, -HOLD_ANGLE, _aim)
	var elbow_r := lerpf(-0.25 * blend, -0.1, _aim)
	if _punch_t >= 0.0:
		_punch_t += delta / PUNCH_TIME
		if _punch_t >= 1.0:
			_punch_t = -1.0
		else:
			arm_r = -1.3 * sin(_punch_t * PI)
			elbow_r = -0.15
	_set_pivot("shoulderR", arm_r)
	_set_pivot("elbowR", elbow_r)
	# The imported hand follows its arm bone, so only the procedural gun needs the level-out.
	if _held != null and _body_scene == null:
		_held.rotation.x = -arm_r
	if _seated:
		_set_pivot("hipL", -1.5)
		_set_pivot("hipR", -1.5)
		_set_pivot("kneeL", 1.5)
		_set_pivot("kneeR", 1.5)
		position.y = 0.0
	else:
		position.y = absf(sin(_phase)) * 0.03 * blend


## Sitting on a vehicle (true) or standing and walking (false). Sitting legs go forward with the knees bent back.
func set_seated(on: bool) -> void:
	_seated = on


## Puts a gun in the right hand (null for none) and a gun on the back (null for none). Held guns raise the arm.
func set_weapons(held: Node3D, back: Node3D) -> void:
	if _held != null and _held != held:
		_held.queue_free()
	if _back != null and _back != back:
		_back.queue_free()
	_held = held
	_back = back
	_aim_target = 1.0 if held != null else 0.0
	if held != null and held.get_parent() == null:
		var hand := _pivots.get("shoulderR") as Node3D
		if hand != null:
			hand.add_child(held)
			held.position = Vector3(0.0, -_arm_len, 0.0)
		elif _bone_targets.has("hand"):
			if _hand_att == null:
				var target: Array = _bone_targets["hand"][0]
				var skel := target[0] as Skeleton3D
				_hand_att = BoneAttachment3D.new()
				_hand_att.bone_name = skel.get_bone_name(target[1])
				skel.add_child(_hand_att)
			_hand_att.add_child(held)
		else:
			add_child(held)
			held.position = Vector3(0.3, 1.1, -0.35)
	if back != null:
		if back.get_parent() == null:
			add_child(back)
		back.position = Vector3(0.0, _torso_mid, -_chest_d - 0.08)
		back.rotation.x = -PI / 2.0


## Starts a punch with the right arm. Ignored while one is already running.
func punch() -> void:
	if _punch_t < 0.0:
		_punch_t = 0.0


func _measured_speed() -> float:
	if speed_override >= 0.0:
		return speed_override
	var body := get_parent() as CharacterBody3D
	if body == null:
		return 0.0
	return Vector2(body.velocity.x, body.velocity.z).length()


## Turns a pivot to an angle. A procedural pivot is a node; an imported body's pivot is a bone with the same rotation axis.
func _set_pivot(pivot_name: String, angle: float) -> void:
	if _pivots.has(pivot_name):
		(_pivots[pivot_name] as Node3D).rotation.x = angle
	elif _bone_targets.has(pivot_name):
		var q := Quaternion(Vector3.RIGHT, angle)
		for target in _bone_targets[pivot_name]:
			(target[0] as Skeleton3D).set_bone_pose_rotation(target[1], q)


## Rebuilds the body for a new appearance. Safe to call again at any time.
func apply(input: Dictionary) -> void:
	appearance = CharacterAppearance.sanitize(input)
	if _body_scene != null:
		return  # the imported body has its own look; face and clothing settings do not change it
	for child in get_children():
		remove_child(child)
		child.free()
	_pivots = {}
	_held = null
	_back = null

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

	var hip_y: float = d["legLen"]
	var leg_r: float = d["legR"]
	var hip_x: float = d["waistHalfW"] * 0.62
	var legs_short := CharacterRules.legs_of(a) == "short"
	var sleeves_short := CharacterRules.sleeves_of(a) == "short"

	# Legs: hip pivot > thigh > knee pivot > shin > foot
	for sx in [1.0, -1.0]:
		var side := "L" if sx > 0.0 else "R"
		var x: float = sx * hip_x
		var hip := _pivot("hip" + side, Vector3(x, hip_y, 0.0), self)
		_cylinder(Vector3(0.0, -d["thighLen"] / 2.0, 0.0), leg_r, d["thighLen"], bottom, hip)
		var knee := Node3D.new()
		knee.position = Vector3(0.0, -d["thighLen"], 0.0)
		hip.add_child(knee)
		_pivots["knee" + side] = knee
		_cylinder(Vector3(0.0, -d["shinLen"] / 2.0, 0.0), leg_r * 0.9, d["shinLen"], skin if legs_short else bottom, knee)
		_box(Vector3(0.0, -d["shinLen"], leg_r * 1.1), Vector3(leg_r * 2.0, d["footH"] * 2.0, leg_r * 4.4), shoes, knee)

	# Pelvis, waist and chest, static
	_sphere(Vector3(0.0, hip_y + 0.02 * k, 0.0), Vector3(d["waistHalfW"] * 1.05, 0.09 * k, d["waistHalfD"] * 1.05), bottom, self)
	var torso_base: float = hip_y
	_sphere(Vector3(0.0, torso_base + d["torsoLen"] * 0.2, 0.0), Vector3(d["waistHalfW"], d["torsoLen"] * 0.24, d["waistHalfD"]), top, self)
	_sphere(Vector3(0.0, torso_base + d["torsoLen"] * 0.66, 0.0), Vector3(d["chestHalfW"], d["torsoLen"] * 0.36, d["chestHalfD"]), top, self)

	# Arms: shoulder pivot > upper arm > elbow pivot > forearm > hand. Sleeves in the top colour.
	var shoulder_y: float = torso_base + d["torsoLen"] - 0.05 * k
	_torso_mid = torso_base + d["torsoLen"] * 0.6
	_chest_d = d["chestHalfD"]
	var arm_r: float = d["armR"]
	for sx in [1.0, -1.0]:
		var side := "L" if sx > 0.0 else "R"
		var x: float = sx * d["shoulderHalf"]
		var upper: float = d["upperArmLen"]
		var fore: float = d["foreArmLen"]
		_arm_len = upper + fore
		var shoulder := _pivot("shoulder" + side, Vector3(x, shoulder_y, 0.0), self)
		_cylinder(Vector3(0.0, -upper / 2.0, 0.0), arm_r, upper, top, shoulder)
		var elbow := Node3D.new()
		elbow.name = "elbow" + side
		elbow.position = Vector3(0.0, -upper, 0.0)
		shoulder.add_child(elbow)
		_pivots["elbow" + side] = elbow
		_cylinder(Vector3(0.0, -fore / 2.0, 0.0), arm_r * 0.9, fore, skin if sleeves_short else top, elbow)
		_sphere(Vector3(0.0, -fore - d["handLen"] / 2.0, 0.0), Vector3(arm_r * 1.1, d["handLen"] * 0.6, arm_r * 1.2), skin, elbow)

	# Neck and head (the head centre sits above the neck)
	var neck_top: float = torso_base + d["torsoLen"] + d["neckLen"]
	_cylinder(Vector3(0.0, torso_base + d["torsoLen"] + d["neckLen"] / 2.0, 0.0), 0.035 * k * (1.0 + 0.15 * m), d["neckLen"] * 1.15, skin, self)
	var head_w := 0.1 * k
	var head_h: float = d["headLen"] * 0.55
	var head_d := 0.11 * k
	var head_y := neck_top + head_h
	_sphere(Vector3(0.0, head_y, 0.0), Vector3(head_w, head_h, head_d), skin, self)

	# Face: eyes and nose, on the +Z side
	var eye_r := head_w * 0.2
	for sx in [1.0, -1.0]:
		var ex: float = sx * head_w * 0.45
		var ey := head_y + head_h * 0.1
		var ez := head_d * 0.92
		_sphere(Vector3(ex, ey, ez), Vector3.ONE * eye_r, white, self)
		_sphere(Vector3(ex, ey, ez + eye_r * 0.5), Vector3.ONE * eye_r * 0.55, iris, self)
	_box(Vector3(0.0, head_y - head_h * 0.1, head_d * 1.0), Vector3(head_w * 0.25, head_h * 0.3, head_w * 0.2), skin, self)
	_box(Vector3(0.0, head_y - head_h * 0.5, head_d * 0.85), Vector3(head_w * 0.6, head_h * 0.1, head_w * 0.1), lip, self)

	# Hair: a cap over the top and back, a back piece for long styles, a full crown for afro
	var style: String = a["hairStyle"]
	if style == "curly_afro":
		_sphere(Vector3(0.0, head_y + head_h * 0.28, -head_d * 0.1), Vector3(head_w * 1.4, head_h * 1.35, head_d * 1.4), hair, self)
	elif style != "bald":
		_sphere(Vector3(0.0, head_y + head_h * 0.3, -head_d * 0.15), Vector3(head_w * 1.06, head_h * 0.72, head_d * 0.95), hair, self)
		if style.begins_with("long") or style.begins_with("medium"):
			_sphere(Vector3(0.0, head_y - head_h * 0.6, -head_d * 0.5), Vector3(head_w * 1.1, head_h * 1.4, head_d * 0.9), hair, self)


func _pivot(pivot_name: String, pos: Vector3, parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = pivot_name
	node.position = pos
	parent.add_child(node)
	_pivots[pivot_name] = node
	return node


func _material(hex: int, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _color(hex)
	mat.roughness = roughness
	return mat


func _finished(hex: int, finish: String) -> StandardMaterial3D:
	var mat := _material(hex, 0.85)
	var f: Dictionary = CharacterRules.FINISHES[finish]
	mat.roughness = f["roughness"]
	mat.metallic = f["metalness"]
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


func _add(mesh: Mesh, pos: Vector3, scale: Vector3, mat: Material, parent: Node3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.scale = scale
	node.material_override = mat
	parent.add_child(node)


## Half sizes in metres.
func _sphere(pos: Vector3, half: Vector3, mat: Material, parent: Node3D) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = _SEGMENTS
	mesh.rings = _SEGMENTS / 2
	_add(mesh, pos, half * 2.0, mat, parent)


func _box(pos: Vector3, size: Vector3, mat: Material, parent: Node3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	_add(mesh, pos, size, mat, parent)


func _cylinder(pos: Vector3, radius: float, height: float, mat: Material, parent: Node3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = _SEGMENTS
	_add(mesh, pos, Vector3.ONE, mat, parent)
