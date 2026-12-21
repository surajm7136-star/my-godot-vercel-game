extends RefCounted
class_name StanceRules
## Pure stance rules for the player: standing, crouching and prone. No nodes, so headless tests can load this file.
## Stances change on a press (toggle), not while held. Capsule heights are never below 2 x radius (0.4 m) or Godot clamps them.

const STAND := &"stand"
const CROUCH := &"crouch"
const PRONE := &"prone"

const HEIGHT_STAND := 1.8
const HEIGHT_CROUCH := 1.2
const HEIGHT_PRONE := 0.8


## Crouch toggles between standing and crouching. Prone toggles between standing and prone.
## Pressing crouch while prone gets up to a crouch; pressing prone while crouching goes flat.
static func next_stance(current: StringName, crouch_pressed: bool, prone_pressed: bool) -> StringName:
	if prone_pressed:
		return STAND if current == PRONE else PRONE
	if crouch_pressed:
		if current == PRONE:
			return CROUCH
		return STAND if current == CROUCH else CROUCH
	return current


static func speed_multiplier(stance: StringName) -> float:
	match stance:
		CROUCH:
			return 0.5
		PRONE:
			return 0.2
	return 1.0


static func capsule_height(stance: StringName) -> float:
	match stance:
		CROUCH:
			return HEIGHT_CROUCH
		PRONE:
			return HEIGHT_PRONE
	return HEIGHT_STAND


## Visual placeholder only: the model is squashed to the stance height. A real crouch or prone pose needs animation.
static func model_scale_y(stance: StringName) -> float:
	match stance:
		CROUCH:
			return HEIGHT_CROUCH / HEIGHT_STAND
		PRONE:
			return HEIGHT_PRONE / HEIGHT_STAND
	return 1.0


## Falls faster than this (m/s) cause a short landing recovery.
static func is_hard_landing(fall_speed: float, threshold: float = 6.0) -> bool:
	return fall_speed > threshold
