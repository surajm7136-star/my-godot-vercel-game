extends RefCounted
class_name WeaponCatalog
## Firearm definitions for Stage B. Pure data, no nodes. All numbers are placeholder tuning, not balance.
## Fields: name, category, mag, reserve, fire_interval_ms, reload_ms, damage (per pellet), range (m),
## spread_deg (half cone), pellets, auto (hold to fire). Every weapon is hitscan for now.
## Not in this catalogue yet: grenades, melee, rocket launchers and attachments.

const SWITCH_MS := 300.0
## Unarmed at the start. The fist is the default and is used whenever no firearm is equipped.
const STARTING_LOADOUT: Array = []

const FIST_ID := "fist"
## Melee weapons, kept apart from DATA so the firearm count stays 16. Range is in metres from the chest.
const MELEE := {"fist": {"name": "Fist", "category": "melee", "fire_interval_ms": 450, "damage": 12, "range": 1.6, "auto": false}}

const DATA := {
	"pistol_standard": {"name": "Standard pistol", "category": "pistol", "mag": 12, "reserve": 60, "fire_interval_ms": 190, "reload_ms": 1150, "damage": 35, "range": 75.0, "spread_deg": 1.0, "pellets": 1, "auto": false},
	"pistol_heavy": {"name": "Heavy pistol", "category": "pistol", "mag": 7, "reserve": 35, "fire_interval_ms": 320, "reload_ms": 1500, "damage": 55, "range": 70.0, "spread_deg": 0.8, "pellets": 1, "auto": false},
	"pistol_revolver": {"name": "Revolver", "category": "pistol", "mag": 6, "reserve": 30, "fire_interval_ms": 450, "reload_ms": 2200, "damage": 70, "range": 80.0, "spread_deg": 0.5, "pellets": 1, "auto": false},
	"pistol_suppressed": {"name": "Suppressed pistol", "category": "pistol", "mag": 10, "reserve": 50, "fire_interval_ms": 210, "reload_ms": 1300, "damage": 28, "range": 55.0, "spread_deg": 0.9, "pellets": 1, "auto": false},
	"smg_compact": {"name": "Compact SMG", "category": "smg", "mag": 25, "reserve": 150, "fire_interval_ms": 85, "reload_ms": 1400, "damage": 18, "range": 40.0, "spread_deg": 2.2, "pellets": 1, "auto": true},
	"smg_standard": {"name": "Standard SMG", "category": "smg", "mag": 30, "reserve": 150, "fire_interval_ms": 100, "reload_ms": 1600, "damage": 22, "range": 55.0, "spread_deg": 1.8, "pellets": 1, "auto": true},
	"rifle_auto": {"name": "Assault rifle (auto)", "category": "rifle", "mag": 30, "reserve": 120, "fire_interval_ms": 110, "reload_ms": 1900, "damage": 30, "range": 90.0, "spread_deg": 1.4, "pellets": 1, "auto": true},
	"rifle_semi": {"name": "Assault rifle (semi)", "category": "rifle", "mag": 20, "reserve": 100, "fire_interval_ms": 180, "reload_ms": 1800, "damage": 38, "range": 95.0, "spread_deg": 0.9, "pellets": 1, "auto": false},
	"shotgun_pump": {"name": "Pump-action shotgun", "category": "shotgun", "mag": 6, "reserve": 24, "fire_interval_ms": 800, "reload_ms": 2800, "damage": 12, "range": 25.0, "spread_deg": 6.0, "pellets": 8, "auto": false},
	"shotgun_semi": {"name": "Semi-automatic shotgun", "category": "shotgun", "mag": 8, "reserve": 32, "fire_interval_ms": 350, "reload_ms": 2600, "damage": 11, "range": 25.0, "spread_deg": 5.5, "pellets": 8, "auto": false},
	"shotgun_double": {"name": "Double-barrel shotgun", "category": "shotgun", "mag": 2, "reserve": 16, "fire_interval_ms": 250, "reload_ms": 2400, "damage": 14, "range": 20.0, "spread_deg": 7.0, "pellets": 8, "auto": false},
	"sniper_bolt": {"name": "Bolt-action sniper", "category": "sniper", "mag": 5, "reserve": 25, "fire_interval_ms": 1200, "reload_ms": 3000, "damage": 95, "range": 200.0, "spread_deg": 0.1, "pellets": 1, "auto": false},
	"sniper_semi": {"name": "Semi-automatic sniper", "category": "sniper", "mag": 10, "reserve": 40, "fire_interval_ms": 600, "reload_ms": 2600, "damage": 60, "range": 180.0, "spread_deg": 0.2, "pellets": 1, "auto": false},
	"dmr": {"name": "Designated marksman rifle", "category": "dmr", "mag": 20, "reserve": 80, "fire_interval_ms": 300, "reload_ms": 2200, "damage": 45, "range": 150.0, "spread_deg": 0.4, "pellets": 1, "auto": false},
	"lmg_belt": {"name": "Belt-fed LMG", "category": "lmg", "mag": 100, "reserve": 200, "fire_interval_ms": 80, "reload_ms": 5000, "damage": 26, "range": 110.0, "spread_deg": 2.5, "pellets": 1, "auto": true},
	"lmg_magazine": {"name": "Magazine-fed LMG", "category": "lmg", "mag": 45, "reserve": 135, "fire_interval_ms": 95, "reload_ms": 3200, "damage": 28, "range": 110.0, "spread_deg": 2.0, "pellets": 1, "auto": true},
}

const REQUIRED_FIELDS := ["name", "category", "mag", "reserve", "fire_interval_ms", "reload_ms", "damage", "range", "spread_deg", "pellets", "auto"]


static func ids() -> Array:
	return DATA.keys()


## Empty dictionary for an unknown id.
static func get_def(id: String) -> Dictionary:
	return DATA.get(id, {})


## Shot direction offset in radians for a random pair a, b in -1..1 inside a square cone of half-angle spread_deg.
static func spread_offset(a: float, b: float, spread_deg: float) -> Vector2:
	var k := deg_to_rad(spread_deg)
	return Vector2(clampf(a, -1.0, 1.0) * k, clampf(b, -1.0, 1.0) * k)
