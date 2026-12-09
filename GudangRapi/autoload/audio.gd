extends Node
## Musik latar dan efek suara. Bus "Music" dan "SFX" dibuat di sini supaya volumenya bisa diatur terpisah.

const SFX_NAMES: PackedStringArray = ["step", "push", "goal", "ungoal", "bump", "undo", "click", "win", "hint"]
const POOL := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music := AudioStreamPlayer.new()
var _music_bus := 0
var _sfx_bus := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _ensure_bus("Music")
	_sfx_bus = _ensure_bus("SFX")
	for n in SFX_NAMES:
		_streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	var m: AudioStreamOggVorbis = load("res://assets/music/santai.ogg")
	m.loop = true
	_music.stream = m
	_music.bus = "Music"
	add_child(_music)
	Settings.changed.connect(apply_volumes)
	apply_volumes()


func _ensure_bus(bus_name: String) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		return idx
	AudioServer.add_bus()
	idx = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
	return idx


func apply_volumes() -> void:
	_set_bus(_music_bus, Settings.music_volume)
	_set_bus(_sfx_bus, Settings.sfx_volume)
	if Settings.music_volume > 0.0 and not _music.playing:
		_music.play()
	elif Settings.music_volume <= 0.0 and _music.playing:
		_music.stop()


func _set_bus(idx: int, v: float) -> void:
	AudioServer.set_bus_mute(idx, v <= 0.001)
	# Kurva kuadrat supaya slider terasa merata di telinga.
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v * v, 0.0001)))


## Putar efek. `vary` memberi sedikit variasi nada supaya langkah beruntun tidak monoton.
func play(sfx_name: String, vary := 0.0, pitch := 1.0) -> void:
	if Settings.sfx_volume <= 0.0 or not _streams.has(sfx_name):
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = _streams[sfx_name]
	p.pitch_scale = pitch * (1.0 + randf_range(-vary, vary))
	p.play()


## Turunkan musik sementara (misalnya saat iklan tampil).
func duck(on: bool) -> void:
	_music.stream_paused = on
