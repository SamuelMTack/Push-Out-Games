extends Node
## Cozy Acoustic Pottery Studio BGM, Tactile Wet-Clay Wheel Swish & Kiln SFX Autoload.

const SR := 22050
var master_volume: float = 0.85
var muted: bool = false

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _bgm_player: AudioStreamPlayer
var _wheel_player: AudioStreamPlayer
var _sculpt_intensity: float = 0.0


func _ready() -> void:
	for _i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_sfx()

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.stream = _make_studio_bgm()
	_bgm_player.volume_db = -14.0
	add_child(_bgm_player)
	_bgm_player.play()

	# Continuous soft wet-clay spinning wheel loop whose volume & pitch respond to sculpting!
	_wheel_player = AudioStreamPlayer.new()
	_wheel_player.bus = "Master"
	_wheel_player.stream = _make_wheel_hum()
	_wheel_player.volume_db = -80.0
	add_child(_wheel_player)
	_wheel_player.play()


func set_sculpt_feedback(active: bool, wheel_running: bool) -> void:
	var target: float = 1.0 if active else (0.18 if wheel_running else 0.0)
	_sculpt_intensity = lerpf(_sculpt_intensity, target, 0.22)
	if muted or _sculpt_intensity <= 0.01:
		_wheel_player.volume_db = -80.0
	else:
		_wheel_player.volume_db = linear_to_db(clampf(_sculpt_intensity * master_volume * 0.28, 0.001, 0.5))
		_wheel_player.pitch_scale = lerpf(0.86, 1.18, _sculpt_intensity)


func play(sfx_id: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if muted or master_volume <= 0.01:
		return
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = clampf(pitch, 0.55, 1.85)
	p.volume_db = linear_to_db(clampf(master_volume * vol * 0.65, 0.001, 1.0))
	p.play()


func set_muted(m: bool) -> void:
	muted = m
	if _bgm_player != null:
		_bgm_player.volume_db = -80.0 if m else -14.0
	if m and _wheel_player != null:
		_wheel_player.volume_db = -80.0


func _pack(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n: int = buf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(tanh(buf[i]) * 31000.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _make_wheel_hum() -> AudioStreamWAV:
	var dur: float = 2.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var wn: float = randf_range(-1.0, 1.0)
		lp = lp * 0.90 + wn * 0.10
		lp2 = lp2 * 0.97 + wn * 0.03
		var motor: float = sin(TAU * 68.0 * t) * 0.16 + sin(TAU * 136.0 * t) * 0.08
		var wet_rub: float = (lp - lp2) * (1.2 + 0.35 * sin(TAU * 3.0 * t))
		buf[i] = (motor + wet_rub) * 0.65
	return _pack(buf, true)


func _make_kiln_fire() -> AudioStreamWAV:
	var dur: float = 2.2
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		var env: float = sin(PI * u)
		var wn: float = randf_range(-1.0, 1.0)
		lp = lp * 0.91 + wn * 0.09
		var crackle: float = (wn * 0.75) if randf() < 0.008 else 0.0
		var rumble: float = sin(TAU * 58.0 * t) * 0.25 + lp * 1.15
		buf[i] = (rumble + crackle) * env * 0.85
	return _pack(buf)


func _make_chime(notes: Array, step_dur: float, decay: float) -> AudioStreamWAV:
	var dur: float = float(notes.size()) * step_dur + decay
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for k in range(notes.size()):
		var f0: float = float(notes[k])
		var i0: int = int(float(k) * step_dur * float(SR))
		for i in range(i0, n):
			var lt: float = float(i - i0) / float(SR)
			var env: float = minf(1.0, lt / 0.006) * exp(-lt / decay)
			var s: float = (sin(TAU * f0 * lt) + 0.24 * sin(TAU * f0 * 2.0 * lt) + 0.08 * sin(TAU * f0 * 3.0 * lt)) * env
			buf[i] += s * 0.42
	return _pack(buf)


func _make_clay_thump() -> AudioStreamWAV:
	var dur: float = 0.26
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		lp = lp * 0.82 + randf_range(-1.0, 1.0) * 0.18
		var th: float = sin(TAU * (125.0 * exp(-t * 10.0) + 48.0) * t) * exp(-t * 16.0)
		buf[i] = (th * 0.9 + lp * exp(-t * 18.0) * 0.45) * 0.85
	return _pack(buf)


func _make_studio_bgm() -> AudioStreamWAV:
	## Meditative sunlit Mediterranean/Japanese pottery workshop acoustic harp & kalimba loop (10s)
	var dur: float = 10.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var mel := [
		392.00, 440.00, 523.25, 659.25, 587.33, 523.25, 440.00, 392.00,
		329.63, 392.00, 440.00, 523.25, 587.33, 523.25, 440.00, 329.63,
		349.23, 440.00, 523.25, 659.25,
	]
	var bass := [130.81, 130.81, 110.00, 110.00, 87.31, 87.31, 98.00, 98.00, 130.81, 98.00]
	for i in range(n):
		var t: float = float(i) / float(SR)
		var m_idx: int = int(t * 2.0) % mel.size()
		var mt: float = fmod(t, 0.5)
		var f_m: float = float(mel[m_idx])
		var harp: float = (sin(TAU * f_m * mt) + 0.25 * sin(TAU * f_m * 2.0 * mt)) * minf(1.0, mt / 0.01) * exp(-mt * 3.8) * 0.24

		var b_idx: int = int(t) % bass.size()
		var bt: float = fmod(t, 1.0)
		var f_b: float = float(bass[b_idx])
		var pad: float = sin(TAU * f_b * t) * 0.14 * (0.7 + 0.3 * sin(PI * bt))

		var warmth: float = sin(TAU * 261.63 * t) * 0.05 + sin(TAU * 329.63 * t) * 0.04
		buf[i] = (harp + pad + warmth) * 0.78
	return _pack(buf, true)


func _build_sfx() -> void:
	_streams["clay_drop"] = _make_clay_thump()
	_streams["kiln_fire"] = _make_kiln_fire()
	_streams["kiln_done"] = _make_chime([523.25, 659.25, 783.99, 1046.5], 0.08, 0.48)
	_streams["paint_dab"] = _make_chime([740.0, 880.0], 0.02, 0.07)
	_streams["ui_click"] = _make_chime([587.33, 783.99], 0.025, 0.09)
	_streams["coins"] = _make_chime([783.99, 1046.5, 1318.5, 1567.98], 0.055, 0.36)
	_streams["buy"] = _make_chime([523.25, 783.99, 1046.5], 0.05, 0.26)
