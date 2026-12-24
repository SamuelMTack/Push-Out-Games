extends Node
## Seamless Dual-Deck Crossfading Zen Music Manager for Karesansui 3D Zen Garden.
## Plays warm stereo seamless-looping Japanese sanctuary soundscapes:
##   - Kyoto Sanctuary (Silk Koto, Shakuhachi Bamboo Flute & Singing Bowls)
##   - Moonlit Singing Bowls & Gentle Temple Rain
##   - Deep Zen Stillness (Meditative Sanctuary Drone, Bronze Bowls & Wind Chimes)

const TRACKS := [
	{"id": "auto", "label": "Dynamic Courtyard Ambience", "path": ""},
	{"id": "koto", "label": "Kyoto Sanctuary (Koto & Flute)", "path": "res://assets/music/koto_breeze.wav"},
	{"id": "rain", "label": "Moonlit Singing Bowls & Rain", "path": "res://assets/music/temple_rain.wav"},
	{"id": "stillness", "label": "Deep Zen Stillness (Meditation)", "path": "res://assets/music/zen_stillness.wav"},
]

const CROSSFADE_SEC := 2.4

var _deck_a: AudioStreamPlayer
var _deck_b: AudioStreamPlayer
var _deck_a_id: String = ""
var _deck_b_id: String = ""
var _active_is_a: bool = true
var _current_id: String = ""
var _fade_t: float = 1.0
var _eval_pending: bool = false
var _streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_deck_a = AudioStreamPlayer.new()
	_deck_a.bus = &"Master"
	add_child(_deck_a)
	_deck_b = AudioStreamPlayer.new()
	_deck_b.bus = &"Master"
	add_child(_deck_b)

	for t in TRACKS:
		var path: String = String(t["path"])
		if path.is_empty():
			continue
		var st: AudioStream = _load_looping_wav(path)
		if st != null:
			_streams[String(t["id"])] = st

	GameSettings.settings_changed.connect(_on_settings_changed)
	_schedule_evaluate()


func _load_looping_wav(path: String) -> AudioStream:
	## Loads raw 16-bit PCM WAV directly when present (always picks up fresh tracks immediately!),
	## falling back cleanly to Godot's imported Resource loader in exported builds.
	if FileAccess.file_exists(path):
		var wav_direct: AudioStreamWAV = _parse_pcm16_wav(path)
		if wav_direct != null:
			return wav_direct
	var res: Resource = load(path)
	if res is AudioStreamWAV:
		var wav: AudioStreamWAV = (res as AudioStreamWAV).duplicate()
		var total_frames: int = maxi(1, int(round(wav.get_length() * float(wav.mix_rate))))
		if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD or wav.loop_end <= 0:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = total_frames
		return wav
	elif res is AudioStream:
		return res
	return null


func _parse_pcm16_wav(path: String) -> AudioStreamWAV:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var raw: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	if raw.size() < 44:
		return null
	if raw.slice(0, 4).get_string_from_ascii() != "RIFF" or raw.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null

	var channels: int = 1
	var sample_rate: int = 32000
	var bits_per_sample: int = 16
	var audio_format: int = 1
	var pcm_data := PackedByteArray()

	var pos: int = 12
	while pos + 8 <= raw.size():
		var chunk_id: String = raw.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_sz: int = raw.decode_u32(pos + 4)
		var body_start: int = pos + 8
		if body_start + chunk_sz > raw.size():
			break
		if chunk_id == "fmt " and chunk_sz >= 16:
			audio_format = raw.decode_u16(body_start)
			channels = raw.decode_u16(body_start + 2)
			sample_rate = raw.decode_u32(body_start + 4)
			bits_per_sample = raw.decode_u16(body_start + 14)
		elif chunk_id == "data":
			pcm_data = raw.slice(body_start, body_start + chunk_sz)
		pos = body_start + chunk_sz + (chunk_sz & 1)

	if audio_format != 1 or bits_per_sample != 16 or pcm_data.is_empty():
		return null
	var bytes_per_frame: int = maxi(2, channels * 2)
	var total_frames: int = int(floor(float(pcm_data.size()) / float(bytes_per_frame)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = (channels >= 2)
	wav.data = pcm_data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_frames
	return wav


func _exit_tree() -> void:
	if GameSettings.settings_changed.is_connected(_on_settings_changed):
		GameSettings.settings_changed.disconnect(_on_settings_changed)


func _on_settings_changed() -> void:
	_schedule_evaluate()
	_sync_volumes()


func _schedule_evaluate() -> void:
	if _eval_pending:
		return
	_eval_pending = true
	call_deferred("_evaluate")


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _fade_t < 1.0:
		_fade_t = minf(1.0, _fade_t + delta / CROSSFADE_SEC)
		_apply_volumes()
		if _fade_t >= 1.0:
			var old_deck: AudioStreamPlayer = _deck_b if _active_is_a else _deck_a
			if old_deck.playing:
				old_deck.stop()


func _evaluate() -> void:
	_eval_pending = false
	if DisplayServer.get_name() == "headless":
		return
	var desired: String = _pick_track()
	if desired == _current_id:
		_sync_volumes()
		return
	_crossfade_to(desired)


func _pick_track() -> String:
	var mode: String = GameSettings.music_mode
	if mode != "auto" and _streams.has(mode):
		return mode
	if _streams.has(GameSettings.desired_music_track):
		return GameSettings.desired_music_track
	return "koto"


func _crossfade_to(track_id: String) -> void:
	if not _streams.has(track_id):
		return
	var prev_id: String = _current_id
	_current_id = track_id

	var other_deck: AudioStreamPlayer = _deck_b if _active_is_a else _deck_a
	var other_id: String = _deck_b_id if _active_is_a else _deck_a_id
	if other_deck.playing and other_id == track_id:
		_active_is_a = not _active_is_a
		_fade_t = clampf(1.0 - _fade_t, 0.0, 1.0)
		_apply_volumes()
		return

	_active_is_a = not _active_is_a
	var next_deck: AudioStreamPlayer = _deck_a if _active_is_a else _deck_b
	if _active_is_a:
		_deck_a_id = track_id
	else:
		_deck_b_id = track_id

	next_deck.stream = _streams[track_id]
	_fade_t = 0.0 if not prev_id.is_empty() else 0.25
	if GameSettings.music_enabled and GameSettings.music_volume > 0.005:
		next_deck.play()
	_apply_volumes()


func _sync_volumes() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cur_deck: AudioStreamPlayer = _deck_a if _active_is_a else _deck_b
	if not GameSettings.music_enabled or GameSettings.music_volume <= 0.005:
		_deck_a.volume_db = -80.0
		_deck_b.volume_db = -80.0
		return
	if not cur_deck.playing and cur_deck.stream != null:
		cur_deck.play()
	_apply_volumes()


func _apply_volumes() -> void:
	var base: float = GameSettings.music_volume * 0.62 if GameSettings.music_enabled else 0.0
	var active_d: AudioStreamPlayer = _deck_a if _active_is_a else _deck_b
	var old_d: AudioStreamPlayer = _deck_b if _active_is_a else _deck_a
	var v_in: float = base * sin(_fade_t * PI * 0.5)
	var v_out: float = base * cos(_fade_t * PI * 0.5)
	active_d.volume_db = -80.0 if v_in <= 0.004 else linear_to_db(clampf(v_in, 0.004, 1.0))
	old_d.volume_db = -80.0 if (v_out <= 0.004 or not old_d.playing) else linear_to_db(clampf(v_out, 0.004, 1.0))
