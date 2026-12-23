extends RefCounted
class_name InventoryRules
## Pure rules for the inventory: how a chosen value changes an appearance. No nodes, so the tests cover them.


## A copy of the appearance with one field changed. The result is always valid. Unknown field names change nothing.
static func set_field(appearance: Dictionary, key: String, value) -> Dictionary:
	var next := appearance.duplicate()
	if not CharacterSchema.field_by_key(key).is_empty():
		next[key] = value
	return CharacterAppearance.sanitize(next)


## Face preset: every face field goes back to its default first, then the preset's own values are applied.
static func apply_face_preset(appearance: Dictionary, preset_id: String) -> Dictionary:
	var next := appearance.duplicate()
	var preset := _find(CharacterSchema.face_presets(), preset_id)
	if not preset.is_empty():
		for key in CharacterSchema.keys_in_group("face"):
			next[key] = CharacterSchema.field_by_key(key)["def"]
		next.merge(preset["values"], true)
	return CharacterAppearance.sanitize(next)


## Outfit preset: replaces the clothing fields only. Body, face and hair stay as they are.
static func apply_outfit_preset(appearance: Dictionary, preset_id: String) -> Dictionary:
	var preset := _find(CharacterOutfits.presets(), preset_id)
	if preset.is_empty():
		return CharacterAppearance.sanitize(appearance)
	return CharacterOutfits.apply(appearance, preset["outfit"])


## Button text for an enum option, such as "long_wavy" becomes "Long wavy".
static func option_label(value) -> String:
	var words := str(value).replace("_", " ")
	return words.substr(0, 1).to_upper() + words.substr(1)


static func _find(list: Array, id: String) -> Dictionary:
	for item in list:
		if item["id"] == id:
			return item
	return {}
