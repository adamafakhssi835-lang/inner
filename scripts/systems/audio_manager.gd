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


## Bus layout (Phase 2.5.5). The project had a single Master bus, so ambience,
## interface and handling sounds could not be mixed or attenuated separately and
## nothing stopped a stack of one-shots from clipping. Built in code rather than
## as a .tres so it is testable in CI and cannot drift from the mixer.
const BUS_AMBIENT := &"Ambient"
const BUS_SFX := &"SFX"
const BUS_UI := &"UI"
const BUS_VOICE := &"Voice"


func _ensure_buses() -> void:
	var wanted := [BUS_AMBIENT, BUS_SFX, BUS_UI, BUS_VOICE]
	for bus_name in wanted:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")
	# A limiter on Master: several one-shots can land in the same frame (door +
	# footsteps + capture) and nothing should ever clip the output.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.ceiling_db = -0.5
		limiter.threshold_db = -3.0
		limiter.soft_clip_db = 2.0
		AudioServer.add_bus_effect(0, limiter)
	# Indoor reverberation lives on the ambience bus only: rooms get a short,
	# damped tail; interface sounds stay dry so they stay legible.
	var amb_idx := AudioServer.get_bus_index(BUS_AMBIENT)
	if amb_idx != -1 and AudioServer.get_bus_effect_count(amb_idx) == 0:
		var rev := AudioEffectReverb.new()
		rev.room_size = 0.55
		rev.damping = 0.55
		rev.spread = 0.7
		rev.wet = 0.12
		rev.dry = 1.0
		rev.predelay_msec = 28.0
		AudioServer.add_bus_effect(amb_idx, rev)
	_refresh_bus_volumes()


func _refresh_bus_volumes() -> void:
	var amb := AudioServer.get_bus_index(BUS_AMBIENT)
	if amb != -1:
		AudioServer.set_bus_volume_db(amb, linear_to_db(maxf(ambience_volume, 0.001)))
		AudioServer.set_bus_mute(amb, ambience_volume <= 0.001)
	var sfx := AudioServer.get_bus_index(BUS_SFX)
	if sfx != -1:
		AudioServer.set_bus_volume_db(sfx, linear_to_db(maxf(sfx_volume, 0.001)))
		AudioServer.set_bus_mute(sfx, sfx_volume <= 0.001)
	var ui := AudioServer.get_bus_index(BUS_UI)
	if ui != -1:
		AudioServer.set_bus_volume_db(ui, linear_to_db(maxf(sfx_volume * 0.85, 0.001)))
	var voice := AudioServer.get_bus_index(BUS_VOICE)
	if voice != -1:
		# Recordings are the evidence itself: they follow the ambience slider but
		# never drop below it, so a quiet room never makes a recording inaudible.
		AudioServer.set_bus_volume_db(voice, linear_to_db(maxf(maxf(ambience_volume, sfx_volume) * 1.0, 0.001)))


## The bus a given sample belongs on, by name.
func bus_for(file_name: String) -> StringName:
	var n := file_name.to_lower()
	if n.begins_with("ui_"):
		return BUS_UI
	if n.begins_with("rec_") or n.begins_with("voice_"):
		return BUS_VOICE
	if n.begins_with("ambience") or n.begins_with("wind"):
		return BUS_AMBIENT
	return BUS_SFX


func _ready() -> void:
	_ensure_buses()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_pool.append(p)
	for i in 3:
		var sp := AudioStreamPlayer.new()
		add_child(sp)
		_step_players.append(sp)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = BUS_AMBIENT
	_ambience.volume_db = _ambience_base_db
	add_child(_ambience)
	_wind = AudioStreamPlayer.new()
	_wind.bus = BUS_AMBIENT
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
	_refresh_bus_volumes()
	if _ambience != null:
		_ambience.volume_db = _ambience_base_db + linear_to_db(maxf(ambience_volume, 0.001))
	if not _bed_players.is_empty():
		var bed_db := BED_DB + linear_to_db(maxf(ambience_volume, 0.001))
		if _bed_players[_bed_active].playing and _bed_players[_bed_active].volume_db > -79.0:
			_bed_players[_bed_active].volume_db = bed_db
	if _wind != null:
		_wind.volume_db = _wind_base_db + linear_to_db(maxf(ambience_volume, 0.001))


