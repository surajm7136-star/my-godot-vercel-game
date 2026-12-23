extends RefCounted
class_name BodyChoice
## Which body the player uses: the procedural body, or the imported Freya model when her file is in the build.
## Freya is only offered when her scene exists, so a build without the file still runs with the procedural body.
## Freya's clothes are her own mesh pieces, so an outfit style colours those pieces, or hides them for "none".

const PROCEDURAL := "procedural"
const FREYA := "freya"
const FREYA_PATH := "res://assets/characters/showcase.glb"
const SAVE_PATH := "user://body.txt"  # "body|outfit", for example "freya|street"
const FREYA_HEIGHT := 1.78  # metres, the same height as the procedural character

const ORIGINAL := "original"  # Freya's own materials
const NONE := "none"  # all clothing pieces removed
const OUTFITS := ["original", "street", "sport", "formal", "none"]
const CLOTH_PARTS := ["Top", "Skirt", "Stockings", "Under"]  # the clothing meshes in the Freya model

## Colour per clothing piece for each outfit style (0xRRGGBB). Styles not listed here keep the model's own colours.
const OUTFIT_COLOURS := {
	"street": {"Top": 0x1c1f22, "Skirt": 0x2f3136, "Stockings": 0x111111, "Under": 0x3a3d42},
	"sport": {"Top": 0x7a2f2f, "Skirt": 0x1c1f22, "Stockings": 0x1c1f22, "Under": 0xd9d9d4},
	"formal": {"Top": 0xd9d9d4, "Skirt": 0x2f4a7a, "Stockings": 0x1c1f22, "Under": 0xd9d9d4},
}


## The bodies this build can use, in menu order.
static func available() -> Array:
	var out := [PROCEDURAL]
	if ResourceLoader.exists(FREYA_PATH):
		out.append(FREYA)
	return out


## A usable body id: an unknown id, or Freya when her file is missing, falls back to the procedural body.
static func resolve(id) -> String:
	if id == FREYA and ResourceLoader.exists(FREYA_PATH):
		return FREYA
	return PROCEDURAL


## A known outfit style, or the model's own look for anything else.
static func resolve_outfit(style) -> String:
	return style if style is String and OUTFITS.has(style) else ORIGINAL


## Bone name as compared for matching: dots and underscores count as the same character.
static func bone_key(bone_name: String) -> String:
	return bone_name.replace(".", "_")


static func label(id: String) -> String:
	return "Freya" if id == FREYA else "Procedural"


static func outfit_label(style: String) -> String:
	match style:
		"street":
			return "Street"
		"sport":
			return "Sport"
		"formal":
			return "Formal"
		"none":
			return "No clothes"
		_:
			return "Original"


## Colour (0xRRGGBB) for one clothing piece in a style, or -1 to keep the model's own material.
static func outfit_colour(style: String, part: String) -> int:
	if not OUTFIT_COLOURS.has(style):
		return -1
	return OUTFIT_COLOURS[style].get(part, -1)


static func load_saved() -> String:
	return resolve(_saved_fields()[0])


static func load_outfit() -> String:
	return resolve_outfit(_saved_fields()[1])


static func save(id: String, outfit: String) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(resolve(id) + "|" + resolve_outfit(outfit))


## Puts the saved body and outfit on the player's model. Called once when a map spawns the player.
static func apply_saved(model: CharacterModel) -> void:
	if load_saved() == FREYA:
		model.use_scene(load(FREYA_PATH))
		model.set_scene_outfit(load_outfit())


## The saved "body|outfit" text as two fields. Missing or damaged saves give the procedural body and original outfit.
static func _saved_fields() -> PackedStringArray:
	var fields := PackedStringArray([PROCEDURAL, ORIGINAL])
	if not FileAccess.file_exists(SAVE_PATH):
		return fields
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return fields
	var parts := file.get_as_text().strip_edges().split("|")
	if parts.size() >= 1:
		fields[0] = parts[0]
	if parts.size() >= 2:
		fields[1] = parts[1]
	return fields
