extends Node
## Global Music & SFX Manager for Evil Survivor using bundled OST and SFX assets.

const MENU_TRACK := "res://Assets/Music/JRPG OST (Rev 2)/01 - Opening.ogg"
const VICTORY_TRACK := "res://Assets/Music/JRPG OST (Rev 2)/17 - Victory.ogg"
const GAME_OVER_TRACK := "res://Assets/Music/JRPG OST (Rev 2)/20 - Game Over.ogg"

const LEVEL_TRACKS := [
	"res://Assets/Music/battleThemeA.mp3",
	"res://Assets/Music/JRPG OST (Rev 2)/06 - Rebels Be.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/13 - Danger.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/14 - Barbarian King.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/15 - Dungeon.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/10 - The Empire.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/12 - Timeworn Pagoda.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/16 - Enter the Emperor.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/03 - HWV 56 - Why do the nations so furiously rage together.ogg",
	"res://Assets/Music/JRPG OST (Rev 2)/25 - Finale.ogg",
]

const SFX_PATHS := {
	"ui_click": "res://Assets/Sound FX/GUI_Sound_Effects_by_Lokif/GUI_Sound_Effects_by_Lokif/click.wav",
	"ui_confirm": "res://Assets/Sound FX/GUI_Sound_Effects_by_Lokif/GUI_Sound_Effects_by_Lokif/positive.wav",
	"ui_cancel": "res://Assets/Sound FX/GUI_Sound_Effects_by_Lokif/GUI_Sound_Effects_by_Lokif/negative.wav",
	"hit": "res://Assets/Sound FX/The Essential Retro/The Essential Retro/General Sounds/Simple Damage Sounds/sfx_damage_hit1.wav",
	"player_hurt": "res://Assets/Sound FX/The Essential Retro/The Essential Retro/General Sounds/Simple Damage Sounds/sfx_damage_hit4.wav",
	"explosion": "res://Assets/Sound FX/The Essential Retro/The Essential Retro/Explosions/Short/sfx_exp_short_hard1.wav",
	"coin": "res://Assets/Sound FX/The Essential Retro/The Essential Retro/General Sounds/Coins/sfx_coin_cluster1.wav",
	"xp": "res://Assets/Sound FX/The Essential Retro/The Essential Retro/General Sounds/Coins/sfx_coin_cluster3.wav",
	"powerup": "res://Assets/Sound FX/The Essential Retro/The Essential Retro/General Sounds/Positive Sounds/sfx_sounds_powerup1.wav",
	"level_up": "res://Assets/Sound FX/The Essential Retro/The Essential Retro/General Sounds/Fanfares/sfx_sounds_fanfare1.wav",
}

const SFX_COOLDOWNS := {
	"hit": 0.06,
	"xp": 0.05,
	"coin": 0.06,
	"player_hurt": 0.15,
	"explosion": 0.10,
}

const SFX_POOL_SIZE := 10

var _music_player: AudioStreamPlayer
var _current_track: String = ""
var _loop_music: bool = true
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _sfx_cache: Dictionary = {}
var _last_play_msec: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_players.append(p)

	if has_node("/root/DisplaySettings"):
		var ds := get_node("/root/DisplaySettings")
		ds.audio_changed.connect(_sync_volumes)
	_sync_volumes()


func _sync_volumes() -> void:
	var mus_vol: float = 0.65
	var sfx_vol: float = 0.85
	if has_node("/root/DisplaySettings"):
		var ds := get_node("/root/DisplaySettings")
		mus_vol = ds.music_volume
		sfx_vol = ds.sfx_volume
		ds.apply_volume_to_player(_music_player, mus_vol * 0.75)
		for p in _sfx_players:
			ds.apply_volume_to_player(p, sfx_vol)
	else:
		_music_player.volume_db = linear_to_db(maxf(mus_vol * 0.75, 0.005))
		for p in _sfx_players:
			p.volume_db = linear_to_db(maxf(sfx_vol, 0.005))


func _on_music_finished() -> void:
	if _loop_music and _music_player != null and _music_player.stream != null:
		_music_player.play()


func play_music(path: String, loop: bool = true) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if path == _current_track and _music_player.playing:
		_loop_music = loop
		return
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	_current_track = path
	_loop_music = loop
	_music_player.stream = stream
	_sync_volumes()
	_music_player.play()


func play_menu_music() -> void:
	play_music(MENU_TRACK, true)


func play_level_music(level: int) -> void:
	var idx := clampi(level - 1, 0, LEVEL_TRACKS.size() - 1)
	play_music(LEVEL_TRACKS[idx], true)


func play_victory_music() -> void:
	play_music(VICTORY_TRACK, false)


func play_game_over_music() -> void:
	play_music(GAME_OVER_TRACK, false)


func play_sfx(id: String, pitch_jitter: float = 0.06, volume_scale: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not SFX_PATHS.has(id):
		return

	var now := Time.get_ticks_msec()
	var cooldown_sec: float = float(SFX_COOLDOWNS.get(id, 0.0))
	if cooldown_sec > 0.0:
		var prev: int = int(_last_play_msec.get(id, -10000))
		if float(now - prev) / 1000.0 < cooldown_sec:
			return
	_last_play_msec[id] = now

	var stream: AudioStream = _sfx_cache.get(id, null)
	if stream == null:
		var path: String = SFX_PATHS[id]
		if not ResourceLoader.exists(path):
			return
		stream = load(path)
		if stream == null:
			return
		_sfx_cache[id] = stream

	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)

	var base_sfx: float = 0.85
	if has_node("/root/DisplaySettings"):
		var ds := get_node("/root/DisplaySettings")
		base_sfx = ds.sfx_volume
		ds.apply_volume_to_player(p, clampf(base_sfx * volume_scale, 0.0, 1.0))
	else:
		var eff := clampf(base_sfx * volume_scale, 0.0, 1.0)
		p.volume_db = -80.0 if eff <= 0.005 else linear_to_db(eff)
	p.play()
