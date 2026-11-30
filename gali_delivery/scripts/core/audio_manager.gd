extends Node
## AudioManager (autoload "Audio") - sound effects and a looping tune.
## Settings (sfx on/off, music on/off, volume) are stored through SaveSystem.

const SFX := ["tap", "go", "deliver", "honk", "win", "fail", "star"]

var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # menus still click while paused
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	for n in SFX:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	if ResourceLoader.exists("res://assets/audio/music.wav"):
		var m = load("res://assets/audio/music.wav")
		if m is AudioStreamWAV:
			m.loop_mode = AudioStreamWAV.LOOP_FORWARD
			m.loop_begin = 0
			m.loop_end = int(m.data.size() / 2)    # 16-bit mono -> 2 bytes per sample
		_music.stream = m
	apply_settings()

func volume_db() -> float:
	var v: float = clampf(float(Save.data.get("volume", 0.8)), 0.0, 1.0)
	return linear_to_db(maxf(v, 0.0001))

func apply_settings() -> void:
	_music.volume_db = volume_db() - 8.0
	if bool(Save.data.get("music", true)):
		if _music.stream != null and not _music.playing:
			_music.play()
	else:
		_music.stop()

func play(name: String) -> void:
	if not bool(Save.data.get("sfx", true)):
		return
	var s = _streams.get(name, null)
	if s == null:
		return
	var p := _sfx_players[_next]
	_next = (_next + 1) % _sfx_players.size()
	p.stream = s
	p.volume_db = volume_db()
	p.play()
