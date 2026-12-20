extends RefCounted
class_name CharacterCodec
## Compact network form of an appearance, ported from src/character/codec.js.
## 1 version byte, then 1 byte per range or enum and 3 bytes per colour, all as lowercase hex.
## Ranges are quantised to 8 bits, so decode(encode(x)) matches within (max - min) / 255.

static func encoded_length() -> int:
	var n := 2
	for f in CharacterSchema.fields():
		n += 6 if f["type"] == "color" else 2
	return n


static func encode(appearance: Dictionary) -> String:
	var a := CharacterAppearance.sanitize(appearance)
	var s := _hex(CharacterSchema.APPEARANCE_VERSION, 2)
	for f in CharacterSchema.fields():
		var key: String = f["key"]
		match f["type"]:
			"range":
				s += _hex(roundi(((a[key] - f["min"]) / (f["max"] - f["min"])) * 255.0), 2)
			"enum":
				s += _hex(f["options"].find(a[key]), 2)
			"color":
				s += _hex(a[key], 6)
	return s


## Strict, server-safe decode. Returns {ok: true, appearance} or {ok: false, error}.
static func decode(text) -> Dictionary:
	if not text is String or (text as String).length() != encoded_length():
		return {"ok": false, "error": "bad format"}
	var s: String = text
	var hex_check := RegEx.create_from_string("^[0-9a-f]+$")
	if hex_check.search(s) == null:
		return {"ok": false, "error": "bad format"}
	if s.substr(0, 2).hex_to_int() != CharacterSchema.APPEARANCE_VERSION:
		return {"ok": false, "error": "unsupported version"}
	var i := 2
	var out := {}
	for f in CharacterSchema.fields():
		var key: String = f["key"]
		if f["type"] == "color":
			out[key] = s.substr(i, 6).hex_to_int()
			i += 6
			continue
		var byte: int = s.substr(i, 2).hex_to_int()
		i += 2
		if f["type"] == "range":
			out[key] = f["min"] + (float(byte) / 255.0) * (f["max"] - f["min"])
		else:
			if byte >= f["options"].size():
				return {"ok": false, "error": "unknown option for " + key}
			out[key] = f["options"][byte]
	var errors := CharacterAppearance.validate(out)
	if not errors.is_empty():
		return {"ok": false, "error": "; ".join(PackedStringArray(errors))}
	return {"ok": true, "appearance": out}


static func _hex(n: int, width: int) -> String:
	return ("%0" + str(width) + "x") % n
