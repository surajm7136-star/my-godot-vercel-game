extends RefCounted
class_name CharacterAppearance
## Default, sanitising and validating appearances, ported from src/character/appearance.js.
## An appearance is a Dictionary keyed by field key: floats for ranges, strings for enums, ints for colours.


static func default_appearance() -> Dictionary:
	var out := {}
	for f in CharacterSchema.fields():
		out[f["key"]] = f["def"]
	return out


## A fully valid appearance. Unknown keys are dropped; bad values fall back to defaults.
static func sanitize(input) -> Dictionary:
	var out := default_appearance()
	if not input is Dictionary:
		return out
	for f in CharacterSchema.fields():
		var key: String = f["key"]
		var v = input.get(key)
		match f["type"]:
			"range":
				if _is_number(v):
					out[key] = clampf(float(v), f["min"], f["max"])
			"enum":
				if v is String and f["options"].has(v):
					out[key] = v
			"color":
				if _is_int(v) and v >= 0 and v <= 0xffffff:
					out[key] = int(v)
	return out


## Strict check for untrusted data: lists every problem instead of repairing silently.
static func validate(input) -> Array:
	var errors := []
	if not input is Dictionary:
		return ["not an object"]
	for k in input.keys():
		if CharacterSchema.field_by_key(k).is_empty():
			errors.append("unknown field " + str(k))
	for f in CharacterSchema.fields():
		var key: String = f["key"]
		if not input.has(key):
			errors.append("missing " + key)
			continue
		var v = input[key]
		match f["type"]:
			"range":
				if not (_is_number(v) and v >= f["min"] and v <= f["max"]):
					errors.append(key + " out of range")
			"enum":
				if not f["options"].has(v):
					errors.append(key + " invalid option")
			"color":
				if not (_is_int(v) and v >= 0 and v <= 0xffffff):
					errors.append(key + " invalid color")
	return errors


## A random valid appearance from a seeded generator. Used for NPCs, so a given seed always gives the same crowd.
static func random(rng: SeededRng) -> Dictionary:
	var out := {}
	for f in CharacterSchema.fields():
		match f["type"]:
			"range":
				out[f["key"]] = rng.range_f(f["min"], f["max"])
			"enum":
				out[f["key"]] = rng.pick(f["options"])
			"color":
				out[f["key"]] = rng.pick(f["palette"])
	return out


static func equal(a: Dictionary, b: Dictionary, eps: float = 1e-9) -> bool:
	for f in CharacterSchema.fields():
		var key: String = f["key"]
		if f["type"] == "range":
			if absf(a[key] - b[key]) >= eps:
				return false
		elif a[key] != b[key]:
			return false
	return true


static func _is_number(v) -> bool:
	return (v is float or v is int) and not is_nan(v) and not is_inf(v)


## Whole number, whether it arrived as an int or as a float from JSON.
static func _is_int(v) -> bool:
	if v is int:
		return true
	return v is float and not is_nan(v) and not is_inf(v) and v == floorf(v)