func play(file_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _load_stream(file_name)
	if s == null:
		return
	var p := _get_player()
	p.stream = s
	p.bus = bus_for(file_name)
	p.volume_db = volume_db + linear_to_db(maxf(sfx_volume, 0.001))
	p.pitch_scale = pitch
	p.play()


func play_step() -> void:
	if _step_streams.is_empty():
		return
	var p := _step_players[_step_index % _step_players.size()]
	_step_index += 1
	p.stream = _step_streams[randi() % _step_streams.size()]
	p.bus = BUS_SFX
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



# =============================================================================
# Room identities, rare events, and quiet (Phase 2.5.5)
# =============================================================================

## Each room gets its own acoustic identity: how loud the wind is outside, how
## long the tail is, and where the room tone sits. The house stays one house —
## same wind, same tone bed — but the halls answer differently.
const ROOM_PROFILES := {
	"entrance": {"wind_db": -22.0, "tone_db": -20.0, "wet": 0.10, "room_size": 0.42},
	"hall": {"wind_db": -20.0, "tone_db": -18.0, "wet": 0.17, "room_size": 0.72},
	"study": {"wind_db": -25.0, "tone_db": -21.0, "wet": 0.08, "room_size": 0.34},
	"family": {"wind_db": -23.0, "tone_db": -19.0, "wet": 0.12, "room_size": 0.50},
	"room17": {"wind_db": -27.0, "tone_db": -22.0, "wet": 0.21, "room_size": 0.80},
}

var _room: String = "entrance"
var _event_timer: float = 34.0
var _event_gap: float = 34.0
var _hush_time: float = 0.0
var _ambient_event_count: int = 0


func current_room() -> String:
	return _room


## Area ids in GameState are not the profile keys: the hall is "main_hall" and
## the family room is "family_room". Normalise once instead of duplicating keys.
const ROOM_ALIASES := {"main_hall": "hall", "family_room": "family", "hidden_passage": "room17", "room_17": "room17"}


func set_room(area: String) -> void:
	if ROOM_ALIASES.has(area):
		area = str(ROOM_ALIASES[area])
	if not ROOM_PROFILES.has(area):
		return
	if area == _room and _ambience != null and _ambience.playing:
		return
	_room = area
	_apply_room_bed(_room, 1.4)
	var prof: Dictionary = ROOM_PROFILES[area]
	_wind_base_db = float(prof["wind_db"])
	_ambience_base_db = float(prof["tone_db"])
	if _wind != null:
		_wind.volume_db = _wind_base_db + linear_to_db(maxf(ambience_volume, 0.001))
	if _ambience != null:
		_ambience.volume_db = _ambience_base_db + linear_to_db(maxf(ambience_volume, 0.001))
	# Short crossfade of the tail when the player crosses a threshold, so the
	# room changes character without a click.
	var amb_idx := AudioServer.get_bus_index(BUS_AMBIENT)
	if amb_idx != -1 and AudioServer.get_bus_effect_count(amb_idx) > 0:
		var rev := AudioServer.get_bus_effect(amb_idx, 0) as AudioEffectReverb
		if rev != null:
			var tw := create_tween()
			tw.tween_property(rev, "wet", float(prof["wet"]), 1.2)
			tw.parallel().tween_property(rev, "room_size", float(prof["room_size"]), 1.2)


## Rare, unattributed events. Long gaps, one voice at a time, quiet: a creak in
## the structure, a settle, a distant knock. They exist to make the house feel
## occupied by something other than the player — not to threaten him.
func ambient_event(force: bool = false) -> String:
	if not force and _event_timer > 0.0:
		return ""
	_ambient_event_count += 1
	# Only ever one unattributed sound in flight, and never over a menu.
	if _ambient_voice != null and _ambient_voice.playing:
		return ""
	var choices := ["latch.wav", "knock.wav", "clock_tick.wav"]
	var pick: String = choices[randi() % choices.size()]
	if _ambient_voice == null:
		_ambient_voice = AudioStreamPlayer.new()
		_ambient_voice.bus = BUS_AMBIENT
		add_child(_ambient_voice)
	_ambient_voice.stream = _load_stream(pick)
	_ambient_voice.volume_db = -27.0 + randf() * 3.0
	_ambient_voice.pitch_scale = 0.86 + randf() * 0.10
	_ambient_voice.play()
	_event_gap = 42.0 + randf() * 34.0
	_event_timer = _event_gap
	return pick


var _ambient_voice: AudioStreamPlayer


## The room going quiet: the wind sinks away for a few seconds and comes back.
## Used sparingly; it is the cheapest way to make a player distrust the silence.
func hush(seconds: float = 6.0) -> void:
	if _wind == null:
		return
	_hush_time = seconds
	var target := _wind_base_db - 7.0
	var tw := create_tween()
	tw.tween_property(_wind, "volume_db", target + linear_to_db(maxf(ambience_volume, 0.001)), 1.6)
	tw.tween_interval(seconds)
	tw.tween_property(_wind, "volume_db", _wind_base_db + linear_to_db(maxf(ambience_volume, 0.001)), 2.6)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if not is_instance_valid(_ambience) or not _ambience.playing:
		return
	_event_timer = maxf(0.0, _event_timer - delta)
	if _event_timer <= 0.0:
		ambient_event()


func stop_all() -> void:
	for c in get_children():
		var p := c as AudioStreamPlayer
		if p != null:
			p.stop()


# =============================================================================
# Per-room ambience beds (Phase 2.5.6 audio)
# =============================================================================
#
# One recording per room, not one recording for the house. The entrance keeps the
# exterior wind already in the project; the four interior rooms get the processed
# beds described in docs/AUDIO_REPORT.md. Two players exist so a room change is a
# crossfade, never a gap and never two beds at once: the outgoing player is
# stopped at the end of the fade.

const ROOM_BEDS := {
	"entrance": "",
	"hall": "ambience/main_hall.ogg",
	"study": "ambience/photo_study.ogg",
	"family": "ambience/family_room.ogg",
	"room17": "ambience/room17.ogg",
}

## A bed sits at the room's own tone level, but never so loud that it fights an
## interaction. -24 dBFS RMS is the measured level of the processed files.
const BED_DB := -19.0

var _bed_players: Array[AudioStreamPlayer] = []
var _bed_active: int = 0
var _bed_room: String = ""
var _bed_tween: Tween


func _ensure_bed_players() -> void:
	if not _bed_players.is_empty():
		return
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_AMBIENT
		p.volume_db = -80.0
		add_child(p)
		_bed_players.append(p)


func bed_file_for(room_id: String) -> String:
	return String(ROOM_BEDS.get(room_id, ""))


func _apply_room_bed(room_id: String, fade: float = 1.4) -> void:
	_ensure_bed_players()
	var wanted := bed_file_for(room_id)
	if room_id == _bed_room and (wanted == "" or _bed_players[_bed_active].playing):
		return
	_bed_room = room_id
	var old := _bed_players[_bed_active]
	_bed_active = 1 - _bed_active
	var fresh := _bed_players[_bed_active]
	# Kill any fade still running so two tweens can never fight over one player.
	if _bed_tween != null and _bed_tween.is_valid():
		_bed_tween.kill()
	_bed_tween = create_tween()
	_bed_tween.set_parallel(true)
	if old.playing:
		_bed_tween.tween_property(old, "volume_db", -80.0, fade)
	if wanted == "":
		fresh.stop()
		return
	var stream := _load_stream(wanted)
	if stream == null:
		# A missing bed must never break a room transition.
		fresh.stop()
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	fresh.stream = stream
	fresh.volume_db = -80.0
	fresh.play()
	_bed_tween.tween_property(fresh, "volume_db", BED_DB + linear_to_db(maxf(ambience_volume, 0.001)), fade)
	_bed_tween.chain().tween_callback(old.stop)


func active_bed_playing() -> bool:
	if _bed_players.is_empty():
		return false
	return _bed_players[_bed_active].playing


## Runtime evidence helper used by the end-to-end suite. It reports what the
## engine is actually doing, not what the code intends: whether the active bed
## player is running and how far into the stream it has advanced.
func bed_debug_state() -> Dictionary:
	_ensure_bed_players()
	var p := _bed_players[_bed_active]
	return {
		"room": _bed_room,
		"file": bed_file_for(_bed_room),
		"playing": p.playing,
		"position": p.get_playback_position(),
		"db": p.volume_db,
		"has_stream": p.stream != null,
	}
