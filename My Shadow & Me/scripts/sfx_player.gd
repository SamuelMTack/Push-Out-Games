extends Node
## Warm Storybook Procedural SFX Autoload for My Shadow & Me.

const SR := 22050
var master_vol: float = 0.85
var muted: bool = false
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _idx: int = 0


func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_sfx()


func play(sfx_id: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if muted or master_vol <= 0.01:
		return
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_idx]
	_idx = (_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(clampf(master_vol * vol * 0.45, 0.001, 1.0))
	p.play()


func _pack(buf: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = buf.size()
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(buf[i] * 30000.0), -32767, 32767)
		b[i * 2] = v & 0xFF
		b[i * 2 + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = b
	return w


func _make_chime(freqs: Array, dur: float, att: float, dec: float) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var a: float = minf(1.0, t / att)
		var env: float = a * a * (3.0 - 2.0 * a) * exp(-t / dec) * (1.0 - smoothstep(dur - 0.05, dur, t))
		var s: float = 0.0
		for k in range(freqs.size()):
			s += sin(TAU * float(freqs[k]) * t) / float(k + 1)
		buf[i] = s * env * 0.45
	return _pack(buf)


func _make_giggle() -> AudioStreamWAV:
	var dur: float = 0.36
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var b1: float = exp(-pow((t - 0.07) * 26.0, 2.0)) * sin(TAU * (520.0 + t * 480.0) * t)
		var b2: float = exp(-pow((t - 0.21) * 24.0, 2.0)) * sin(TAU * (640.0 + t * 520.0) * t)
		buf[i] = (b1 + b2) * 0.42
	return _pack(buf)


func _make_chomp() -> AudioStreamWAV:
	var dur: float = 0.26
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0)) * exp(-t * 8.0)
		var f: float = lerpf(320.0, 580.0, clampf(t / dur, 0.0, 1.0))
		buf[i] = (sin(TAU * f * t) * 0.65 + sin(TAU * f * 1.5 * t) * 0.25) * env * 0.46
	return _pack(buf)


func _build_sfx() -> void:
	_streams["pet_giggle"] = _make_giggle()
	_streams["chomp"] = _make_chomp()
	_streams["toss_treat"] = _make_chime([440.0, 587.33], 0.32, 0.015, 0.12)
	_streams["train_hit"] = _make_chime([523.25, 659.25], 0.55, 0.015, 0.20)
	_streams["train_complete"] = _make_chime([349.23, 440.0, 523.25, 698.46], 1.85, 0.04, 0.62)
	_streams["talk_voice"] = _make_chime([392.0, 523.25], 0.38, 0.02, 0.12)
	_streams["firefly_catch"] = _make_chime([659.25, 880.0], 0.45, 0.012, 0.16)
	_streams["mirror_step"] = _make_chime([440.0, 659.25], 0.36, 0.015, 0.14)
	_streams["age_milestone"] = _make_chime([261.63, 349.23, 440.0, 523.25, 698.46], 3.1, 0.10, 1.15)
	_streams["lamp_click"] = _make_chime([293.66], 0.28, 0.01, 0.08)
	_streams["ui_soft"] = _make_chime([440.0], 0.20, 0.012, 0.07)
