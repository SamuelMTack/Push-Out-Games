extends Node
## Upbeat Cajun Bayou Banjo-Bounce BGM & Punchy Croc Chomp/Splash SFX Autoload for "Croc Snap".

const SR := 22050
var master_volume: float = 0.85
var muted: bool = false

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _bgm_player: AudioStreamPlayer


func _ready() -> void:
	for _i in range(14):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_sfx()

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.stream = _make_bayou_bgm()
	_bgm_player.volume_db = -14.5
	add_child(_bgm_player)
	_bgm_player.play()


func play(sfx_id: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if muted or master_volume <= 0.01:
		return
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = clampf(pitch, 0.55, 1.95)
	p.volume_db = linear_to_db(clampf(master_volume * vol * 0.68, 0.001, 1.0))
	p.play()


func set_muted(m: bool) -> void:
	muted = m
	if _bgm_player != null:
		_bgm_player.volume_db = -80.0 if m else -14.5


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


func _make_chomp() -> AudioStreamWAV:
	## Iconic punchy cartoon crocodile JAW SNAP!
	var dur: float = 0.16
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var clack: float = (sin(TAU * 420.0 * t) * 0.6 + sin(TAU * 1120.0 * t) * 0.4 + randf_range(-0.9, 0.9)) * exp(-t * 42.0)
		var bass: float = sin(TAU * (160.0 * exp(-t * 14.0) + 55.0) * t) * exp(-t * 18.0) * 0.9
		buf[i] = (clack + bass) * 0.92
	return _pack(buf)


func _make_jump(f0: float, f1: float, dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		var freq: float = lerpf(f0, f1, u)
		buf[i] = (sin(TAU * freq * t) + 0.25 * sin(TAU * freq * 2.0 * t)) * sin(PI * u) * 0.72
	return _pack(buf)


func _make_splash(heavy: bool = false) -> AudioStreamWAV:
	var dur: float = 0.42 if heavy else 0.28
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		lp = lp * (0.82 if heavy else 0.70) + randf_range(-1.0, 1.0) * (0.18 if heavy else 0.30)
		var thud: float = sin(TAU * (110.0 * exp(-t * 9.0) + 42.0) * t) * exp(-t * 10.0) * (1.1 if heavy else 0.4)
		buf[i] = (lp * 1.15 + thud) * exp(-t * (4.5 / dur)) * 0.88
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
			var env: float = minf(1.0, lt / 0.005) * exp(-lt / decay)
			var s: float = (sin(TAU * f0 * lt) + 0.30 * sin(TAU * f0 * 2.0 * lt)) * env
			buf[i] += s * 0.42
	return _pack(buf)


func _make_bayou_bgm() -> AudioStreamWAV:
	## Bouncy joyful Cajun Bayou Banjo + Upright Jug-Bass platformer groove (8s seamless!)
	var dur: float = 8.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	# Cheerful G-major Bayou banjo riff (16th/8th bounce)
	var banjo := [
		392.00, 493.88, 587.33, 659.25, 587.33, 493.88, 440.00, 392.00,
		523.25, 659.25, 783.99, 659.25, 587.33, 493.88, 440.00, 493.88,
		392.00, 493.88, 587.33, 783.99, 659.25, 587.33, 493.88, 440.00,
		587.33, 659.25, 783.99, 659.25, 587.33, 493.88, 392.00, 392.00,
	]
	var jug_bass := [98.00, 146.83, 98.00, 146.83, 130.81, 196.00, 146.83, 196.00,
					 98.00, 146.83, 98.00, 146.83, 146.83, 196.00, 98.00, 146.83]
	for i in range(n):
		var t: float = float(i) / float(SR)
		var b_i: int = int(t * 4.0) % banjo.size()
		var bt: float = fmod(t, 0.25)
		var fb: float = float(banjo[b_i])
		var twang: float = (sin(TAU * fb * bt) + 0.45 * sin(TAU * fb * 2.0 * bt) + 0.25 * sin(TAU * fb * 3.0 * bt)) * minf(1.0, bt / 0.004) * exp(-bt * 11.0) * 0.24

		var j_i: int = int(t * 2.0) % jug_bass.size()
		var jt: float = fmod(t, 0.5)
		var fj: float = float(jug_bass[j_i])
		var bass_s: float = sin(TAU * fj * jt) * exp(-jt * 4.5) * 0.28

		# Soft washboard offbeat rhythm!
		var wt: float = fmod(t + 0.25, 0.5)
		var wash: float = randf_range(-1.0, 1.0) * exp(-wt * 48.0) * 0.07
		buf[i] = (twang + bass_s + wash) * 0.82
	return _pack(buf, true)


func _build_sfx() -> void:
	_streams["chomp"] = _make_chomp()
	_streams["jump"] = _make_jump(240.0, 560.0, 0.16)
	_streams["tail_jump"] = _make_jump(320.0, 740.0, 0.18)
	_streams["spring"] = _make_jump(210.0, 880.0, 0.26)
	_streams["dash"] = _make_jump(520.0, 260.0, 0.18)
	_streams["splash"] = _make_splash(false)
	_streams["pound"] = _make_splash(true)
	_streams["shrimp"] = _make_chime([659.25, 987.77], 0.035, 0.16)
	_streams["king_prawn"] = _make_chime([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.055, 0.36)
	_streams["crate_smash"] = _make_splash(true)
	_streams["enemy_bonk"] = _make_chomp()
	_streams["hurt"] = _make_jump(320.0, 110.0, 0.28)
	_streams["boil_victory"] = _make_chime([392.0, 493.88, 587.33, 783.99, 987.77, 1174.66], 0.07, 0.52)
	_streams["ui_click"] = _make_chime([587.33, 880.0], 0.025, 0.09)
