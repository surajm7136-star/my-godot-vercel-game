extends RefCounted
class_name CharacterSchema
## Every customisation option, ported from src/character/schema.js. Each field is a Dictionary with
## key, group, label, type ("range", "enum" or "color") and def. Ranges add min and max; enums add options;
## colours (0xRRGGBB ints) add palette.

const APPEARANCE_VERSION := 1

const SKIN_TONES := [0xf1d2b8, 0xe0b48f, 0xc68c6a, 0xa86f4c, 0x7b4b32, 0x4e2f22]
const HAIR_COLORS := [0x0e0b0a, 0x3b2a1e, 0x6b4a2b, 0xa7773c, 0xd8b878, 0x8c8c8c, 0xb4442a]
const EYE_COLORS := [0x3a2a1c, 0x5b7a3c, 0x3f6f9f, 0x6e6e6e]
const FABRIC_COLORS := [0x1c1f22, 0x4a4f54, 0xd9d9d4, 0x2f4a7a, 0x7a2f2f, 0x3e5b3a, 0x7a6a3a, 0xc2a36b]


static func fields() -> Array:
	return [
		# Body
		_choice("bodyType", "body", "Body type", ["average", "slim", "athletic", "heavy"]),
		_range("height", "body", "Height", 0.92, 1.08),
		_range("shoulderWidth", "body", "Shoulder width", 0.85, 1.2),
		_range("chest", "body", "Chest size", 0.85, 1.2),
		_range("waist", "body", "Waist size", 0.8, 1.25),
		_range("armLength", "body", "Arm length", 0.92, 1.08),
		_range("legLength", "body", "Leg length", 0.92, 1.08),
		_range("muscle", "body", "Muscle definition", 0.0, 1.0, 0.3),
		# Face
		_color("skinTone", "face", "Skin tone", SKIN_TONES[2], SKIN_TONES),
		_range("faceWidth", "face", "Face width", 0.9, 1.12),
		_range("faceLength", "face", "Face length", 0.9, 1.12),
		_range("jawWidth", "face", "Jawline width", 0.8, 1.2),
		_range("chinSize", "face", "Chin", 0.7, 1.4),
		_choice("eyeShape", "face", "Eye shape", ["round", "almond", "narrow"]),
		_range("eyeSize", "face", "Eye size", 0.8, 1.3),
		_range("eyeSpacing", "face", "Eye spacing", 0.85, 1.15),
		_color("eyeColor", "face", "Eye color", EYE_COLORS[0], EYE_COLORS),
		_range("browThickness", "face", "Eyebrow thickness", 0.6, 1.6),
		_range("browHeight", "face", "Eyebrow height", 0.9, 1.1),
		_range("noseWidth", "face", "Nose width", 0.7, 1.4),
		_range("noseLength", "face", "Nose length", 0.7, 1.4),
		_range("lipFullness", "face", "Lips", 0.6, 1.6),
		_range("mouthWidth", "face", "Mouth width", 0.8, 1.2),
		_range("earSize", "face", "Ears", 0.7, 1.4),
		# Hair
		_choice("hairStyle", "hair", "Hairstyle", ["bald", "short_crop", "short_swept", "medium_wavy", "medium_straight", "long_straight", "long_wavy", "curly_short", "curly_afro"], "short_crop"),
		_choice("hairline", "hair", "Hairline", ["low", "normal", "high"], "normal"),
		_color("hairColor", "hair", "Hair color", HAIR_COLORS[1], HAIR_COLORS),
		_choice("mustache", "hair", "Mustache", ["none", "thin", "thick"]),
		_choice("beard", "hair", "Beard", ["none", "goatee", "short", "full"]),
		_choice("sideburns", "hair", "Sideburns", ["none", "short", "long"]),
		# Clothing (everything in this group is part of an outfit)
		_choice("headwear", "clothing", "Headwear", ["none", "cap", "beanie", "helmet"]),
		_color("headwearColor", "clothing", "Headwear color", FABRIC_COLORS[1], FABRIC_COLORS),
		_choice("mask", "clothing", "Mask", ["none", "bandana", "surgical", "balaclava"]),
		_color("maskColor", "clothing", "Mask color", FABRIC_COLORS[0], FABRIC_COLORS),
		_choice("glasses", "clothing", "Glasses", ["none", "round", "sunglasses"]),
		_choice("top", "clothing", "Top", ["tshirt", "shirt", "hoodie", "jacket"]),
		_color("topColor", "clothing", "Top color", FABRIC_COLORS[3], FABRIC_COLORS),
		_choice("topFinish", "clothing", "Top material", ["matte", "glossy", "leather"]),
		_choice("bottom", "clothing", "Bottom", ["trousers", "shorts"]),
		_color("bottomColor", "clothing", "Bottom color", FABRIC_COLORS[1], FABRIC_COLORS),
		_choice("bottomFinish", "clothing", "Bottom material", ["matte", "glossy", "leather"]),
		_choice("shoes", "clothing", "Shoes", ["sneakers", "boots"]),
		_color("shoesColor", "clothing", "Shoe color", FABRIC_COLORS[0], FABRIC_COLORS),
		_choice("gloves", "clothing", "Gloves", ["none", "tactical", "work"]),
		_color("glovesColor", "clothing", "Glove color", FABRIC_COLORS[0], FABRIC_COLORS),
		_choice("watch", "clothing", "Watch", ["none", "sport", "classic"]),
		_choice("backpack", "clothing", "Backpack", ["none", "small", "large"]),
		_color("backpackColor", "clothing", "Backpack color", FABRIC_COLORS[5], FABRIC_COLORS),
		_choice("belt", "clothing", "Belt", ["none", "standard", "tactical"]),
		_color("beltColor", "clothing", "Belt color", FABRIC_COLORS[0], FABRIC_COLORS),
		_choice("accessory", "clothing", "Accessory", ["none", "scarf", "necklace"]),
		_color("accessoryColor", "clothing", "Accessory color", FABRIC_COLORS[4], FABRIC_COLORS),
	]


