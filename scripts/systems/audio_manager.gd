extends Node
## Autoload: lightweight audio router. All sounds are original, synthesized WAVs
## under assets/audio. Missing files fail silently so gameplay never breaks.

const AUDIO_DIR := "res://assets/audio/"

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _ambience: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _step_players: Array[AudioStreamPlayer] = []
var _step_index: int = 0
var _step_streams: Array[AudioStream] = []
var _ambience_base_db: float = -14.0
var _wind_base_db: float = -17.0
var master_volume: float = 1.0
var ambience_volume: float = 1.0
var sfx_volume: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_pool.append(p)
	for i in 3:
		var sp := AudioStreamPlayer.new()
		add_child(sp)
		_step_players.append(sp)
	_ambience = AudioStreamPlayer.new()
	_ambience.volume_db = _ambience_base_db
	add_child(_ambience)
	_wind = AudioStreamPlayer.new()
	_wind.volume_db = _wind_base_db
	add_child(_wind)
	# Apply persisted volume settings (Settings load happens before the first scene).
	var st := GameSettings.load_settings()
	set_volumes(float(st.get("ambience_volume", GameSettings.DEFAULT_AMBIENCE_VOLUME)), float(st.get("sfx_volume", GameSettings.DEFAULT_SFX_VOLUME)))
	for i in 4:
		var s := _load_stream("step_wood_%d.wav" % (i + 1))
		if s != null:
			_step_streams.append(s)


func _load_stream(file_name: String) -> AudioStream:
	if _streams.has(file_name):
		return _streams[file_name]
	var path := AUDIO_DIR + file_name
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: missing audio file %s" % path)
		_streams[file_name] = null
		return null
	var s: AudioStream = load(path) as AudioStream
	_streams[file_name] = s
	return s


func _get_player() -> AudioStreamPlayer:
	for i in _pool.size():
		var p := _pool[(_pool_index + i) % _pool.size()]
		if not p.playing:
			_pool_index = (_pool_index + i + 1) % _pool.size()
			return p
	var p2 := _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	return p2


## Sets linear ambience / SFX volumes (from the settings screen).
func set_volumes(p_ambience: float, p_sfx: float) -> void:
	ambience_volume = clampf(p_ambience, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	if _ambience != null:
		_ambience.volume_db = _ambience_base_db + linear_to_db(maxf(ambience_volume, 0.001))
	if _wind != null:
		_wind.volume_db = _wind_base_db + linear_to_db(maxf(ambience_volume, 0.001))


func play(file_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _load_stream(file_name)
	if s == null:
		return
	var p := _get_player()
	p.stream = s
	p.volume_db = volume_db + linear_to_db(maxf(sfx_volume, 0.001))
	p.pitch_scale = pitch
	p.play()


func play_step() -> void:
	if _step_streams.is_empty():
		return
	var p := _step_players[_step_index % _step_players.size()]
	_step_index += 1
	p.stream = _step_streams[randi() % _step_streams.size()]
	p.volume_db = -9.0 + randf() * 2.0 + linear_to_db(maxf(sfx_volume, 0.001))
	p.pitch_scale = 0.94 + randf() * 0.12
	p.play()


func start_ambience() -> void:
	var a := _load_stream("ambience_room.wav")
	if a != null and not _ambience.playing:
		if a is AudioStreamWAV:
			(a as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(a as AudioStreamWAV).loop_end = int((a as AudioStreamWAV).get_length() * (a as AudioStreamWAV).mix_rate)
		_ambience.stream = a
		_ambience.play()
	var w := _load_stream("wind_outside.wav")
	if w != null and not _wind.playing:
		if w is AudioStreamWAV:
			(w as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(w as AudioStreamWAV).loop_end = int((w as AudioStreamWAV).get_length() * (w as AudioStreamWAV).mix_rate)
		_wind.stream = w
		_wind.play()


## Sets the base wind level in dB (before the ambience volume multiplier).
func set_wind_level(volume_db: float) -> void:
	_wind_base_db = volume_db
	if _wind != null:
		_wind.volume_db = _wind_base_db + linear_to_db(maxf(ambience_volume, 0.001))


func stop_ambience() -> void:
	_ambience.stop()
	_wind.stop()
