extends RefCounted
class_name GameEnemyAI
## Enemy state step ported from src/game/enemyAI.js (Three.js prototype 0.6.0-dev).
## Enemies are Dictionaries. Behaviour: chase inside aggro range (following an A* path when the
## straight line is blocked), melee at close range with a cooldown, and idle drift beyond that.
## Positions are (x, z) on the ground plane; time is in milliseconds.


static func create_enemy(x: float, z: float, cfg: Dictionary, speed_roll: float, phase_roll: float) -> Dictionary:
	return {
		"x": x, "z": z, "yaw": 0.0, "health": cfg["health"], "alive": true,
		"speed": cfg["speed_min"] + speed_roll * cfg["speed_var"],
		"attack_at": 0.0, "phase": phase_roll * 6.0, "moving": false,
		"path": null, "path_idx": 0, "path_goal": null, "repath": 0.0,
	}


## Advances one enemy. target is a Dictionary {x, z}. Returns the damage dealt this step (0 if none).
static func step_enemy(e: Dictionary, target: Dictionary, dt: float, now: float, boxes: Array, cfg: Dictionary, bound: float, nav: Variant) -> int:
	e["phase"] += dt
	e["moving"] = false
	var dx: float = target["x"] - e["x"]
	var dz: float = target["z"] - e["z"]
	var dist := sqrt(dx * dx + dz * dz)
	if dist < cfg["aggro_range"] and dist > cfg["attack_range"]:
		var dirx := dx / dist
		var dirz := dz / dist
		if nav != null and not GameNavGrid.line_clear(nav, e["x"], e["z"], target["x"], target["z"]):
			e["repath"] = e["repath"] - dt
			var moved := INF
			if e["path_goal"] != null:
				moved = Vector2(e["path_goal"].x - target["x"], e["path_goal"].y - target["z"]).length()
			if e["path"] == null or e["repath"] <= 0.0 or moved > 5.0:
				e["path"] = GameNavGrid.find_path(nav, e["x"], e["z"], target["x"], target["z"], 9000)
				e["path_idx"] = 0
				e["path_goal"] = Vector2(target["x"], target["z"])
				e["repath"] = 0.9
			var wp: Variant = null
			if e["path"] != null and e["path_idx"] < e["path"].size():
				wp = e["path"][e["path_idx"]]
			while wp != null and Vector2(wp.x - e["x"], wp.y - e["z"]).length() < 1.1:
				e["path_idx"] += 1
				wp = e["path"][e["path_idx"]] if e["path_idx"] < e["path"].size() else null
			if wp != null:
				var wd := Vector2(wp.x - e["x"], wp.y - e["z"]).length()
				dirx = (wp.x - e["x"]) / wd
				dirz = (wp.y - e["z"]) / wd
		else:
			e["path"] = null
		var step: float = e["speed"] * dt
		var p := GameCollision.move_with_collision(e["x"], e["z"], dirx * step, dirz * step, cfg["radius"], boxes, bound)
		e["x"] = p.x
		e["z"] = p.y
		e["yaw"] = atan2(dirx, dirz)
		e["moving"] = true
		return 0
	if dist <= cfg["attack_range"]:
		if now > e["attack_at"]:
			e["attack_at"] = now + cfg["attack_cooldown_ms"]
			return int(cfg["attack_damage"])
		return 0
	var p2 := GameCollision.move_with_collision(e["x"], e["z"], sin(e["phase"]) * 0.35 * dt, cos(e["phase"]) * 0.35 * dt, cfg["radius"], boxes, bound)
	e["x"] = p2.x
	e["z"] = p2.y
	return 0
