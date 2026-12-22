extends Node
class_name Sfx
## Plays SoundBank effects through a small pool of players. Streams are synthesised once in _ready.
## Browsers start audio only after a tap, and every effect here follows a press, so that holds.

const POOL_SIZE := 8

var _streams: Dictionary = {}
var _players: Array = []
var _next: int = 0


func _ready() -> void:
	for kind in SoundBank.KINDS:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = SoundBank.RATE
		wav.stereo = false
		wav.data = SoundBank.to_pcm16(SoundBank.samples(kind))
		_streams[kind] = wav
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.volume_db = -3.0
		add_child(player)
		_players.append(player)


func play(kind: String) -> void:
	if not _streams.has(kind):
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = _streams[kind]
	player.play()
