extends Node
class_name Sfx
## Plays SoundBank effects, loops and music. One-shot effects are synthesised once and kept. Each weapon's shot is
## synthesised the first time it fires. Music starts only from a tap (see start_music), because browsers block audio before one.

const POOL_SIZE := 8

var _streams: Dictionary = {}
var _loops: Dictionary = {}
var _shots: Dictionary = {}
var _players: Array = []
var _next: int = 0
var _music: AudioStreamPlayer = null


func _ready() -> void:
	for kind in SoundBank.KINDS:
		_streams[kind] = _make_stream(SoundBank.samples(kind))
	for kind in SoundBank.LOOP_KINDS:
		var wav := _make_stream(SoundBank.samples(kind))
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = wav.data.size() / 2
		_loops[kind] = wav
	# Make sure the output bus is audible and that every player sends to it.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false)
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.volume_db = -3.0
		player.bus = "Master"
		add_child(player)
		_players.append(player)


func play(kind: String) -> void:
	if _streams.has(kind):
		_play_stream(_streams[kind])


## Plays the shot for one weapon. The sound is made from the weapon's definition on first use.
func play_shot(weapon_id: String, def: Dictionary) -> void:
	if not _shots.has(weapon_id):
		_shots[weapon_id] = _make_stream(SoundBank.shot_samples(SoundBank.shot_params(def)))
	_play_stream(_shots[weapon_id])


## A looping player for an engine or rotor. The caller adds it to the tree and starts or stops it.
func make_loop(kind: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _loops.get(kind)
	p.volume_db = -10.0
	return p


## Starts the looping background music. Safe to call again; it only starts once.
func start_music() -> void:
	if _music != null:
		return
	var s := SoundBank.music_loop()
	var wav := _make_stream(s)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = s.size()
	_music = AudioStreamPlayer.new()
	_music.stream = wav
	_music.volume_db = -12.0
	add_child(_music)
	_music.play()


func _make_stream(s: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SoundBank.RATE
	wav.stereo = false
	wav.data = SoundBank.to_pcm16(s)
	return wav


func _play_stream(stream: AudioStreamWAV) -> void:
	if _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = stream
	player.play()
