extends RefCounted
class_name GameWeapon
## Pure weapon state machine (ammo, fire cooldown, reload), ported from src/game/weapon.js.
## cfg is a Dictionary with mag_size, start_reserve, fire_interval_ms, reload_ms.

const NEVER_FIRED := -1.0e18

static func create(cfg: Dictionary) -> Dictionary:
	return {
		"cfg": cfg,
		"ammo": cfg["mag_size"],
		"reserve": cfg["start_reserve"],
		"reloading": false,
		"reload_at": 0.0,
		"last_shot": NEVER_FIRED,
	}


## Returns "fired", "reloading", "cooldown" or "empty".
static func try_fire(w: Dictionary, now_ms: float) -> String:
	if w["reloading"]:
		return "reloading"
	if now_ms - w["last_shot"] < w["cfg"]["fire_interval_ms"]:
		return "cooldown"
	w["last_shot"] = now_ms
	if w["ammo"] <= 0:
		return "empty"
	w["ammo"] -= 1
	return "fired"


## Returns true if a reload started.
static func start_reload(w: Dictionary, now_ms: float) -> bool:
	if w["reloading"] or w["ammo"] == w["cfg"]["mag_size"] or w["reserve"] <= 0:
		return false
	w["reloading"] = true
	w["reload_at"] = now_ms + w["cfg"]["reload_ms"]
	return true


## Call every frame. Returns "reloaded" on the frame a reload completes, otherwise "".
static func update(w: Dictionary, now_ms: float) -> String:
	if w["reloading"] and now_ms >= w["reload_at"]:
		var amount: int = mini(w["cfg"]["mag_size"] - w["ammo"], w["reserve"])
		w["ammo"] += amount
		w["reserve"] -= amount
		w["reloading"] = false
		return "reloaded"
	return ""
