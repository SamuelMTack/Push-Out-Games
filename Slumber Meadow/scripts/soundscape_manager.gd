extends Node
## 5-Channel Seamless Looping Sleep Soundscape Mixer Autoload.
## Independently blends Attic Rain, Ocean Surf, Hearth & Crickets, Felt-Piano Lullaby,
## and 2.5Hz Delta Sleep Drone with smooth volume ramping and Sleep-Timer auto fade-out.

const TRACKS := [
	{"id": "rain", "label": "Attic Rain", "path": "res://assets/audio/rain_attic.wav", "gain": 0.85},
	{"id": "ocean", "label": "Ocean Breath Surf", "path": "res://assets/audio/ocean_surf.wav", "gain": 0.90},
	{"id": "hearth", "label": "Warm Hearth & Meadow", "path": "res://assets/audio/hearth_meadow.wav", "gain": 0.88},
	{"id": "lullaby", "label": "Felt Piano Lullaby", "path": "res://assets/audio/lullaby_felt.wav", "gain": 0.80},
	{"id": "delta", "label": "Delta Sleep Drone (2.5Hz)", "path": "res://assets/audio/delta_drone.wav", "gain": 0.42},
]

var _players: Dictionary = {}
var _cur_lin: Dictionary = {}
var _sleep_fade_mult: float = 1.0   # Driven smoothly to 0.0 by the Sleep Timer
var _startup_fade: float = 0.0      # Gentle 2.4s fade-in on launch so sound never startles


func _ready() -> void:
	for tr in TRACKS:
		var tid: String = String(tr["id"])
		var path: String = String(tr["path"])
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -80.0
		add_child(p)
		if ResourceLoader.exists(path):
			var st: AudioStream = load(path)
			if st is AudioStreamWAV:
				var wav: AudioStreamWAV = (st as AudioStreamWAV).duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
				p.stream = wav
			else:
				p.stream = st
			p.play()
		_players[tid] = p
		_cur_lin[tid] = 0.0


func set_sleep_timer_fade(mult: float) -> void:
	_sleep_fade_mult = clampf(mult, 0.0, 1.0)


func apply_preset_mix(preset_name: String) -> void:
	match preset_name:
		"rainy_attic":
			GameSettings.channel_volumes = {"rain": 0.78, "ocean": 0.12, "hearth": 0.35, "lullaby": 0.48, "delta": 0.10}
		"ocean_drift":
			GameSettings.channel_volumes = {"rain": 0.18, "ocean": 0.82, "hearth": 0.0, "lullaby": 0.36, "delta": 0.24}
		"deep_delta":
			GameSettings.channel_volumes = {"rain": 0.35, "ocean": 0.45, "hearth": 0.15, "lullaby": 0.22, "delta": 0.58}
		"music_box":
			GameSettings.channel_volumes = {"rain": 0.25, "ocean": 0.10, "hearth": 0.20, "lullaby": 0.82, "delta": 0.08}
		"silent_night":
			GameSettings.channel_volumes = {"rain": 0.0, "ocean": 0.0, "hearth": 0.0, "lullaby": 0.0, "delta": 0.0}
	GameSettings.settings_changed.emit()
	GameSettings.save_settings()


func _process(delta: float) -> void:
	_startup_fade = minf(1.0, _startup_fade + delta * 0.42)
	var env_mult: float = GameSettings.master_volume * _sleep_fade_mult * _startup_fade

	for tr in TRACKS:
		var tid: String = String(tr["id"])
		var p: AudioStreamPlayer = _players.get(tid, null)
		if p == null or p.stream == null:
			continue
		var target_lin: float = GameSettings.get_channel_volume(tid) * float(tr["gain"]) * env_mult
		var cur: float = float(_cur_lin.get(tid, 0.0))
		cur = lerpf(cur, target_lin, minf(1.0, delta * 3.5))
		_cur_lin[tid] = cur
		if cur <= 0.001:
			p.volume_db = -80.0
		else:
			p.volume_db = linear_to_db(cur)
		# Self-heal seamless playback if stream ever halts
		if not p.playing and cur > 0.002:
			p.play()
