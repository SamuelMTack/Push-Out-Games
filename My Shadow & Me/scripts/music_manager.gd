extends Node
## Seamless Nostalgic Shadow Waltz Background Music Autoload.

const TRACK_PATH := "res://assets/audio/shadow_waltz.wav"
var _player: AudioStreamPlayer
var _cur_lin: float = 0.0
var _nap_duck: float = 1.0
var music_vol: float = 0.52
var muted: bool = false


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	_player.volume_db = -80.0
	add_child(_player)
	if ResourceLoader.exists(TRACK_PATH):
		var st: AudioStream = load(TRACK_PATH)
		if st is AudioStreamWAV:
			var wav: AudioStreamWAV = (st as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
			_player.stream = wav
		else:
			_player.stream = st
		_player.play()


func set_napping(napping: bool) -> void:
	_nap_duck = 0.48 if napping else 1.0


func _process(delta: float) -> void:
	var target: float = 0.0 if muted else (music_vol * SfxPlayer.master_vol * _nap_duck)
	_cur_lin = lerpf(_cur_lin, target, minf(1.0, delta * 2.5))
	if _cur_lin <= 0.001:
		_player.volume_db = -80.0
	else:
		_player.volume_db = linear_to_db(_cur_lin)
	if _player.stream != null and not _player.playing and _cur_lin > 0.002:
		_player.play()
