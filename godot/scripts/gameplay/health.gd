extends RefCounted
class_name GameHealth
## Pure health rules, ported from src/game/health.js. State is a Dictionary so it can
## be saved and inspected in tests. Times are millisecond timestamps.

static func create(max_value: int) -> Dictionary:
	return {"max": max_value, "value": max_value, "invulnerable_until": 0.0}


## Returns {"applied": bool, "dead": bool}. Damage inside the invulnerability window is ignored.
static func apply_damage(h: Dictionary, amount: int, now_ms: float, invuln_ms: float) -> Dictionary:
	if h["value"] <= 0 or now_ms < h["invulnerable_until"]:
		return {"applied": false, "dead": h["value"] <= 0}
	h["value"] = maxi(0, h["value"] - amount)
	h["invulnerable_until"] = now_ms + invuln_ms
	return {"applied": true, "dead": h["value"] <= 0}


static func heal(h: Dictionary, amount: int) -> void:
	h["value"] = mini(h["max"], h["value"] + amount)
