extends RefCounted
class_name Tuning
## Tuning values ported from the Three.js prototype 0.6.0-dev (src/config.js).
## Times are milliseconds unless the name says otherwise. Kept as plain constants so
## pure rules and tests can use them without any autoload.

const PLAYER_MAX_HEALTH := 100
const PLAYER_INVULN_MS := 500
const PLAYER_WALK_SPEED := 6.0
const PLAYER_SPRINT_SPEED := 10.0

const WEAPON_MAG_SIZE := 12
const WEAPON_START_RESERVE := 60
const WEAPON_FIRE_INTERVAL_MS := 190
const WEAPON_RELOAD_MS := 1150
const WEAPON_DAMAGE := 35
const WEAPON_RANGE := 75.0

const ENEMY_HEALTH := 60
const ENEMY_ATTACK_DAMAGE := 9
const ENEMY_ATTACK_COOLDOWN_MS := 1100
const ENEMY_AGGRO_RANGE := 27.0
const ENEMY_ATTACK_RANGE := 2.2

const PICKUP_AMMO_AMOUNT := 24
const PICKUP_MEDKIT_HEAL := 35
