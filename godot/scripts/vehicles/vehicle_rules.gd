extends RefCounted
class_name VehicleRules
## Vehicle catalogue and the pure driving rules. Placeholder tuning, not balance.
## Ground vehicles stay on the ground. Air vehicles climb and descend between min_alt and max_alt.
## Headings are yaw in radians: heading 0 faces -Z, the way the models are built.
##
## Controls (keyboard, and the touch buttons and stick for the same actions):
##   Ground: W throttle, S brake then reverse, A/D steer, Space handbrake (skids to a stop), E get out.
##   Air:    W throttle, S slow down, A/D turn, Space climb, C descend, E get out (only when landed).

const HANDBRAKE_MULT := 3.0

const CATALOG := {
	"bike": {"name": "Motorbike", "air": false, "max_speed": 26.0, "reverse": 6.0, "accel": 12.0, "brake": 14.0, "turn_rate": 2.8, "health": 220.0, "colour": 0x2d3a4a},
	"car": {"name": "Car", "air": false, "max_speed": 120.0 / 3.6, "reverse": 8.0, "accel": 11.0, "brake": 12.0, "turn_rate": 2.0, "health": 600.0, "colour": 0x8a2b2b},
	"helicopter": {"name": "Helicopter", "air": true, "max_speed": 32.0, "reverse": 10.0, "accel": 10.0, "brake": 8.0, "turn_rate": 1.6, "climb": 7.0, "min_alt": 0.0, "max_alt": 60.0, "health": 500.0, "colour": 0x4d5a3a},
	"jet": {"name": "Fighter jet", "air": true, "max_speed": 80.0, "reverse": 0.0, "accel": 26.0, "brake": 10.0, "turn_rate": 1.1, "climb": 12.0, "min_alt": 3.0, "max_alt": 120.0, "health": 400.0, "colour": 0x5e6670},
}


## Metres per second to km/h, for the speed readout.
static func kmh(speed: float) -> float:
	return absf(speed) * 3.6


## The heading that points forward_of() along the offset (dx, dz) in (x, z), for steering toward a target.
static func heading_to(dx: float, dz: float) -> float:
	return atan2(-dx, -dz)


static func forward_of(heading: float) -> Vector3:
	return Vector3(-sin(heading), 0.0, -cos(heading))


## Throttle is -1..1. Positive throttle accelerates toward max speed, negative toward reverse speed.
## Zero throttle, or a change of direction, brakes.
static func next_speed(speed: float, throttle: float, spec: Dictionary, dt: float) -> float:
	var target := 0.0
	if throttle > 0.01:
		target = throttle * float(spec["max_speed"])
	elif throttle < -0.01:
		target = throttle * float(spec["reverse"])
	var braking := absf(speed) > 0.01 and (absf(target) < 0.01 or signf(target) != signf(speed))
	var rate := float(spec["brake"]) if braking else float(spec["accel"])
	return move_toward(speed, target, rate * dt)


## Handbrake: a much stronger brake that only slows the vehicle toward a stop.
static func next_handbrake(speed: float, spec: Dictionary, dt: float) -> float:
	return move_toward(speed, 0.0, float(spec["brake"]) * HANDBRAKE_MULT * dt)


## Steering turns only a moving vehicle. A reversing vehicle turns the other way, as a car does.
static func next_heading(heading: float, steer: float, speed: float, spec: Dictionary, dt: float) -> float:
	var grip := clampf(absf(speed) / (float(spec["max_speed"]) * 0.3), 0.0, 1.0)
	return heading - steer * float(spec["turn_rate"]) * grip * signf(speed) * dt


static func next_altitude(altitude: float, climb: float, spec: Dictionary, dt: float) -> float:
	return clampf(altitude + climb * float(spec["climb"]) * dt, float(spec["min_alt"]), float(spec["max_alt"]))


## A contact counts as a wall hit when its surface is steep. Floors and slopes have a mostly upward normal.
static func is_wall_hit(normal: Vector3) -> bool:
	return absf(normal.y) < 0.5


## Damage from a crash: nothing below the crash speed, growing with speed above it.
static func crash_damage(speed: float) -> float:
	return maxf(0.0, absf(speed) - 6.0) * 4.0
