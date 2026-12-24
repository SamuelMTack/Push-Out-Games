extends Node
## Ultra-Soft Velvet ASMR Procedural Sound Effects Autoload.
## Zero harsh clicks or high-frequency transients — every chime, wool poof, and
## breath bell uses slow smooth envelopes engineered not to wake a drowsy listener.

const SR := 22050
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _sleep_fade_mult: float = 1.0


func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_all_sfx()


func set_sleep_timer_fade(mult: float) -> void:
	_sleep_fade_mult = clampf(mult, 0.0, 1.0)


func play(sfx_id: String, pitch_jitter: float = 0.04, vol_scale: float = 1.0) -> void:
	var gain: float = GameSettings.master_volume * GameSettings.sfx_volume * _sleep_fade_mult * vol_scale
	if gain <= 0.005:
		return
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = linear_to_db(clampf(gain * 0.45, 0.001, 1.0))
	p.play()


func _pack_mono(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(samples[i] * 30000.0), -32767, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = bytes
	return wav


func _make_chime(freqs: Array, dur: float, attack: float = 0.045, decay: float = 0.55) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var att: float = minf(1.0, t / attack)
		att = att * att * (3.0 - 2.0 * att)
		var env: float = att * exp(-t / decay) * (1.0 - smoothstep(dur - 0.08, dur, t))
		var s: float = 0.0
		for f_i in range(freqs.size()):
			var f: float = float(freqs[f_i])
			var w: float = 1.0 / float(f_i + 1)
			s += sin(TAU * f * t) * w
		buf[i] = s * env * 0.42
	return _pack_mono(buf)


func _make_wool_poof(dur: float = 0.28) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0)) * exp(-t * 5.2)
		var noise: float = randf_range(-1.0, 1.0)
		lp = lp * 0.90 + noise * 0.10
		var thump: float = sin(TAU * lerpf(155.0, 92.0, t / dur) * t) * 0.35
		buf[i] = (lp * 0.55 + thump) * env * 0.55
	return _pack_mono(buf)


func _build_all_sfx() -> void:
	# Soft warm D-flat major pentatonic chimes (Db4=277.18, Eb4=311.13, F4=349.23, Ab4=415.30, Bb4=466.16, Db5=554.37)
	_streams["sheep_hop"] = _make_wool_poof(0.26)
	_streams["dew_gather"] = _make_chime([415.30, 554.37], 0.95, 0.04, 0.28)
	_streams["breath_chime"] = _make_chime([277.18, 415.30, 554.37], 2.2, 0.12, 0.72)
	_streams["upgrade_soft"] = _make_chime([349.23, 415.30, 554.37], 1.45, 0.05, 0.42)
	_streams["music_box_ping"] = _make_chime([554.37, 830.61], 1.35, 0.025, 0.38)
	_streams["rem_drift"] = _make_chime([138.59, 277.18, 349.23, 415.30, 554.37], 3.4, 0.22, 1.25)
	_streams["ui_soft"] = _make_chime([311.13], 0.35, 0.03, 0.10)
