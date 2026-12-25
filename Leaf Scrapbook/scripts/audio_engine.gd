extends Node
## Cozy Acoustic Autumn-Breeze Guitar/Kalimba BGM + Soft Wind Gust, Leaf Catch,
## Parchment Press & Book Page-Flip SFX Autoload for "Leaf Scrapbook".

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
	_bgm_player.stream = _make_breeze_bgm()
	_bgm_player.volume_db = -14.0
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
	p.pitch_scale = clampf(pitch, 0.55, 1.9)
	p.volume_db = linear_to_db(clampf(master_volume * vol * 0.65, 0.001, 1.0))
	p.play()


func set_muted(m: bool) -> void:
	muted = m
	if _bgm_player != null:
		_bgm_player.volume_db = -80.0 if m else -14.0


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
			var s: float = (sin(TAU * f0 * lt) + 0.24 * sin(TAU * f0 * 2.0 * lt)) * env
			buf[i] += s * 0.42
	return _pack(buf)


func _make_wind_gust() -> AudioStreamWAV:
	var dur: float = 1.15
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		var wn: float = randf_range(-1.0, 1.0)
		lp = lp * 0.88 + wn * 0.12
		lp2 = lp2 * 0.96 + wn * 0.04
		var env: float = sin(PI * u) * (0.7 + 0.3 * sin(u * PI * 3.0))
		var whistle: float = sin(TAU * lerpf(320.0, 560.0, sin(PI * u)) * t) * 0.12
		buf[i] = ((lp - lp2 * 0.5) * 1.35 + whistle) * env * 0.78
	return _pack(buf)


func _make_page_flip() -> AudioStreamWAV:
	var dur: float = 0.24
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		lp = lp * 0.62 + randf_range(-1.0, 1.0) * 0.38
		var env: float = sin(PI * u) * exp(-u * 1.4)
		buf[i] = lp * env * 0.62
	return _pack(buf)


func _make_wax_press() -> AudioStreamWAV:
	var dur: float = 0.32
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		lp = lp * 0.78 + randf_range(-1.0, 1.0) * 0.22
		var thump: float = sin(TAU * (135.0 * exp(-t * 12.0) + 52.0) * t) * exp(-t * 16.0)
		var rustle: float = lp * exp(-t * 10.0) * 0.45
		var seal_bell: float = sin(TAU * 659.25 * maxf(0.0, t - 0.08)) * exp(-maxf(0.0, t - 0.08) * 10.0) * (0.35 if t >= 0.08 else 0.0)
		buf[i] = (thump * 0.8 + rustle + seal_bell) * 0.85
	return _pack(buf)


func _make_breeze_bgm() -> AudioStreamWAV:
	## Serene, nostalgic acoustic guitar / warm kalimba pastoral loop (10s seamless)
	var dur: float = 10.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [
		329.63, 392.00, 493.88, 523.25, 493.88, 392.00, 440.00, 392.00,
		293.66, 392.00, 440.00, 523.25, 587.33, 523.25, 440.00, 392.00,
		329.63, 440.00, 523.25, 659.25,
	]
	var bass := [130.81, 130.81, 110.00, 110.00, 87.31, 87.31, 98.00, 98.00, 130.81, 98.00]
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var m_idx: int = int(t * 2.0) % notes.size()
		var mt: float = fmod(t, 0.5)
		var fm: float = float(notes[m_idx])
		var pluck: float = (sin(TAU * fm * mt) + 0.28 * sin(TAU * fm * 2.0 * mt) + 0.08 * sin(TAU * fm * 3.0 * mt)) * minf(1.0, mt / 0.008) * exp(-mt * 4.4) * 0.24

		var b_idx: int = int(t) % bass.size()
		var bt: float = fmod(t, 1.0)
		var bs: float = sin(TAU * float(bass[b_idx]) * bt) * exp(-bt * 2.2) * 0.20

		lp = lp * 0.965 + randf_range(-1.0, 1.0) * 0.035
		var soft_breeze: float = lp * (0.28 + 0.22 * sin(TAU * t / dur)) * 0.34
		buf[i] = (pluck + bs + soft_breeze) * 0.80
	return _pack(buf, true)


func _build_sfx() -> void:
	_streams["wind_gust"] = _make_wind_gust()
	_streams["page_flip"] = _make_page_flip()
	_streams["wax_press"] = _make_wax_press()
	_streams["leaf_catch"] = _make_chime([523.25, 659.25, 783.99], 0.035, 0.20)
	_streams["rare_catch"] = _make_chime([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.055, 0.45)
	_streams["ui_click"] = _make_chime([587.33, 880.0], 0.025, 0.09)
