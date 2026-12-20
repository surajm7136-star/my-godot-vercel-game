extends RefCounted
class_name SeededRng
## Seeded PRNG ported from src/core/rng.js (mulberry32). The same seed gives the same sequence as the prototype,
## so city generation can be checked against the prototype's output. 32-bit maths is done with masks because
## GDScript ints are 64-bit.

const MASK := 0xffffffff

var _a: int = 0


func _init(seed_value: int = 1) -> void:
	_a = seed_value & MASK


## Next value in [0, 1).
func next_float() -> float:
	_a = (_a + 0x6d2b79f5) & MASK
	var t := _a
	t = _imul((t ^ (t >> 15)) & MASK, (t | 1) & MASK)
	t = t ^ ((t + _imul((t ^ (t >> 7)) & MASK, (t | 61) & MASK)) & MASK)
	return float((t ^ (t >> 14)) & MASK) / 4294967296.0


## Same as the prototype's rr(rng, a, b): a + rng() * (b - a).
func range_f(a: float, b: float) -> float:
	return a + next_float() * (b - a)


## Same as the prototype's pick(rng, arr).
func pick(items: Array) -> Variant:
	return items[floori(next_float() * items.size())]


## Low 32 bits of a * b (Math.imul). Inputs must already be 32-bit unsigned.
static func _imul(a: int, b: int) -> int:
	var lo := (a & 0xffff) * b
	var hi := ((a >> 16) * b) & 0xffff
	return (lo + (hi << 16)) & MASK
