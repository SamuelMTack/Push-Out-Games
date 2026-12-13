extends Node

const SAMPLE_RATE := 22050.0
const POOL_SIZE := 10

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _cache: Dictionary = {}


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_pregenerate_sounds()


func _pregenerate_sounds() -> void:
	_cache["click"] = _make_tone_seq([[880.0, 0.032, "sine", 0.25]])
	_cache["pickup"] = _make_tone_seq([[420.0, 0.035, "triangle", 0.22], [620.0, 0.04, "sine", 0.20]])
	_cache["rotate"] = _make_tone_seq([[520.0, 0.025, "square", 0.14], [740.0, 0.03, "triangle", 0.18]])
	_cache["snap"] = _make_snap_sound()
	_cache["error"] = _make_tone_seq([[210.0, 0.08, "saw", 0.22], [160.0, 0.11, "saw", 0.20]])
	_cache["spark"] = _make_spark_sound()
	_cache["trace_step"] = _make_tone_seq([[980.0, 0.022, "sine", 0.16]])
	_cache["trace_erase"] = _make_tone_seq([[460.0, 0.024, "triangle", 0.14]])
	_cache["net_connect"] = _make_tone_seq([
		[784.0, 0.055, "sine", 0.24],
		[1175.0, 0.095, "sine", 0.26],
	])
	_cache["pcb_fixed"] = _make_tone_seq([
		[523.25, 0.06, "triangle", 0.24],
		[659.25, 0.06, "triangle", 0.24],
		[783.99, 0.07, "triangle", 0.26],
		[1046.5, 0.18, "sine", 0.28],
	])
	_cache["boot_retro"] = _make_tone_seq([
		[1046.5, 0.07, "square", 0.18],
		[2093.0, 0.34, "square", 0.20],
	])
	_cache["boot_brick"] = _make_tone_seq([
		[659.25, 0.08, "square", 0.16],
		[587.33, 0.08, "square", 0.16],
		[739.99, 0.11, "square", 0.16],
		[830.61, 0.12, "square", 0.16],
		[1108.73, 0.20, "square", 0.18],
	])
	_cache["boot_modern"] = _make_chord_bloom([392.0, 493.88, 587.33, 783.99], 0.55)
	_cache["boot_laptop"] = _make_tone_seq([
		[440.0, 0.06, "sine", 0.20],
		[554.37, 0.06, "sine", 0.22],
		[659.25, 0.08, "sine", 0.24],
		[880.0, 0.28, "triangle", 0.26],
	])
	_cache["power_switch"] = _make_tone_seq([
		[260.0, 0.03, "square", 0.22],
		[520.0, 0.05, "triangle", 0.22],
	])
	_cache["buy"] = _make_tone_seq([
		[587.33, 0.05, "sine", 0.24],
		[880.0, 0.08, "sine", 0.26],
		[1174.66, 0.14, "sine", 0.24],
	])


func play(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if GameState.muted or GameState.sfx_volume <= 0.01:
		return
	if not _cache.has(sfx_name):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stream = _cache[sfx_name]
	p.volume_db = linear_to_db(clampf(GameState.sfx_volume, 0.01, 1.0))
	if pitch_jitter > 0.0:
		p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	else:
		p.pitch_scale = 1.0
	p.play()


func play_trace_step(step_index: int) -> void:
	if GameState.muted or GameState.sfx_volume <= 0.01:
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stream = _cache["trace_step"]
	p.volume_db = linear_to_db(clampf(GameState.sfx_volume * 0.72, 0.01, 1.0))
	p.pitch_scale = clampf(0.86 + float(step_index % 14) * 0.045, 0.85, 1.65)
	p.play()


func _make_tone_seq(notes: Array) -> AudioStreamWAV:
	var total_samples := 0
	for n in notes:
		total_samples += int(float(n[1]) * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var write_pos := 0
	for n in notes:
		var freq: float = float(n[0])
		var dur: float = float(n[1])
		var wave: String = str(n[2])
		var amp: float = float(n[3])
		var count := int(dur * SAMPLE_RATE)
		for i in range(count):
			var t := float(i) / SAMPLE_RATE
			var frac := float(i) / float(maxi(count, 1))
			var env := minf(frac / 0.08, 1.0) * pow(1.0 - frac, 1.35)
			var s := _osc(wave, t * freq) * amp * env
			var v := int(clampf(s, -1.0, 1.0) * 32767.0)
			data.encode_s16(write_pos * 2, v)
			write_pos += 1
	return _wrap_wav(data)


func _make_snap_sound() -> AudioStreamWAV:
	var dur := 0.14
	var count := int(dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var click_env := exp(-t * 95.0)
		var lock_env := exp(-maxf(t - 0.032, 0.0) * 34.0) * (1.0 if t >= 0.032 else 0.0)
		var thud := sin(TAU * (180.0 - t * 600.0) * t) * click_env * 0.42
		var ping := sin(TAU * 1320.0 * t) * lock_env * 0.25 + sin(TAU * 1980.0 * t) * lock_env * 0.14
		var v := int(clampf(thud + ping, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	return _wrap_wav(data)


func _make_spark_sound() -> AudioStreamWAV:
	var dur := 0.16
	var count := int(dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42077
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 18.0)
		var buzz := _osc("saw", t * 145.0) * 0.18 + rng.randf_range(-0.35, 0.35) * env
		var v := int(clampf(buzz * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	return _wrap_wav(data)


func _make_chord_bloom(freqs: Array, dur: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var frac := float(i) / float(maxi(count, 1))
		var env := minf(frac / 0.12, 1.0) * pow(1.0 - frac, 1.4)
		var s := 0.0
		for f_idx in range(freqs.size()):
			var f: float = float(freqs[f_idx])
			var onset: float = float(f_idx) * 0.045
			if t >= onset:
				s += sin(TAU * f * (t - onset)) * 0.16
		var v := int(clampf(s * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	return _wrap_wav(data)


func _osc(wave: String, phase: float) -> float:
	var p := fposmod(phase, 1.0)
	match wave:
		"square":
			return 1.0 if p < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(p - 0.5) - 1.0
		"saw":
			return 2.0 * p - 1.0
		_:
			return sin(TAU * p)


func _wrap_wav(pcm: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	wav.stereo = false
	wav.data = pcm
	return wav
