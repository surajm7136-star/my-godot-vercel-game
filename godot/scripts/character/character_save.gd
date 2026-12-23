extends RefCounted
class_name CharacterSave
## Saves the player's appearance to user:// as one codec string (see CharacterCodec).
## A missing or damaged file falls back to the default appearance, so a bad save never blocks the game.

const PATH := "user://character.txt"


static func load_appearance() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return CharacterAppearance.default_appearance()
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return CharacterAppearance.default_appearance()
	return parse(file.get_as_text())


static func save_appearance(appearance: Dictionary) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the character to " + PATH)
		return
	file.store_string(CharacterCodec.encode(appearance))


## Pure: decodes saved text, or returns the default appearance when the text is not a valid save.
static func parse(text: String) -> Dictionary:
	var result := CharacterCodec.decode(text.strip_edges())
	if result["ok"]:
		return result["appearance"]
	return CharacterAppearance.default_appearance()
