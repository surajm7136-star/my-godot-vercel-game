extends RefCounted
class_name WeaponInventory
## Three weapon slots with an equipped index and a switching delay. Pure state, held in a Dictionary.
## Empty slots hold EMPTY. current is -1 when nothing is equipped.

const SLOT_COUNT := 3
const EMPTY := ""


static func create() -> Dictionary:
	var slots := []
	for i in SLOT_COUNT:
		slots.append(EMPTY)
	return {"slots": slots, "current": -1, "switch_until": 0.0}


## Puts a weapon in the first empty slot and equips it. If every slot is full, it replaces the equipped slot.
## Returns {slot, replaced}, where replaced is the id that was pushed out, or EMPTY.
static func pickup(inv: Dictionary, id: String) -> Dictionary:
	var slots: Array = inv["slots"]
	var idx := slots.find(EMPTY)
	var replaced := EMPTY
	if idx < 0:
		idx = maxi(0, inv["current"])
		replaced = slots[idx]
	slots[idx] = id
	inv["current"] = idx
	return {"slot": idx, "replaced": replaced}


## Empties a slot and returns the id that was in it, or EMPTY. If that slot was equipped, the next filled slot is equipped.
static func drop(inv: Dictionary, index: int) -> String:
	var slots: Array = inv["slots"]
	if index < 0 or index >= SLOT_COUNT or slots[index] == EMPTY:
		return EMPTY
	var id: String = slots[index]
	slots[index] = EMPTY
	if inv["current"] == index:
		inv["current"] = _next_filled(inv, index, 1)
	return id


## Equips a filled slot other than the current one and starts the switching delay. Returns true if it switched.
static func switch_to(inv: Dictionary, index: int, now_ms: float, switch_ms: float) -> bool:
	var slots: Array = inv["slots"]
	if index < 0 or index >= SLOT_COUNT or slots[index] == EMPTY or index == inv["current"]:
		return false
	inv["current"] = index
	inv["switch_until"] = now_ms + switch_ms
	return true


## Moves to the next (step 1) or previous (step -1) filled slot, wrapping around.
static func cycle(inv: Dictionary, step: int, now_ms: float, switch_ms: float) -> bool:
	var from: int = inv["current"] if inv["current"] >= 0 else 0
	var idx := _next_filled(inv, from, step)
	if idx < 0:
		return false
	return switch_to(inv, idx, now_ms, switch_ms)


static func is_switching(inv: Dictionary, now_ms: float) -> bool:
	return now_ms < inv["switch_until"]


static func current_id(inv: Dictionary) -> String:
	if inv["current"] < 0:
		return EMPTY
	return inv["slots"][inv["current"]]


static func _next_filled(inv: Dictionary, from: int, step: int) -> int:
	var slots: Array = inv["slots"]
	for i in SLOT_COUNT:
		var idx := posmod(from + step * (i + 1), SLOT_COUNT)
		if slots[idx] != EMPTY:
			return idx
	return -1
