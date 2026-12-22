extends Area3D
class_name LootPickup
## A world pickup: ammo, a medkit or a weapon. Collected when the player walks into it.
## Placeholder look: a coloured cube with a label. No sound, animation or respawn.

signal collected(pickup: LootPickup)

const COLOURS := {"AMMO": Color(0.95, 0.8, 0.2), "MEDKIT": Color(0.25, 0.8, 0.35), "WEAPON": Color(0.3, 0.55, 0.95)}

var kind: String = "AMMO"
var weapon_id: String = ""
var _taken: bool = false


func setup(pickup_kind: String, id: String) -> void:
	kind = pickup_kind
	weapon_id = id


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3(0.5, 0.5, 0.5)
	mesh.mesh = cube
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLOURS.get(kind, Color.WHITE)
	mesh.material_override = mat
	add_child(mesh)

	var shape := SphereShape3D.new()
	shape.radius = 1.0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)

	var label := Label3D.new()
	label.text = _label_text()
	label.position = Vector3(0.0, 0.6, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.01
	label.font_size = 32
	add_child(label)

	body_entered.connect(_on_body_entered)


func _label_text() -> String:
	if kind == "WEAPON" and weapon_id != "":
		return WeaponCatalog.get_def(weapon_id)["name"]
	return kind


func _on_body_entered(body: Node3D) -> void:
	if _taken or not (body is PlayerController):
		return
	_taken = true
	collected.emit(self)
