extends Node3D
class_name WeaponModel
## Placeholder gun built from boxes, for the right hand and for the back. The barrel points along +Z and the
## muzzle sits at the barrel tip. kick() pushes the gun back briefly, flash() shows a muzzle flare, and
## play_reload() tips the gun down and back up over the reload time. Placeholder art only: no sights or textures.

const METAL := Color(0.16, 0.17, 0.19)
const WOOD := Color(0.42, 0.28, 0.16)
const FLASH := Color(1.0, 0.85, 0.4)
const LENGTH := {"pistol": 0.22, "smg": 0.42, "rifle": 0.78, "shotgun": 0.9, "sniper": 1.1, "lmg": 0.86, "dmr": 0.95}
const MUZZLE_AT := 0.525  # muzzle position as a fraction of the length, measured from the body centre

var category: String = "rifle"
var _length: float = 0.78
var _rig: Node3D = null
var _flash_mesh: MeshInstance3D = null
var _kick: float = 0.0
var _flash_left: float = 0.0
var _reload_t: float = -1.0
var _reload_time: float = 1.0


static func build(cat: String) -> WeaponModel:
	var w := WeaponModel.new()
	w.category = cat
	w._length = LENGTH.get(cat, 0.78)
	return w


func _ready() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	var l := _length
	_part(Vector3(0.0, 0.0, -l * 0.05), Vector3(0.05, 0.07, l * 0.55), METAL)
	_part(Vector3(0.0, 0.0, l * 0.375), Vector3(0.03, 0.035, l * 0.3), METAL)
	_part(Vector3(0.0, -0.085, -l * 0.2), Vector3(0.035, 0.1, 0.05), METAL)
	if category != "pistol":
		_part(Vector3(0.0, -0.09, 0.0), Vector3(0.03, 0.09, 0.05), METAL)
		_part(Vector3(0.0, 0.0, -l * 0.325 - 0.12), Vector3(0.045, 0.09, 0.24), WOOD)
	if category == "shotgun":
		_part(Vector3(0.0, -0.03, l * 0.3), Vector3(0.06, 0.05, 0.12), WOOD)
	if category == "sniper":
		_part(Vector3(0.0, 0.07, -l * 0.05), Vector3(0.03, 0.04, 0.2), METAL)
	var sphere := SphereMesh.new()
	sphere.radius = 0.05
	sphere.height = 0.1
	_flash_mesh = MeshInstance3D.new()
	_flash_mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = FLASH
	_flash_mesh.material_override = mat
	_flash_mesh.position = muzzle_local()
	_flash_mesh.visible = false
	_rig.add_child(_flash_mesh)


func muzzle_local() -> Vector3:
	return Vector3(0.0, 0.0, _length * MUZZLE_AT)


func muzzle_world() -> Vector3:
	return to_global(muzzle_local())


## Where a spent shell leaves the gun: just right of the receiver, behind the muzzle.
func eject_world() -> Vector3:
	return to_global(Vector3(0.05, 0.03, -_length * 0.1))


func kick() -> void:
	_kick = 1.0


func flash() -> void:
	_flash_left = 0.05
	_flash_mesh.visible = true


## Tips the gun down and back up over `seconds`.
func play_reload(seconds: float) -> void:
	_reload_time = maxf(seconds, 0.1)
	_reload_t = 0.0


func _process(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 8.0)
	var dip := 0.0
	if _reload_t >= 0.0:
		_reload_t += delta
		var p := _reload_t / _reload_time
		if p >= 1.0:
			_reload_t = -1.0
		else:
			dip = sin(p * PI)
	if _rig != null:
		_rig.position.z = -_kick * 0.04
		_rig.position.y = -dip * 0.08
		_rig.rotation.x = dip * 0.5
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash_mesh.visible = false


func _part(pos: Vector3, size: Vector3, colour: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mi.material_override = mat
	_rig.add_child(mi)
