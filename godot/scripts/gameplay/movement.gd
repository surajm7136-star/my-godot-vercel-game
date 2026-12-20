extends RefCounted
class_name GameMovement
## Pure movement rule ported from src/game/movement.js. Converts stick input and camera yaw
## into a world-space displacement for one frame. moveY uses the prototype's screen convention.
## The port reproduces the prototype's output exactly; its reference values come from running the
## JavaScript itself (tests/reference/gen_p3.mjs). Do not change the maths without regenerating them.

static func compute_move(move_x: float, move_y: float, yaw: float, speed: float, dt: float) -> Dictionary:
	var moving := absf(move_x) + absf(move_y) > 0.05
	var x := move_x
	var z := move_y
	var len_sq := x * x + z * z
	if len_sq > 1.0:
		var l := sqrt(len_sq)
		x /= l
		z /= l
	var c := cos(yaw)
	var s := sin(yaw)
	var wx := x * c + z * s
	var wz := -x * s + z * c
	return {
		"dx": wx * speed * dt,
		"dz": wz * speed * dt,
		"moving": moving,
		"has_facing": moving,
		"facing": atan2(wx, wz) if moving else 0.0,
	}
