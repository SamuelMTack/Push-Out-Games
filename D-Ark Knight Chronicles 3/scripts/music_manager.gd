extends Node
## Adaptive Dual-Deck Crossfading Soundtrack Manager for D-Ark Knight Chronicles 3.
## Dynamically crossfades between Sanctuary, Guild Hearth, Vanguard Battle, and Boss themes
## (or locks to a player-selected track in Settings) with seamless WAV looping.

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
var _active_is_a: bool = true
var _current_track_id: String = ""
var _fade_t: float = 1.0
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
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bpf: int = (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav.stereo else 1)
			wav.loop_end = int(floor(float(wav.data.size()) / float(maxi(1, bpf))))
			_streams[String(t["id"])] = wav
		elif res is AudioStream:
			_streams[String(t["id"])] = res

	GameState.state_changed.connect(_evaluate_track)
	GameState.settings_changed.connect(_sync_volumes)
	call_deferred("_evaluate_track")


func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_evaluate_track):
		GameState.state_changed.disconnect(_evaluate_track)
	if GameState.settings_changed.is_connected(_sync_volumes):
		GameState.settings_changed.disconnect(_sync_volumes)


func _loop_deck(deck: AudioStreamPlayer) -> void:
	if deck != null and deck.stream != null and GameState.music_enabled:
		var is_cur: bool = (deck == _deck_a and _active_is_a) or (deck == _deck_b and not _active_is_a)
		if is_cur:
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
	_evaluate_track()
	_sync_volumes()


func _evaluate_track() -> void:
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
	_current_track_id = track_id
	_active_is_a = not _active_is_a
	var next_deck: AudioStreamPlayer = _deck_a if _active_is_a else _deck_b
	next_deck.stream = _streams[track_id]
	_fade_t = 0.0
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

	var v_in: float = base_vol * _fade_t
	var v_out: float = base_vol * (1.0 - _fade_t)
	active_deck.volume_db = -80.0 if v_in <= 0.004 else linear_to_db(clampf(v_in, 0.004, 1.0))
	old_deck.volume_db = -80.0 if v_out <= 0.004 else linear_to_db(clampf(v_out, 0.004, 1.0))
