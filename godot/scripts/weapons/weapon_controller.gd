extends Node
class_name WeaponController
## Holds the player's three weapon slots and fires the equipped weapon.
## Numbers and rules live in weapon_catalog.gd, weapon_inventory.gd and gameplay/weapon.gd.
## This node only connects them to input and the world.
##
## Keys: 1-3 pick a slot, Q next weapon, X drops the equipped weapon, F fires, R reloads.
## Touch: FIRE, R and WPN (next weapon) buttons.
## Shots are hitscan rays from the camera centre, excluding the player. Shotguns fire several rays in a cone.
## Not in this node yet: weapon models, muzzle flash, recoil, sound, impact effects, world pickups.

signal ammo_changed(text: String)

var impacts: int = 0
var kills: int = 0

var _inv: Dictionary = WeaponInventory.create()
var _guns: Array = [{}, {}, {}]
var _camera: Camera3D = null
var _player: CollisionObject3D = null
var _rng := RandomNumberGenerator.new()
var _last_text: String = ""


func setup(camera: Camera3D, player: CollisionObject3D) -> void:
	_camera = camera
	_player = player
	_rng.randomize()
	_inv = WeaponInventory.create()
	_guns = []
	for i in WeaponInventory.SLOT_COUNT:
		_guns.append({})
	for id in WeaponCatalog.STARTING_LOADOUT:
		_store(id)
	_inv["current"] = 0
	_publish()


## Registers an enemy so its death is counted.
func track_enemy(enemy: EnemyTarget) -> void:
	enemy.died.connect(_on_enemy_died)


## Adds a weapon from the catalogue. A full inventory replaces the equipped weapon. Returns false for an unknown id.
func pickup_weapon(id: String) -> bool:
	if WeaponCatalog.get_def(id).is_empty():
		return false
	_store(id)
	_publish()
	return true


## Adds reserve rounds to the equipped weapon, capped at twice its starting reserve. False if nothing is equipped.
func add_ammo(amount: int) -> bool:
	var gun := _equipped_gun()
	if gun.is_empty():
		return false
	gun["reserve"] = mini(gun["reserve"] + amount, int(_equipped_def()["reserve"]) * 2)
	_publish()
	return true


## Drops the equipped weapon and returns its id, or "" if nothing was equipped.
func drop_equipped() -> String:
	var idx: int = _inv["current"]
	if idx < 0:
		return ""
	var id := WeaponInventory.drop(_inv, idx)
	if id != "":
		_guns[idx] = {}
		_inv["switch_until"] = _now() + WeaponCatalog.SWITCH_MS
	_publish()
	return id


func select_slot(index: int) -> bool:
	return WeaponInventory.switch_to(_inv, index, _now(), WeaponCatalog.SWITCH_MS)


func next_weapon() -> bool:
	return WeaponInventory.cycle(_inv, 1, _now(), WeaponCatalog.SWITCH_MS)


func equipped_id() -> String:
	return WeaponInventory.current_id(_inv)


func _on_enemy_died(_enemy: EnemyTarget) -> void:
	kills += 1


func _physics_process(_delta: float) -> void:
	var now := _now()
	for g in _guns:
		if not g.is_empty():
			GameWeapon.update(g, now)
	for i in WeaponInventory.SLOT_COUNT:
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			select_slot(i)
	if Input.is_action_just_pressed("weapon_next"):
		next_weapon()
	if Input.is_action_just_pressed("drop_weapon"):
		drop_equipped()
	var gun := _equipped_gun()
	if not gun.is_empty():
		if Input.is_action_just_pressed("reload"):
			GameWeapon.start_reload(gun, now)
		if not WeaponInventory.is_switching(_inv, now):
			var def := _equipped_def()
			var wants_fire: bool = Input.is_action_pressed("fire") if def["auto"] else Input.is_action_just_pressed("fire")
			if wants_fire and GameWeapon.try_fire(gun, now) == "fired":
				_fire(def)
	_publish()


func _store(id: String) -> void:
	var r := WeaponInventory.pickup(_inv, id)
	_guns[r["slot"]] = _new_gun(id)


func _new_gun(id: String) -> Dictionary:
	var def := WeaponCatalog.get_def(id)
	return GameWeapon.create({
		"mag_size": def["mag"],
		"start_reserve": def["reserve"],
		"fire_interval_ms": def["fire_interval_ms"],
		"reload_ms": def["reload_ms"],
	})


func _equipped_gun() -> Dictionary:
	var idx: int = _inv["current"]
	if idx < 0:
		return {}
	return _guns[idx]


func _equipped_def() -> Dictionary:
	var idx: int = _inv["current"]
	if idx < 0:
		return {}
	return WeaponCatalog.get_def(_inv["slots"][idx])


func _fire(def: Dictionary) -> void:
	if _camera == null:
		return
	var space := _camera.get_world_3d().direct_space_state
	var origin := _camera.global_position
	var xf_basis := _camera.global_transform.basis
	for i in int(def["pellets"]):
		var off := WeaponCatalog.spread_offset(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), float(def["spread_deg"]))
		var dir := (-xf_basis.z).rotated(xf_basis.y, off.x).rotated(xf_basis.x, off.y)
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * float(def["range"]))
		if _player != null:
			query.exclude = [_player.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var collider = hit.get("collider")
		if collider is EnemyTarget:
			collider.take_hit(int(def["damage"]))
		else:
			impacts += 1


func _publish() -> void:
	var now := _now()
	var text := "NO WEAPON"
	var gun := _equipped_gun()
	if not gun.is_empty():
		var def := _equipped_def()
		var status := ""
		if gun["reloading"]:
			status = "RELOADING"
		elif WeaponInventory.is_switching(_inv, now):
			status = "SWITCHING"
		elif gun["ammo"] == 0:
			status = "EMPTY - press R"
		text = "%s   AMMO %d / %d%s" % [def["name"], gun["ammo"], gun["reserve"], ("   " + status) if status != "" else ""]
	text += "   impacts %d   kills %d" % [impacts, kills]
	if text != _last_text:
		_last_text = text
		ammo_changed.emit(text)


func _now() -> float:
	return float(Time.get_ticks_msec())
