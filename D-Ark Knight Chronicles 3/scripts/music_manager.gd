extends Node
## Adaptive Dual-Deck Crossfading Soundtrack Manager for D-Ark Knight Chronicles 3.
## Dynamically crossfades between Sanctuary, Guild Hearth, Vanguard Battle, and Boss themes
## (or locks to a player-selected track in Settings) with format-safe seamless WAV looping.

const TRACKS := [
	{"id": "auto", "label": "Dynamic Adaptive Soundtrack", "path": ""},
	{"id": "sanctuary", "label": "Citadel Sanctuary (Menu / Idle)", "path": "res://assets/music/citadel_sanctuary.wav"},
	{"id": "guild", "label": "Guild Hearth (Gathering & Craft)", "path": "res://assets/music/guild_hearth.wav"},
	{"id": "battle", "label": "Vanguard Battle (Realms)", "path": "res://assets/music/vanguard_battle.wav"},
	{"id": "boss", "label": "D-Ark Sanctum (Bosses & Dungeons)", "path": "res://assets/music/dark_sanctum_boss.wav"},
]

const CROSSFADE_SEC := 1.15

var _deck_a: AudioStreamPlayer
var _deck_b: AudioStreamPlayer
var _deck_a_track: String = ""
var _deck_b_track: String = ""
var _active_is_a: bool = true
var _current_track_id: String = ""
var _fade_t: float = 1.0
var _eval_pending: bool = false
var _streams: Dictionary = {}


func _ready() -> void:
	_deck_a = AudioStreamPlayer.new()
	_deck_a.bus = &"Master"
	_deck_a.finished.connect(func() -> void: _loop_deck(_deck_a))
	add_child(_deck_a)

	_deck_b = AudioStreamPlayer.new()
	_deck_b.bus = &"Master"
	_deck_b.finished.connect(func() -> void: _loop_deck(_deck_b))
	add_child(_deck_b)

	for t in TRACKS:
		var path: String = String(t["path"])
		if path.is_empty():
			continue
		var res: Resource = load(path)
		if res is AudioStreamWAV:
			var wav: AudioStreamWAV = (res as AudioStreamWAV).duplicate()
			# Use get_length() * mix_rate so loop_end is exact for ALL formats
			# (8-bit PCM, 16-bit PCM, IMA-ADPCM, and Godot 4.4+ QOA compression).
			var total_frames: int = maxi(1, int(round(wav.get_length() * float(wav.mix_rate))))
			if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD or wav.loop_end <= 0:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = total_frames
			_streams[String(t["id"])] = wav
		elif res is AudioStream:
			_streams[String(t["id"])] = res

	GameState.state_changed.connect(_schedule_evaluate)
	GameState.settings_changed.connect(_sync_volumes)
	_schedule_evaluate()


func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_schedule_evaluate):
		GameState.state_changed.disconnect(_schedule_evaluate)
	if GameState.settings_changed.is_connected(_sync_volumes):
		GameState.settings_changed.disconnect(_sync_volumes)


func _schedule_evaluate() -> void:
	if _eval_pending:
		return
	_eval_pending = true
	call_deferred("_evaluate_track")


func _loop_deck(deck: AudioStreamPlayer) -> void:
	if deck == null or deck.stream == null or not GameState.music_enabled:
		return
	# Safety fallback only for non-natively-looping streams
	if deck.stream is AudioStreamWAV and (deck.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED:
		return
	var is_cur: bool = (deck == _deck_a and _active_is_a) or (deck == _deck_b and not _active_is_a)
	if is_cur and GameState.music_volume > 0.005:
		deck.play()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _fade_t < 1.0:
		_fade_t = minf(1.0, _fade_t + delta / CROSSFADE_SEC)
		_apply_deck_volumes()
		if _fade_t >= 1.0:
			var old_deck: AudioStreamPlayer = _deck_b if _active_is_a else _deck_a
			if old_deck.playing:
				old_deck.stop()


func refresh_music() -> void:
	_schedule_evaluate()
	_sync_volumes()


func _evaluate_track() -> void:
	_eval_pending = false
	if DisplayServer.get_name() == "headless":
		return
	var desired: String = _pick_desired_track_id()
	if desired == _current_track_id:
		_sync_volumes()
		return
	_crossfade_to(desired)


func _pick_desired_track_id() -> String:
	var mode: String = GameState.music_mode
	if mode != "auto" and _streams.has(mode):
		return mode
	if not GameState.is_in_game_world:
		return "sanctuary"
	if GameState.in_combat:
		if GameState.in_dungeon or GameState.combat_zone_id == "dark_sanctum":
			return "boss"
		return "battle"
	if not GameState.active_skill_id.is_empty():
		return "guild"
	return "sanctuary"


func _crossfade_to(track_id: String) -> void:
	if not _streams.has(track_id):
		return
	var prev_id: String = _current_track_id
	_current_track_id = track_id

	# If the fading-out deck is already playing this exact track, reverse the crossfade
	# seamlessly instead of restarting the song from 0:00!
	var other_deck: AudioStreamPlayer = _deck_b if _active_is_a else _deck_a
	var other_track: String = _deck_b_track if _active_is_a else _deck_a_track
	if other_deck.playing and other_track == track_id:
		_active_is_a = not _active_is_a
		_fade_t = clampf(1.0 - _fade_t, 0.0, 1.0)
		_apply_deck_volumes()
		return

	_active_is_a = not _active_is_a
	var next_deck: AudioStreamPlayer = _deck_a if _active_is_a else _deck_b
	if _active_is_a:
		_deck_a_track = track_id
	else:
		_deck_b_track = track_id

	next_deck.stream = _streams[track_id]
	# First track fades in smoothly; subsequent tracks crossfade from old deck
	_fade_t = 0.0 if not prev_id.is_empty() else 0.15
	if GameState.music_enabled and GameState.music_volume > 0.005:
		next_deck.play()
	_apply_deck_volumes()


func _sync_volumes() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cur_deck: AudioStreamPlayer = _deck_a if _active_is_a else _deck_b
	if not GameState.music_enabled or GameState.music_volume <= 0.005:
		_deck_a.volume_db = -80.0
		_deck_b.volume_db = -80.0
		return
	if not cur_deck.playing and cur_deck.stream != null:
		cur_deck.play()
	_apply_deck_volumes()


func _apply_deck_volumes() -> void:
	var base_vol: float = GameState.music_volume * 0.65 if GameState.music_enabled else 0.0
	var active_deck: AudioStreamPlayer = _deck_a if _active_is_a else _deck_b
	var old_deck: AudioStreamPlayer = _deck_b if _active_is_a else _deck_a

	# Equal-power crossfade curves prevent volume dips between tracks
	var v_in: float = base_vol * sin(_fade_t * PI * 0.5)
	var v_out: float = base_vol * cos(_fade_t * PI * 0.5)
	active_deck.volume_db = -80.0 if v_in <= 0.004 else linear_to_db(clampf(v_in, 0.004, 1.0))
	old_deck.volume_db = -80.0 if (v_out <= 0.004 or not old_deck.playing) else linear_to_db(clampf(v_out, 0.004, 1.0))
