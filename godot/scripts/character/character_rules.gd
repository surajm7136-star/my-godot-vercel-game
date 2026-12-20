extends RefCounted
class_name CharacterRules
## Compatibility rules and body proportions, ported from src/character/rules.js. Pure maths, no nodes.

const _BODY_TYPES := {
	"average": {"chest": 1.0, "waist": 1.0, "shoulder": 1.0, "limb": 1.0},
	"slim": {"chest": 0.92, "waist": 0.9, "shoulder": 0.95, "limb": 0.9},
	"athletic": {"chest": 1.08, "waist": 0.95, "shoulder": 1.06, "limb": 1.08},
	"heavy": {"chest": 1.12, "waist": 1.25, "shoulder": 1.02, "limb": 1.15},
}

const FINISHES := {
	"matte": {"roughness": 0.9, "metalness": 0.0},
	"glossy": {"roughness": 0.3, "metalness": 0.12},
	"leather": {"roughness": 0.55, "metalness": 0.04},
}


## Parts of the base body that an item hides, so pieces never clip through one another. Sorted.
static func hidden_parts(a: Dictionary) -> Array:
	var hidden := {}
	if a["headwear"] == "helmet" or a["headwear"] == "beanie":
		hidden["hair"] = true
	if a["mask"] == "balaclava":
		hidden["hair"] = true
		hidden["mustache"] = true
		hidden["beard"] = true
		hidden["sideburns"] = true
	if a["mask"] == "bandana" or a["mask"] == "surgical":
		hidden["mustache"] = true
		hidden["beard"] = true
	if a["headwear"] == "helmet":
		hidden["sideburns"] = true
	var out := hidden.keys()
	out.sort()
	return out


static func sleeves_of(a: Dictionary) -> String:
	return "short" if a["top"] == "tshirt" else "long"


static func legs_of(a: Dictionary) -> String:
	return "short" if a["bottom"] == "shorts" else "long"


## Skeleton-compatible dimensions in metres. Segment lengths are renormalised to sum to the character's height.
static func compute_body(a: Dictionary) -> Dictionary:
	var bt: Dictionary = _BODY_TYPES[a["bodyType"]]
	var h: float = 1.78 * a["height"]
	var raw_leg: float = 0.88 * a["legLength"]
	var raw_torso: float = 0.58
	var raw_neck: float = 0.08
	var raw_head: float = 0.23
	var s: float = h / (raw_leg + raw_torso + raw_neck + raw_head)
	var leg: float = raw_leg * s
	var arm: float = a["armLength"] * s
	var m: float = a["muscle"]
	var arm_r: float = 0.04 * bt["limb"] * (1.0 + 0.3 * m) * s
	var chest_half_w: float = 0.165 * a["chest"] * bt["chest"] * (1.0 + 0.1 * m) * s
	# Independent sliders must never produce an impossible skeleton: shoulders stay wide enough for the arms to clear
	# the chest, and the waist never grows beyond a plausible ratio of the chest.
	var shoulder_half: float = maxf(0.23 * a["shoulderWidth"] * bt["shoulder"] * s, chest_half_w + arm_r * 0.6)
	var waist_half_w: float = minf(0.135 * a["waist"] * bt["waist"] * s, chest_half_w * 1.3)
	return {
		"height": h,
		"legLen": leg, "thighLen": leg * 0.5, "shinLen": leg * 0.45, "footH": leg * 0.05,
		"torsoLen": raw_torso * s, "neckLen": raw_neck * s, "headLen": raw_head * s,
		"upperArmLen": 0.31 * arm, "foreArmLen": 0.27 * arm, "handLen": 0.09 * arm,
		"shoulderHalf": shoulder_half, "chestHalfW": chest_half_w,
		"chestHalfD": 0.105 * (1.0 + 0.25 * (a["chest"] - 1.0)) * s,
		"waistHalfW": waist_half_w, "waistHalfD": 0.1 * sqrt(a["waist"] * bt["waist"]) * s,
		"armR": arm_r, "legR": 0.06 * bt["limb"] * (1.0 + 0.25 * m) * s,
	}
