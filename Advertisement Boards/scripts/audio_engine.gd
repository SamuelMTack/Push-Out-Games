extends Node
## Procedural Upbeat City-Builder Synth BGM & Tactile Ad-Tycoon SFX Autoload.

const SR := 22050
var master_volume: float = 0.85
var muted: bool = false

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _bgm_player: AudioStreamPlayer
var _impression_cd: float = 0.0


func _ready() -> void:
	for _i in range(14):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_sfx()

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.stream = _make_city_bgm()
	_bgm_player.volume_db = -15.5
	add_child(_bgm_player)
	_bgm_player.play()


func _process(delta: float) -> void:
	if _impression_cd > 0.0:
		_impression_cd = maxf(0.0, _impression_cd - delta)


func play(sfx_id: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if muted or master_volume <= 0.01:
		return
	if sfx_id == "impression":
		if _impression_cd > 0.0:
			return
		_impression_cd = 0.09
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = clampf(pitch, 0.6, 1.9)
	p.volume_db = linear_to_db(clampf(master_volume * vol * 0.62, 0.001, 1.0))
	p.play()


func set_muted(m: bool) -> void:
	muted = m
	if _bgm_player != null:
		_bgm_player.volume_db = -80.0 if m else -15.5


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


func _make_chime(notes: Array, step_dur: float, decay: float, bright: float = 0.25) -> AudioStreamWAV:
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
			var s: float = (sin(TAU * f0 * lt) + bright * sin(TAU * f0 * 2.0 * lt)) * env
			buf[i] += s * 0.42
	return _pack(buf)


func _make_pop_clack() -> AudioStreamWAV:
	var dur: float = 0.20
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var thump: float = sin(TAU * (180.0 * exp(-t * 14.0) + 75.0) * t) * exp(-t * 22.0)
		var snap: float = sin(TAU * 680.0 * t) * exp(-t * 32.0) * 0.45
		buf[i] = (thump + snap) * 0.85
	return _pack(buf)


func _make_city_bgm() -> AudioStreamWAV:
	## Smooth upbeat city-builder jazz-synth groove (8s seamless loop)
	var dur: float = 8.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var chords := [
		[261.63, 329.63, 392.00, 493.88],  # Cmaj7
		[220.00, 261.63, 329.63, 392.00],  # Am7
		[174.61, 220.00, 261.63, 329.63],  # Fmaj7
		[196.00, 246.94, 293.66, 392.00],  # G6
	]
	var bass := [130.81, 130.81, 110.00, 110.00, 87.31, 87.31, 98.00, 98.00]
	var arp := [523.25, 659.25, 783.99, 659.25, 493.88, 659.25, 783.99, 880.00,
				523.25, 659.25, 698.46, 659.25, 587.33, 783.99, 659.25, 587.33]
	for i in range(n):
		var t: float = float(i) / float(SR)
		var c_idx: int = int(t * 0.5) % 4
		var ct: float = fmod(t, 2.0)
		var pad: float = 0.0
		var ch: Array = chords[c_idx]
		for f_c in ch:
			pad += sin(TAU * float(f_c) * t) * 0.065
		pad *= (0.7 + 0.3 * sin(PI * ct / 2.0))

		var b_idx: int = int(t) % 8
		var bt: float = fmod(t, 1.0)
		var bs: float = sin(TAU * float(bass[b_idx]) * bt) * exp(-bt * 2.8) * 0.25

		var a_idx: int = int(t * 2.0) % 16
		var at: float = fmod(t, 0.5)
		var pl: float = (sin(TAU * float(arp[a_idx]) * at) + 0.2 * sin(TAU * float(arp[a_idx]) * 2.0 * at)) * exp(-at * 6.5) * 0.16

		# Soft tick pulse on every quarter beat
		var ht: float = fmod(t, 0.5)
		var tick: float = randf_range(-1.0, 1.0) * exp(-ht * 65.0) * 0.045
		buf[i] = (pad + bs + pl + tick) * 0.85
	return _pack(buf, true)


func _build_sfx() -> void:
	_streams["impression"] = _make_chime([880.0, 1174.66], 0.025, 0.09, 0.15)
	_streams["place_board"] = _make_pop_clack()
	_streams["remove_board"] = _make_chime([440.0, 329.63], 0.04, 0.12)
	_streams["upgrade_ready"] = _make_chime([523.25, 659.25, 783.99, 1046.5], 0.055, 0.26)
	_streams["board_upgrade"] = _make_chime([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.05, 0.34, 0.35)
	_streams["city_grow"] = _make_chime([392.0, 523.25], 0.05, 0.16, 0.18)
	_streams["rush_hour"] = _make_chime([440.0, 554.37, 659.25, 880.0], 0.07, 0.28, 0.3)
	_streams["ui_click"] = _make_chime([659.25, 880.0], 0.025, 0.09)
	_streams["victory"] = _make_chime([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.075, 0.55, 0.32)
	_streams["time_up"] = _make_chime([392.0, 349.23, 329.63, 261.63], 0.12, 0.32)
