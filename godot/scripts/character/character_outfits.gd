extends RefCounted
class_name CharacterOutfits
## Outfit extraction, application and presets, ported from src/character/outfits.js.


static func outfit_keys() -> Array:
	return CharacterSchema.keys_in_group("clothing")


static func extract(appearance: Dictionary) -> Dictionary:
	var out := {}
	for k in outfit_keys():
		out[k] = appearance[k]
	return out


## A new valid appearance with the outfit's clothing applied. Body, face and hair are untouched.
static func apply(appearance: Dictionary, outfit: Dictionary) -> Dictionary:
	var next: Dictionary = appearance.duplicate()
	for k in outfit_keys():
		if outfit.has(k):
			next[k] = outfit[k]
	return CharacterAppearance.sanitize(next)


static func presets() -> Array:
	return [
		{"id": "casual_tee", "category": "casual", "name": "Everyday tee", "outfit": _o({"top": "tshirt", "topColor": 0x2f4a7a, "bottom": "trousers", "bottomColor": 0x4a4f54, "watch": "sport"})},
		{"id": "casual_hoodie", "category": "casual", "name": "Streetwear", "outfit": _o({"top": "hoodie", "topColor": 0x4a4f54, "bottom": "trousers", "bottomColor": 0x1c1f22, "headwear": "cap", "headwearColor": 0x1c1f22})},
		{"id": "formal_suit", "category": "formal", "name": "Business", "outfit": _o({"top": "jacket", "topColor": 0x1c1f22, "topFinish": "matte", "bottom": "trousers", "bottomColor": 0x1c1f22, "shoes": "boots", "shoesColor": 0x1c1f22, "belt": "standard", "watch": "classic"})},
		{"id": "formal_shirt", "category": "formal", "name": "Smart shirt", "outfit": _o({"top": "shirt", "topColor": 0xd9d9d4, "bottom": "trousers", "bottomColor": 0x2f4a7a, "shoes": "boots", "belt": "standard", "watch": "classic"})},
		{"id": "sport_run", "category": "sportswear", "name": "Runner", "outfit": _o({"top": "tshirt", "topColor": 0x7a2f2f, "topFinish": "glossy", "bottom": "shorts", "bottomColor": 0x1c1f22, "shoesColor": 0xd9d9d4, "watch": "sport"})},
		{"id": "sport_shades", "category": "sportswear", "name": "Court", "outfit": _o({"top": "tshirt", "topColor": 0xd9d9d4, "bottom": "shorts", "bottomColor": 0x2f4a7a, "glasses": "sunglasses", "headwear": "cap", "headwearColor": 0x2f4a7a})},
		{"id": "tac_op", "category": "tactical", "name": "Operator", "outfit": _o({"top": "jacket", "topColor": 0x3e5b3a, "bottom": "trousers", "bottomColor": 0x3e5b3a, "shoes": "boots", "gloves": "tactical", "backpack": "large", "backpackColor": 0x3e5b3a, "belt": "tactical", "headwear": "helmet", "headwearColor": 0x3e5b3a})},
		{"id": "tac_stealth", "category": "tactical", "name": "Shadow", "outfit": _o({"top": "hoodie", "topColor": 0x1c1f22, "bottom": "trousers", "bottomColor": 0x1c1f22, "shoes": "boots", "gloves": "tactical", "mask": "balaclava", "belt": "tactical"})},
		{"id": "out_hike", "category": "outdoor", "name": "Hiker", "outfit": _o({"top": "hoodie", "topColor": 0x7a6a3a, "bottom": "trousers", "bottomColor": 0x4a4f54, "shoes": "boots", "backpack": "large", "backpackColor": 0x7a2f2f, "headwear": "cap", "headwearColor": 0x7a6a3a, "belt": "standard"})},
		{"id": "out_day", "category": "outdoor", "name": "Day trip", "outfit": _o({"top": "shirt", "topColor": 0x3e5b3a, "bottom": "shorts", "bottomColor": 0xc2a36b, "shoes": "boots", "backpack": "small", "glasses": "round"})},
		{"id": "season_winter", "category": "seasonal", "name": "Winter", "outfit": _o({"top": "jacket", "topColor": 0x7a2f2f, "bottom": "trousers", "bottomColor": 0x1c1f22, "shoes": "boots", "headwear": "beanie", "headwearColor": 0xd9d9d4, "accessory": "scarf", "accessoryColor": 0xd9d9d4, "gloves": "work", "glovesColor": 0x4a4f54})},
		{"id": "season_summer", "category": "seasonal", "name": "Summer", "outfit": _o({"top": "tshirt", "topColor": 0xc2a36b, "bottom": "shorts", "bottomColor": 0xd9d9d4, "glasses": "sunglasses", "accessory": "necklace", "accessoryColor": 0xc2a36b})},
	]


## Base outfit: every accessory off, matte finishes, sneakers. Preset values override these.
static func _o(extra: Dictionary) -> Dictionary:
	var base := {
		"headwear": "none", "mask": "none", "glasses": "none", "gloves": "none", "watch": "none",
		"backpack": "none", "belt": "none", "accessory": "none",
		"topFinish": "matte", "bottomFinish": "matte", "shoes": "sneakers",
	}
	base.merge(extra, true)
	return base
