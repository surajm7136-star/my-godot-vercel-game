extends RefCounted
class_name ReferenceP7
## Checks the character appearance port (schema, sanitising, validation, codec, outfits, rules) against the prototype.
## Expected values come from p7_character.json, written by gen_p7.mjs (runs the prototype's JavaScript in Node 22).
## Do not edit the JSON by hand.

const DATA_PATH := "res://tests/reference/p7_character.json"


## Each entry: [passed: bool, label: String].
static func checks() -> Array:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		return [[false, "prototype character reference could not be read from " + DATA_PATH]]
	var d = JSON.parse_string(file.get_as_text())
	if not d is Dictionary:
		return [[false, "prototype character reference is not valid JSON"]]
	var out := []

	out.append([_first_mismatch(CharacterSchema.fields(), d["fields"]) < 0, "all %d schema fields match schema.js (keys, types, ranges, defaults, options, palettes)" % d["fields"].size()])
	out.append([_same([CharacterSchema.SKIN_TONES, CharacterSchema.HAIR_COLORS, CharacterSchema.EYE_COLORS, CharacterSchema.FABRIC_COLORS],
		[d["skin_tones"], d["hair_colors"], d["eye_colors"], d["fabric_colors"]]), "colour palettes match schema.js"])
	out.append([CharacterCodec.encoded_length() == int(d["encoded_length"]), "encoded appearance is %d characters" % int(d["encoded_length"])])
	out.append([_same(CharacterAppearance.default_appearance(), d["default_appearance"]), "default appearance matches schema defaults"])
	out.append([_same(CharacterSchema.face_presets(), d["face_presets"]), "face presets match schema.js"])
	out.append([_same(CharacterRules.FINISHES, d["finishes"]), "surface finishes match rules.js"])

	var sanitize_ok := true
	for c in d["sanitize_cases"]:
		if not _same(CharacterAppearance.sanitize(c["input"]), c["output"]):
			sanitize_ok = false
	out.append([sanitize_ok, "sanitising clamps ranges and rejects bad enums and colours, as appearance.js"])

	var validate_ok := true
	for c in d["validate_cases"]:
		if not _same(CharacterAppearance.validate(c["input"]), c["errors"]):
			validate_ok = false
	out.append([validate_ok, "validation lists the same errors, in the same order, as appearance.js"])

	var encode_index := -1
	for i in d["cases"].size():
		var c: Dictionary = d["cases"][i]
		if CharacterCodec.encode(c["appearance"]) != c["encoded"]:
			encode_index = i
			break
	out.append([encode_index < 0, "encoding matches codec.js for %d appearances; first mismatch index %d" % [d["cases"].size(), encode_index]])

	var decode_index := -1
	for i in d["cases"].size():
		var c: Dictionary = d["cases"][i]
		var got := CharacterCodec.decode(c["encoded"])
		if not (got["ok"] and _same(got["appearance"], c["decoded"])):
			decode_index = i
			break
	out.append([decode_index < 0, "decoding matches codec.js for %d appearances; first mismatch index %d" % [d["cases"].size(), decode_index]])

	var bad_ok := true
	for c in d["decode_bad"]:
		if not _same(CharacterCodec.decode(c["input"]), c["result"]):
			bad_ok = false
	out.append([bad_ok, "%d malformed codes are rejected with the same error messages" % d["decode_bad"].size()])

	var body_index := -1
	var hidden_index := -1
	for i in d["cases"].size():
		var c: Dictionary = d["cases"][i]
		var a: Dictionary = c["appearance"]
		if body_index < 0 and not _same(CharacterRules.compute_body(a), c["body"]):
			body_index = i
		if hidden_index < 0 and not (_same(CharacterRules.hidden_parts(a), c["hidden"]) and CharacterRules.sleeves_of(a) == c["sleeves"] and CharacterRules.legs_of(a) == c["legs"]):
			hidden_index = i
	out.append([body_index < 0, "body proportions match rules.js for %d appearances; first mismatch index %d" % [d["cases"].size(), body_index]])
	out.append([hidden_index < 0, "hidden parts, sleeve length and leg length match rules.js; first mismatch index %d" % hidden_index])

	var preset_ok := true
	var preset_encoded_ok := true
	var ref_presets := []
	for p in d["presets"]:
		ref_presets.append({"id": p["id"], "category": p["category"], "name": p["name"], "outfit": p["outfit"]})
	if not _same(CharacterOutfits.presets(), ref_presets):
		preset_ok = false
	for p in d["presets"]:
		var applied := CharacterOutfits.apply(CharacterAppearance.default_appearance(), p["outfit"])
		if not (_same(applied, p["applied"]) and CharacterCodec.encode(applied) == p["applied_encoded"]):
			preset_encoded_ok = false
	out.append([preset_ok, "all %d outfit presets match outfits.js (id, category, name, clothing)" % d["presets"].size()])
	out.append([preset_encoded_ok, "applying each outfit gives the same appearance and code as outfits.js"])
	return out


## Generic deep comparison over the keys present in the reference (numbers within 1e-9).
static func _same(got: Variant, ref: Variant) -> bool:
	if ref is Dictionary:
		if not got is Dictionary:
			return false
		for k in ref:
			if not got.has(k) or not _same(got[k], ref[k]):
				return false
		return true
	if ref is Array:
		if not got is Array or got.size() != ref.size():
			return false
		for i in ref.size():
			if not _same(got[i], ref[i]):
				return false
		return true
	if ref is float or ref is int:
		if not (got is float or got is int):
			return false
		return absf(float(got) - float(ref)) < 1e-9
	return got == ref


static func _first_mismatch(got: Array, ref: Array) -> int:
	for i in mini(got.size(), ref.size()):
		if not _same(got[i], ref[i]):
			return i
	return -1 if got.size() == ref.size() else mini(got.size(), ref.size())
