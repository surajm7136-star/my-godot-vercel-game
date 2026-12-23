extends Node
class_name WeaponController
## Holds the player's three weapon slots and fires the equipped weapon. With no firearm equipped, the fist is used.
## Numbers and rules live in weapon_catalog.gd, weapon_inventory.gd and gameplay/weapon.gd.
## Keys: 1-3 pick a slot, Q next weapon, X drops the equipped weapon, F fires, R reloads.
## Touch: FIRE, R and WPN (next weapon) buttons.
## Shots are hitscan rays from the camera centre, excluding the player. Shotguns fire several rays in a cone.
## Each shot draws a bullet streak, throws a shell from the gun, and plays that weapon's own sound. Hits leave sparks.
## Reloads tip the gun down. The gun is drawn in the hand when equipped and on the back when carried.

signal ammo_changed(text: String)

var impacts: int = 0
var kills: int = 0
var sfx: Sfx = null

var _inv: Dictionary = WeaponInventory.create()
var _guns: Array = [{}, {}, {}]
var _camera: Camera3D = null
var _player: CollisionObject3D = null
var _model: CharacterModel = null
var _held_node: WeaponModel = null
var _rng := RandomNumberGenerator.new()
var _last_text: String = ""
var _last_punch_ms: float = -1.0e18


func setup(camera: Camera3D, player: CollisionObject3D) -> void:
	_camera = camera
	_player = player
	_model = player.get_node_or_null("Model") as CharacterModel
	if sfx == null:
		sfx = Sfx.new()
		add_child(sfx)
	_rng.randomize()
	_inv = WeaponInventory.create()
	_guns = []
	for i in WeaponInventory.SLOT_COUNT:
		_guns.append({})
	for id in WeaponCatalog.STARTING_LOADOUT:
		_store(id)
	if not WeaponCatalog.STARTING_LOADOUT.is_empty():
		_inv["current"] = 0
	_refresh_visuals()
	_publish()


## Registers an enemy so its death is counted.
func track_enemy(enemy: EnemyTarget) -> void:
	enemy.died.connect(_on_enemy_died)


## Adds a weapon from the catalogue. A full inventory replaces the equipped weapon. Returns false for an unknown id.
func pickup_weapon(id: String) -> bool:
	if WeaponCatalog.get_def(id).is_empty():
		return false
	_store(id)
	_refresh_visuals()
	_play("pickup")
	_publish()
	return true


## Adds reserve rounds to the equipped weapon, capped at twice its starting reserve. False if no firearm is equipped.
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
		_refresh_visuals()
	_publish()
	return id


func select_slot(index: int) -> bool:
	var ok := WeaponInventory.switch_to(_inv, index, _now(), WeaponCatalog.SWITCH_MS)
	if ok:
		_refresh_visuals()
	return ok


func next_weapon() -> bool:
	var ok := WeaponInventory.cycle(_inv, 1, _now(), WeaponCatalog.SWITCH_MS)
	if ok:
		_refresh_visuals()
	return ok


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
	if gun.is_empty():
		var fist_gap: float = float(WeaponCatalog.MELEE[WeaponCatalog.FIST_ID]["fire_interval_ms"])
		if Input.is_action_just_pressed("fire") and now - _last_punch_ms >= fist_gap:
			_last_punch_ms = now
			_punch()
	else:
		var def := _equipped_def()
		if Input.is_action_just_pressed("reload") and GameWeapon.start_reload(gun, now):
			_play("reload")
			if _held_node != null:
				_held_node.play_reload(float(def["reload_ms"]) / 1000.0)
		if not WeaponInventory.is_switching(_inv, now):
			var wants_fire: bool = Input.is_action_pressed("fire") if def["auto"] else Input.is_action_just_pressed("fire")
			if wants_fire:
				var result := GameWeapon.try_fire(gun, now)
				if result == "fired":
					_fire(_equipped_id_raw(), def)
				elif result == "empty":
					_play("empty")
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


func _equipped_id_raw() -> String:
	var idx: int = _inv["current"]
	return "" if idx < 0 else String(_inv["slots"][idx])


## One punch: the arm swings, and anything within the fist's reach in front of the chest takes damage.
func _punch() -> void:
	if _model != null:
		_model.punch()
	_play("fist")
	if _model == null or _player == null:
		return
	var fist: Dictionary = WeaponCatalog.MELEE[WeaponCatalog.FIST_ID]
	var chest := _model.global_position + Vector3.UP * 1.2
	var forward := _model.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var query := PhysicsRayQueryParameters3D.create(chest, chest + forward * float(fist["range"]))
	query.exclude = [_player.get_rid()]
	var hit := _model.get_world_3d().direct_space_state.intersect_ray(query)
	var collider = hit.get("collider")
	if collider is EnemyTarget:
		collider.take_hit(int(fist["damage"]))
	elif collider is Vehicle or collider is Destructible:
		collider.take_damage(float(fist["damage"]), hit.get("position"))


func _fire(id: String, def: Dictionary) -> void:
	if _camera == null:
		return
	if sfx != null:
		sfx.play_shot(id, def)
	var muzzle: Vector3 = _camera.global_position
	if _held_node != null:
		muzzle = _held_node.muzzle_world()
		_held_node.kick()
		_held_node.flash()
		Effects.shell(get_parent(), _held_node.eject_world(), _held_node.global_transform.basis.x)
	var space := _camera.get_world_3d().direct_space_state
	var origin := _camera.global_position
	var xf_basis := _camera.global_transform.basis
	var streak_drawn := false
	for i in int(def["pellets"]):
		var off := WeaponCatalog.spread_offset(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), float(def["spread_deg"]))
		var dir := (-xf_basis.z).rotated(xf_basis.y, off.x).rotated(xf_basis.x, off.y)
		var far := origin + dir * float(def["range"])
		var query := PhysicsRayQueryParameters3D.create(origin, far)
		if _player != null:
			query.exclude = [_player.get_rid()]
		var hit := space.intersect_ray(query)
		var end := far
		if not hit.is_empty():
			end = hit.get("position")
			var collider = hit.get("collider")
			if collider is EnemyTarget:
				collider.take_hit(int(def["damage"]))
			elif collider is Vehicle or collider is Destructible:
				collider.take_damage(float(def["damage"]), end)
				Effects.sparks(get_parent(), end)
			else:
				impacts += 1
				Effects.sparks(get_parent(), end)
		if not streak_drawn:
			Tracer.spawn(get_parent(), muzzle, end)
			streak_drawn = true


## Re-attaches the guns after the character body is rebuilt, because CharacterModel.apply frees its children.
func refresh_model() -> void:
	_refresh_visuals()


## Rebuilds the gun models: the equipped firearm in the hand, one other filled slot on the back.
func _refresh_visuals() -> void:
	var idx: int = _inv["current"]
	var held: WeaponModel = null
	if idx >= 0 and _inv["slots"][idx] != WeaponInventory.EMPTY:
		held = WeaponModel.build(WeaponCatalog.get_def(_inv["slots"][idx])["category"])
	var back: WeaponModel = null
	for i in WeaponInventory.SLOT_COUNT:
		if i != idx and _inv["slots"][i] != WeaponInventory.EMPTY:
			back = WeaponModel.build(WeaponCatalog.get_def(_inv["slots"][i])["category"])
			break
	if _model == null:
		if held != null:
			held.free()
		if back != null:
			back.free()
		_held_node = null
		return
	_held_node = held
	_model.set_weapons(held, back)


func _play(kind: String) -> void:
	if sfx != null:
		sfx.play(kind)


func _publish() -> void:
	var now := _now()
	var text := "FIST"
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
