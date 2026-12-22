extends RefCounted
class_name SoundBank
## Procedural sound effects and music. Everything is synthesised from noise and sine tones when first needed,
## so the project ships no audio files. Samples are floats in -1..1 at RATE; to_pcm16() converts them for AudioStreamWAV.
## LOOP_KINDS are one-second engine and rotor loops built from whole-number frequencies, so they repeat without a click.

const RATE := 22050
const KINDS := ["shot_pistol", "shot_rifle", "shot_shotgun", "shot_sniper", "fist", "empty", "reload", "pickup", "heal",
	"glass", "impact", "boom", "step", "horn", "door"]
const LOOP_KINDS := ["engine_car", "engine_bike", "rotor", "jet"]

const MUSIC_SECONDS := 8.0
## Four chords (Am, F, C, G) with a bass note each. Each chord fades in and out, so the loop is seamless.
const CHORDS := [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [261.63, 329.63, 392.0], [196.0, 246.94, 293.66]]
const BASS := [110.0, 87.31, 130.81, 98.0]


static func samples(kind: String) -> PackedFloat32Array:
	var rng := SeededRng.new(7)
	match kind:
		"shot_pistol":
			return _shot(rng, 0.22, 0.5, 180.0, 28.0)
		"shot_rifle":
			return _shot(rng, 0.3, 0.6, 140.0, 22.0)
		"shot_shotgun":
			return _shot(rng, 0.42, 0.9, 90.0, 14.0)
		"shot_sniper":
			return _shot(rng, 0.55, 0.85, 110.0, 10.0)
		"fist":
			return _thump(rng, 0.12, 120.0)
		"empty":
			return _click(rng, 0.03)
		"reload":
			return _reload(rng)
		"pickup":
			return _chime(0.22, [660.0, 990.0])
		"heal":
			return _chime(0.35, [392.0, 523.0, 659.0])
		"glass":
			return _tinkle(rng, 0.45)
		"impact":
			return _impact(rng)
		"boom":
			return _boom(rng)
		"step":
			return _step(rng)
		"horn":
			return _horn()
		"door":
			return _door(rng)
		"engine_car":
			return _loop(55.0, 6, 1.0)
		"engine_bike":
			return _loop(80.0, 5, 0.8)
		"rotor":
			return _loop(12.0, 8, 0.5)
		"jet":
			return _loop(97.0, 8, 0.4)
	return PackedFloat32Array()


## Shot parameters from a weapon definition: more damage gives a deeper, louder, longer report, and pellets lengthen it.
static func shot_params(def: Dictionary) -> Dictionary:
	var dmg := float(def["damage"])
	var pellets := int(def["pellets"])
	return {
		"tone": clampf(260.0 - dmg * 2.5, 70.0, 220.0),
		"gain": clampf(0.35 + dmg / 150.0, 0.35, 0.95),
		"dur": clampf(0.18 + dmg / 300.0 + (0.1 if pellets > 1 else 0.0), 0.15, 0.6),
		"decay": clampf(30.0 - dmg / 5.0, 8.0, 30.0),
		"seed": int(dmg) * 7 + pellets,
	}


static func shot_samples(p: Dictionary) -> PackedFloat32Array:
	return _shot(SeededRng.new(int(p["seed"])), p["dur"], p["gain"], p["tone"], p["decay"])


