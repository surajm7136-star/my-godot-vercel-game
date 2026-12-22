extends StaticBody3D
class_name Destructible
## Anything in the city that can be shot or punched: buildings, walls and props. Each is its own body with a health pool.
## At zero health its collision and visuals go, and debris falls where it stood. Vehicles use the same take_damage() call.
## The body sits at the origin, so the object's real centre is passed to setup() for the debris.
## Known gap: a window belongs to its building, so it cannot break on its own.

signal hit(at: Vector3, kind: String)
signal destroyed(at: Vector3, kind: String)

var kind: String = "prop"
var max_health: float = 100.0
var health: float = 100.0
var _size: Vector3 = Vector3.ONE
var _centre: Vector3 = Vector3.ZERO
var _colour: Color = Color.GRAY
var _meshes: Array = []
var _dead: bool = false


func setup(object_kind: String, hp: float, size: Vector3, centre: Vector3, colour: Color) -> void:
	kind = object_kind
	max_health = hp
	health = hp
	_size = size
	_centre = centre
	_colour = colour


func add_visual(mi: MeshInstance3D) -> void:
	add_child(mi)
	_meshes.append(mi)


func is_wrecked() -> bool:
	return _dead


## Takes damage at a world point. Returns true on the call that destroys it.
func take_damage(amount: float, at: Vector3) -> bool:
	if _dead:
		return false
	health = Destructible.after_damage(health, amount)
	hit.emit(at, kind)
	if health > 0.0:
		return false
	_die(at)
	return true


func _die(at: Vector3) -> void:
	_dead = true
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
	for m in _meshes:
		m.visible = false
	var debris_at := Vector3(_centre.x, _size.y * 0.5, _centre.z)
	Effects.debris(get_parent(), debris_at, _size, _colour, Destructible.debris_count(_size))
	destroyed.emit(at, kind)


## Health for a kind of object. Buildings grow with their height, glass is fragile, walls are tough and other props are light.
static func max_health_for(object_kind: String, height: float) -> float:
	if object_kind == "building":
		return 500.0 + height * 8.0
	if object_kind == "wall":
		return 500.0
	if object_kind == "glass":
		return 30.0
	return 80.0


static func after_damage(hp: float, amount: float) -> float:
	return maxf(0.0, hp - amount)


static func debris_count(size: Vector3) -> int:
	return clampi(int(size.length() * 2.0), 4, 18)
