extends RefCounted
class_name BodyChoice
## Which body the player uses: the procedural body, or the imported Freya model when her file is in the build.
## Freya is only offered when her scene exists, so a build without the file still runs with the procedural body.

const PROCEDURAL := "procedural"
const FREYA := "freya"
const FREYA_PATH := "res://assets/characters/showcase.glb"
const SAVE_PATH := "user://body.txt"
const FREYA_HEIGHT := 1.78  # metres, the same height as the procedural character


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


static func label(id: String) -> String:
	return "Freya" if id == FREYA else "Procedural"


static func load_saved() -> String:
	if not FileAccess.file_exists(SAVE_PATH):
		return PROCEDURAL
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return PROCEDURAL
	return resolve(file.get_as_text().strip_edges())


static func save(id: String) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(resolve(id))


## Puts the saved body on the player's model. Called once when a map spawns the player.
static func apply_saved(model: CharacterModel) -> void:
	if load_saved() == FREYA:
		model.use_scene(load(FREYA_PATH))
