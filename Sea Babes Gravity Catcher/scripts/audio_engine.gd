extends Node
## Procedural Isekai Ocean BGM & Sparkling Aquatic SFX Autoload for Sea Babes Gravity Catcher.

const SR := 22050
var master_volume: float = 0.85
var muted: bool = false

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _bgm_player: AudioStreamPlayer


func _ready() -> void:
	for _i in range(12):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_sfx()

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.stream = _make_ocean_bgm()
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
	p.volume_db = linear_to_db(clampf(master_volume * vol * 0.65, 0.001, 1.0))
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


func _make_splash(dur: float, deep: bool = false) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var wn: float = randf_range(-1.0, 1.0)
		lp = lp * (0.86 if deep else 0.72) + wn * (0.14 if deep else 0.28)
		var bloop: float = sin(TAU * (240.0 + t * 520.0) * t) * exp(-t * 14.0) * 0.55
		var env: float = minf(1.0, t / 0.015) * exp(-t * (4.5 / dur))
		buf[i] = (lp * 1.1 + bloop) * env * 0.85
	return _pack(buf)


func _make_chime(notes: Array, step_dur: float, decay: float) -> AudioStreamWAV:
	var dur: float = float(notes.size()) * step_dur + decay
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for k in range(notes.size()):
		var f0: float = float(notes[k])
		var t_start: float = float(k) * step_dur
		var i0: int = int(t_start * float(SR))
		for i in range(i0, n):
			var lt: float = float(i - i0) / float(SR)
			var env: float = minf(1.0, lt / 0.006) * exp(-lt / decay)
			var s: float = (sin(TAU * f0 * lt) + 0.35 * sin(TAU * f0 * 2.0 * lt) + 0.12 * sin(TAU * f0 * 3.0 * lt)) * env
			buf[i] += s * 0.42
	return _pack(buf)


func _make_hit() -> AudioStreamWAV:
	var dur: float = 0.34
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		lp = lp * 0.76 + randf_range(-1.0, 1.0) * 0.24
		var boing: float = sin(TAU * (210.0 * exp(-t * 6.0) + 65.0) * t) * exp(-t * 8.5)
		var zap: float = sin(TAU * (480.0 + 180.0 * sin(t * 75.0)) * t) * exp(-t * 12.0) * 0.35
		buf[i] = (boing * 0.9 + zap + lp * exp(-t * 10.0) * 0.5) * 0.85
	return _pack(buf)


func _make_whoosh() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		lp = lp * 0.82 + randf_range(-1.0, 1.0) * 0.18
		var sweep: float = sin(TAU * lerpf(280.0, 920.0, u) * t) * 0.28
		buf[i] = (lp * 0.9 + sweep) * sin(PI * u) * 0.78
	return _pack(buf)


func _make_ocean_bgm() -> AudioStreamWAV:
	## Bright, breezy tropical-fantasy Isekai Ocean loop (8 seconds, seamless 16-beat marimba + harp + waves)
	var dur: float = 8.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	# Pentatonic major anime adventure melody (C5, D5, E5, G5, A5, C6)
	var mel := [
		523.25, 659.25, 783.99, 659.25, 880.00, 783.99, 659.25, 587.33,
		523.25, 587.33, 659.25, 783.99, 1046.5, 880.00, 783.99, 659.25,
	]
	var bass := [130.81, 130.81, 164.81, 164.81, 174.61, 174.61, 196.00, 196.00]
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var step: int = int(t * 2.0) % mel.size()
		var lt: float = fmod(t, 0.5)
		var f_m: float = float(mel[step])
		var m_env: float = minf(1.0, lt / 0.008) * exp(-lt * 5.2)
		var marimba: float = (sin(TAU * f_m * lt) + 0.22 * sin(TAU * f_m * 2.0 * lt)) * m_env * 0.28

		var b_step: int = int(t) % bass.size()
		var bt: float = fmod(t, 1.0)
		var f_b: float = float(bass[b_step])
		var bass_s: float = sin(TAU * f_b * bt) * exp(-bt * 2.4) * 0.24

		# Gentle sparkling ocean pad + soft wave surf
		lp = lp * 0.96 + randf_range(-1.0, 1.0) * 0.04
		var wave: float = lp * (0.45 + 0.35 * sin(TAU * t / dur)) * 0.36
		var shimmer: float = sin(TAU * 392.0 * t) * 0.06 + sin(TAU * 523.25 * t) * 0.05
		buf[i] = (marimba + bass_s + wave + shimmer) * 0.72
	return _pack(buf, true)


func _build_sfx() -> void:
	_streams["splash"] = _make_splash(0.45, false)
	_streams["deep_splash"] = _make_splash(0.65, true)
	_streams["boost_ring"] = _make_chime([523.25, 659.25, 783.99, 1046.5], 0.045, 0.24)
	_streams["jet_whoosh"] = _make_whoosh()
	_streams["pearl"] = _make_chime([880.0, 1318.5], 0.04, 0.18)
	_streams["graze"] = _make_chime([783.99, 1174.66], 0.035, 0.14)
	_streams["heal"] = _make_chime([523.25, 659.25, 783.99], 0.06, 0.24)
	_streams["hit"] = _make_hit()
	_streams["warn"] = _make_chime([740.0, 740.0], 0.11, 0.08)
	_streams["ui_click"] = _make_chime([659.25, 987.77], 0.03, 0.11)
	_streams["catch_fanfare"] = _make_chime([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.075, 0.55)
	_streams["miss_fail"] = _make_chime([392.0, 349.23, 311.13, 261.63], 0.12, 0.32)
