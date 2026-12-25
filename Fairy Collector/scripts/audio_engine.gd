extends Node
## Ethereal Music-Box & Celesta Enchanted Forest BGM + Glass Bottle & Fairy Chime SFX Autoload.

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
	_bgm_player.stream = _make_fairy_bgm()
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


func _make_chime(notes: Array, step_dur: float, decay: float, sparkle: float = 0.28) -> AudioStreamWAV:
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
			var s: float = (sin(TAU * f0 * lt) + sparkle * sin(TAU * f0 * 2.0 * lt) + 0.14 * sin(TAU * f0 * 3.0 * lt)) * env
			buf[i] += s * 0.42
	return _pack(buf)


func _make_cork_pop() -> AudioStreamWAV:
	var dur: float = 0.24
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var pop: float = sin(TAU * (320.0 + t * 980.0) * t) * exp(-t * 26.0)
		var ring: float = sin(TAU * 1760.0 * t) * exp(-t * 14.0) * 0.28
		buf[i] = (pop * 0.9 + ring) * 0.88
	return _pack(buf)


func _make_glass_clink() -> AudioStreamWAV:
	var dur: float = 0.28
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var env: float = minf(1.0, t / 0.002) * exp(-t * 18.0)
		var g: float = sin(TAU * 1980.0 * t) * 0.55 + sin(TAU * 3140.0 * t) * 0.35 + sin(TAU * 4620.0 * t) * 0.20
		buf[i] = g * env * 0.78
	return _pack(buf)


func _make_scoop_whoosh() -> AudioStreamWAV:
	var dur: float = 0.26
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		lp = lp * 0.78 + randf_range(-1.0, 1.0) * 0.22
		var shimmer: float = sin(TAU * lerpf(580.0, 1380.0, u) * t) * 0.28
		buf[i] = (lp * 0.65 + shimmer) * sin(PI * u) * 0.72
	return _pack(buf)


func _make_fairy_bgm() -> AudioStreamWAV:
	## Dreamy twinkling music-box & fairy harp waltz loop (9s seamless)
	var dur: float = 9.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [
		659.25, 783.99, 987.77, 1318.51, 1174.66, 987.77,
		783.99, 880.00, 1046.50, 1318.51, 1174.66, 880.00,
		698.46, 880.00, 1046.50, 1174.66, 987.77, 783.99,
	]
	var bass := [261.63, 220.00, 174.61, 196.00, 261.63, 196.00]
	for i in range(n):
		var t: float = float(i) / float(SR)
		var step: int = int(t * 2.0) % notes.size()
		var lt: float = fmod(t, 0.5)
		var fm: float = float(notes[step])
		var bell: float = (sin(TAU * fm * lt) + 0.30 * sin(TAU * fm * 2.0 * lt)) * minf(1.0, lt / 0.005) * exp(-lt * 4.5) * 0.22

		var b_step: int = int(t / 1.5) % bass.size()
		var bt: float = fmod(t, 1.5)
		var fb: float = float(bass[b_step])
		var pad: float = sin(TAU * fb * t) * 0.14 * (0.65 + 0.35 * sin(PI * bt / 1.5)) + sin(TAU * fb * 1.5 * t) * 0.05
		buf[i] = (bell + pad) * 0.78
	return _pack(buf, true)


func _build_sfx() -> void:
	_streams["cork_pop"] = _make_cork_pop()
	_streams["glass_clink"] = _make_glass_clink()
	_streams["scoop_dash"] = _make_scoop_whoosh()
	_streams["nectar"] = _make_chime([783.99, 1046.5, 1318.5], 0.04, 0.18)
	_streams["lure_bloom"] = _make_chime([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.05, 0.42)
	_streams["thorn_hit"] = _make_glass_clink()
	_streams["fairy_caught"] = _make_chime([659.25, 783.99, 987.77, 1318.5, 1567.98], 0.065, 0.48, 0.35)
	_streams["new_bottle"] = _make_chime([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98, 2093.0], 0.06, 0.58, 0.38)
	_streams["ui_click"] = _make_chime([880.0, 1174.66], 0.025, 0.09)
