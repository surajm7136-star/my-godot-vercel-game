extends RefCounted
class_name MapSelect
## Chooses which map to open. Default is the Stage 1 test level. "?map=city" (web) or "--map=city" (desktop) opens the city view.
## Parsing is pure so it can be tested headless.

const TEST := "test"
const CITY := "city"
const VALLEY := "valley"


static func requested_map() -> String:
	if OS.has_feature("web"):
		var query = JavaScriptBridge.eval("window.location.search", true)
		return parse_query(query if query is String else "")
	return from_args(OS.get_cmdline_user_args())


## "?map=city&x=1" -> "city". Unknown or missing values give TEST.
static func parse_query(query: String) -> String:
	var q := query.trim_prefix("?")
	for part in q.split("&", false):
		if part.begins_with("map="):
			return _known(part.substr(4))
	return TEST


static func from_args(args: PackedStringArray) -> String:
	for arg in args:
		if arg.begins_with("--map="):
			return _known(arg.substr(6))
	return TEST


static func _known(value: String) -> String:
	if value == CITY or value == VALLEY:
		return value
	return TEST