static func field_by_key(key: String) -> Dictionary:
	for f in fields():
		if f["key"] == key:
			return f
	return {}


static func keys_in_group(group: String) -> Array:
	var out := []
	for f in fields():
		if f["group"] == group:
			out.append(f["key"])
	return out


static func face_presets() -> Array:
	return [
		{"id": "balanced", "name": "Balanced", "values": {}},
		{"id": "soft", "name": "Soft", "values": {"faceWidth": 1.04, "faceLength": 0.98, "jawWidth": 0.9, "chinSize": 0.9, "eyeSize": 1.1, "noseWidth": 0.95, "noseLength": 0.9, "lipFullness": 1.2, "earSize": 0.95}},
		{"id": "angular", "name": "Angular", "values": {"faceWidth": 0.97, "faceLength": 1.06, "jawWidth": 1.15, "chinSize": 1.2, "eyeSize": 0.95, "eyeShape": "narrow", "browThickness": 1.2, "noseLength": 1.1}},
		{"id": "round", "name": "Round", "values": {"faceWidth": 1.1, "faceLength": 0.94, "jawWidth": 1.0, "chinSize": 0.85, "eyeSize": 1.1, "eyeShape": "round"}},
		{"id": "narrow", "name": "Narrow", "values": {"faceWidth": 0.92, "faceLength": 1.08, "jawWidth": 0.85, "noseWidth": 0.9, "eyeShape": "almond"}},
	]


static func _range(key: String, group: String, label: String, min_value: float, max_value: float, def: float = 1.0) -> Dictionary:
	return {"key": key, "group": group, "label": label, "type": "range", "min": min_value, "max": max_value, "def": def}


static func _choice(key: String, group: String, label: String, options: Array, def: String = "") -> Dictionary:
	return {"key": key, "group": group, "label": label, "type": "enum", "options": options, "def": def if def != "" else options[0]}


static func _color(key: String, group: String, label: String, def: int, palette: Array) -> Dictionary:
	return {"key": key, "group": group, "label": label, "type": "color", "def": def, "palette": palette}
