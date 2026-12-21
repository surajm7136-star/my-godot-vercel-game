extends Node3D
class_name Civilian
## A background pedestrian that wanders the walkable city on the nav grid, pausing between walks.
## Single player only: nothing here is networked, and nothing here affects the player's health or progress.

const _MIN_IDLE := 2.0
const _MAX_IDLE := 6.0
const _TURN_RATE := 8.0
const _ARRIVE_DIST := 0.15

var model: CharacterModel
var _nav: Dictionary = {}
var _reach: PackedByteArray = PackedByteArray()
var _rng: SeededRng
var _path: Array = []
var _speed: float = 1.4
var _idle: float = 0.0
var _wander_limit: float = CityLayout.BOUND - 12.0


## Creates a civilian at `start` (x, z) with its own appearance, walking speed and idle timing.
static func create(nav: Dictionary, reach: PackedByteArray, rng: SeededRng, start: Vector2, appearance: Dictionary) -> Civilian:
	var c := Civilian.new()
	c._nav = nav
	c._reach = reach
	c._rng = rng
	c.position = Vector3(start.x, 0.0, start.y)
	c._speed = rng.range_f(1.1, 1.8)
	c._idle = rng.range_f(0.0, _MAX_IDLE)
	c.model = CharacterModel.new()
	c.add_child(c.model)
	c.model.apply(appearance)
	return c


func _process(delta: float) -> void:
	if _idle > 0.0:
		_idle -= delta
		model.speed_override = 0.0
		return
	if _path.is_empty():
		_choose_target()
		if _path.is_empty():
			_idle = _MIN_IDLE
			model.speed_override = 0.0
			return
	var here := Vector2(position.x, position.z)
	var waypoint: Vector2 = _path[0]
	var to := waypoint - here
	if to.length() < _ARRIVE_DIST:
		_path.pop_front()
		if _path.is_empty():
			_idle = _rng.range_f(_MIN_IDLE, _MAX_IDLE)
			model.speed_override = 0.0
		return
	var step := minf(_speed * delta, to.length())
	position += Vector3(to.x, 0.0, to.y).normalized() * step
	var want := atan2(to.x, to.y)
	model.rotation.y = lerp_angle(model.rotation.y, want, 1.0 - exp(-_TURN_RATE * delta))
	model.speed_override = _speed


## Picks a random reachable point and plans a path to it. Leaves _path empty if no route is found this time.
func _choose_target() -> void:
	for i in 12:
		var x := (_rng.next_float() * 2.0 - 1.0) * _wander_limit
		var z := (_rng.next_float() * 2.0 - 1.0) * _wander_limit
		if not GameNavGrid.mask_has(_nav, _reach, x, z):
			continue
		var path = GameNavGrid.find_path(_nav, position.x, position.z, x, z)
		if path is Array and not path.is_empty():
			_path = path.duplicate()
			return