## The background loop: MUSIC_SECONDS of soft chords. Its length is whole chords, so it repeats without a click.
static func music_loop() -> PackedFloat32Array:
	var n := int(MUSIC_SECONDS * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var seg := n / CHORDS.size()
	for i in n:
		var c := mini(i / seg, CHORDS.size() - 1)
		var into := i - c * seg
		var win := sin(PI * float(into) / float(seg))
		var t := float(i) / RATE
		var v := sin(TAU * BASS[c] * t) * 0.18
		for f in CHORDS[c]:
			v += sin(TAU * f * t) * 0.12
		out[i] = clampf(v * win * 0.8, -1.0, 1.0)
	return out


## Converts float samples to signed 16-bit little-endian PCM bytes, mono.
static func to_pcm16(s: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	return bytes


static func _shot(rng: SeededRng, dur: float, gain: float, tone_hz: float, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var crack := (rng.next_float() * 2.0 - 1.0) * exp(-t * 180.0)
		var body := sin(TAU * tone_hz * t) * exp(-t * decay)
		var tail := (rng.next_float() * 2.0 - 1.0) * exp(-t * 40.0) * 0.25
		out[i] = clampf((crack * 0.8 + body * 0.7 + tail) * gain, -1.0, 1.0)
	return out


static func _thump(rng: SeededRng, dur: float, tone_hz: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := sin(TAU * tone_hz * t) * exp(-t * 30.0) * 0.9 + (rng.next_float() * 2.0 - 1.0) * exp(-t * 60.0) * 0.3
		out[i] = clampf(v, -1.0, 1.0)
	return out


static func _click(rng: SeededRng, dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	for i in out.size():
		var t := float(i) / RATE
		out[i] = clampf((rng.next_float() * 2.0 - 1.0) * exp(-t * 200.0) * 0.8, -1.0, 1.0)
	return out


## Two clicks: the magazine out, then back in.
static func _reload(rng: SeededRng) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.25 * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		if t < 0.03:
			v += (rng.next_float() * 2.0 - 1.0) * exp(-t * 200.0) * 0.8
		elif t >= 0.12 and t < 0.15:
			v += (rng.next_float() * 2.0 - 1.0) * exp(-(t - 0.12) * 200.0) * 0.8
		out[i] = clampf(v, -1.0, 1.0)
	return out


## Plays each tone in turn, each one fading out.
static func _chime(dur: float, freqs: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	var segment := dur / freqs.size()
	for i in out.size():
		var t := float(i) / RATE
		var idx := mini(int(t / segment), freqs.size() - 1)
		var local := t - idx * segment
		var f: float = freqs[idx]
		out[i] = sin(TAU * f * t) * exp(-local * 10.0) * 0.5
	return out


## Glass: three bright tones that ring and fade, over a short splinter of noise.
static func _tinkle(rng: SeededRng, dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for f in [2400.0, 3100.0, 3900.0]:
			v += sin(TAU * f * t) * exp(-t * 18.0)
		v = v * 0.25 + (rng.next_float() * 2.0 - 1.0) * exp(-t * 120.0) * 0.3
		out[i] = clampf(v, -1.0, 1.0)
	return out


static func _impact(rng: SeededRng) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.15 * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := sin(TAU * 160.0 * t) * exp(-t * 40.0) * 0.7 + (rng.next_float() * 2.0 - 1.0) * exp(-t * 90.0) * 0.6
		out[i] = clampf(v, -1.0, 1.0)
	return out


## Explosion or collapse: a long low rumble with a noisy front.
static func _boom(rng: SeededRng) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(1.4 * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := (rng.next_float() * 2.0 - 1.0) * exp(-t * 3.5) * 0.8 + sin(TAU * 55.0 * t) * exp(-t * 2.5) * 0.9
		out[i] = clampf(v, -1.0, 1.0)
	return out


static func _step(rng: SeededRng) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.1 * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := (rng.next_float() * 2.0 - 1.0) * exp(-t * 80.0) * 0.35 + sin(TAU * 90.0 * t) * exp(-t * 60.0) * 0.3
		out[i] = clampf(v, -1.0, 1.0)
	return out


static func _horn() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.7 * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var env := minf(1.0, t * 40.0) * (1.0 if t < 0.6 else exp(-(t - 0.6) * 30.0))
		out[i] = clampf((sin(TAU * 415.0 * t) + sin(TAU * 523.0 * t)) * 0.25 * env, -1.0, 1.0)
	return out


static func _door(rng: SeededRng) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.08 * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := sin(TAU * 400.0 * t) * exp(-t * 60.0) * 0.5 + (rng.next_float() * 2.0 - 1.0) * exp(-t * 120.0) * 0.4
		out[i] = clampf(v, -1.0, 1.0)
	return out


## One second of harmonics of base_hz. Whole-number frequencies make the loop repeat exactly.
static func _loop(base_hz: float, harmonics: int, slope: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(RATE)
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for k in range(1, harmonics + 1):
			v += sin(TAU * base_hz * k * t) / pow(float(k), slope)
		out[i] = clampf(v * 0.6, -1.0, 1.0)
	return out
