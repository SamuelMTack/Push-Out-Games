extends Node
## 14-Voice Warm Procedural SFX & Character Voice Blip Synthesizer
## for Still Worth the Morning.

const SAMPLE_RATE := 22050
const POOL_SIZE := 10

var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _cache: Dictionary = {}
var _last_blip_ms: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_pool.append(p)
	_build_all_sounds()


func _build_all_sounds() -> void:
	# UI & Page sounds
	_cache["ui_hover"] = _synth_tone(0.055, 680.0, 740.0, 0.16, "soft")
	_cache["ui_click"] = _synth_chord(0.12, [523.25, 659.25], 0.24, "bell")
	_cache["choice_select"] = _synth_arp([440.0, 554.37, 659.25], 0.055, 0.18, 0.28)
	_cache["page_turn"] = _synth_soft_rustle(0.14, 0.20)
	_cache["save_chime"] = _synth_arp([523.25, 659.25, 783.99, 1046.5], 0.06, 0.22, 0.26)

	# Story foley & emotional cues
	_cache["teacup"] = _synth_chord(0.28, [1318.5, 2093.0], 0.22, "ceramic")
	_cache["keepsake"] = _synth_arp([523.25, 659.25, 783.99, 987.77, 1318.5], 0.08, 0.36, 0.34)
	_cache["chapter"] = _synth_arp([261.63, 392.0, 523.25, 659.25], 0.11, 0.55, 0.32)
	_cache["warmth_glow"] = _synth_chord(0.45, [349.23, 440.0, 523.25, 659.25], 0.24, "bell")
	_cache["lantern_rise"] = _synth_arp([392.0, 493.88, 587.33, 783.99, 987.77], 0.095, 0.45, 0.32)
	_cache["ending_fanfare"] = _synth_arp([392.0, 493.88, 587.33, 739.99, 783.99, 987.77, 1174.66], 0.11, 0.65, 0.38)

	# Gentle distinct character voice blips
	_cache["voice_narrator"] = _synth_tone(0.036, 330.0, 315.0, 0.13, "felt")
	_cache["voice_player"] = _synth_tone(0.042, 360.0, 385.0, 0.16, "felt")
	_cache["voice_pip"] = _synth_tone(0.045, 580.0, 660.0, 0.18, "soft")
	_cache["voice_maren"] = _synth_tone(0.048, 430.0, 455.0, 0.18, "soft")
	_cache["voice_soren"] = _synth_tone(0.052, 245.0, 232.0, 0.19, "felt")
	_cache["voice_echo"] = _synth_chord(0.068, [523.25, 783.99], 0.15, "bell")


func play(sfx_id: String, pitch_jitter: float = 0.0, volume_scale: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if GameSettings.sfx_volume <= 0.005:
		return
	if not _cache.has(sfx_id):
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % POOL_SIZE
	p.stream = _cache[sfx_id]
	p.pitch_scale = 1.0 + (randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	var lin: float = clampf(GameSettings.sfx_volume * volume_scale, 0.001, 1.0)
	p.volume_db = linear_to_db(lin)
	p.play()


func play_voice_blip(speaker_id: String) -> void:
	if not GameSettings.voice_blips_enabled:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_blip_ms < 58:
		return
	_last_blip_ms = now
	var key: String = "voice_" + speaker_id
	if not _cache.has(key):
		key = "voice_narrator"
	play(key, 0.07, 0.52)


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var s: int = clampi(int(round(samples[i] * 32767.0)), -32767, 32767)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _synth_tone(dur: float, f0: float, f1: float, amp: float, style: String) -> AudioStreamWAV:
	var n: int = maxi(1, int(round(dur * SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.006) * pow(1.0 - u, 1.8)
		var w: float = sin(phase)
		if style == "soft":
			w = w * 0.78 + sin(phase * 2.0) * 0.22
		elif style == "felt":
			w = w * 0.86 + sin(phase * 0.5) * 0.14
		buf[i] = w * env * amp
	return _make_wav(buf)


func _synth_chord(dur: float, freqs: Array, amp: float, style: String) -> AudioStreamWAV:
	var n: int = maxi(1, int(round(dur * SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var decay: float = 9.0 if style == "ceramic" else 4.2
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(n)
		var env: float = minf(1.0, t / 0.008) * exp(-t * decay) * (1.0 - maxf(0.0, (u - 0.82) / 0.18))
		var sum: float = 0.0
		for f_var in freqs:
			var f: float = float(f_var)
			sum += sin(TAU * f * t) + 0.18 * sin(TAU * f * 2.0 * t) * exp(-t * 6.0)
		buf[i] = (sum / maxf(1.0, float(freqs.size()))) * env * amp
	return _make_wav(buf)


func _synth_arp(freqs: Array, step_sec: float, tail_sec: float, amp: float) -> AudioStreamWAV:
	var total_dur: float = step_sec * float(freqs.size()) + tail_sec
	var n: int = maxi(1, int(round(total_dur * SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for idx in range(freqs.size()):
		var f: float = float(freqs[idx])
		var start_i: int = int(round(float(idx) * step_sec * SAMPLE_RATE))
		var note_len: int = int(round((tail_sec + 0.12) * SAMPLE_RATE))
		for k in range(note_len):
			var pos: int = start_i + k
			if pos >= n:
				break
			var t: float = float(k) / float(SAMPLE_RATE)
			var u: float = float(k) / float(note_len)
			var env: float = minf(1.0, t / 0.010) * exp(-t * 3.8) * (1.0 - maxf(0.0, (u - 0.85) / 0.15))
			var val: float = (0.76 * sin(TAU * f * t) + 0.24 * sin(TAU * f * 2.0 * t) * exp(-t * 5.0)) * env
			buf[pos] = clampf(buf[pos] + val * amp * 0.65, -0.98, 0.98)
	return _make_wav(buf)


func _synth_soft_rustle(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(round(dur * SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var env: float = sin(PI * u) * (1.0 - u * 0.4)
		var white: float = randf_range(-1.0, 1.0)
		lp = lp * 0.78 + white * 0.22
		buf[i] = lp * env * amp
	return _make_wav(buf)
