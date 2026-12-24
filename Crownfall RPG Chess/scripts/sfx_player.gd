extends Node
## 16-Voice Procedural 16-bit WAV Sound FX Synthesizer for Crownfall RPG Chess.
## Generates crisp wooden chess clacks, steel capture crunches, class ability foley,
## shield clangs/shatters, check bells, RPG level-up fanfares, and checkmate chords.

const SAMPLE_RATE := 22050
const POOL_SIZE := 16

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxVoice_%d" % i
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)
	_build_sounds()


func _build_sounds() -> void:
	_cache["ui_click"] = _make_tone(640.0, 760.0, 0.045, 0.25, "sine")
	_cache["error"] = _make_tone(210.0, 145.0, 0.14, 0.32, "saw")
	_cache["move"] = _make_wood_clack(false)
	_cache["capture"] = _make_wood_clack(true)
	_cache["shield_grant"] = _make_chord([523.25, 659.25, 1046.5], 0.34, 0.32)
	_cache["shield_block"] = _make_shield_clang()
	_cache["bash"] = _make_impact(150.0, 52.0, 0.20, 0.55)
	_cache["trample"] = _make_impact(120.0, 42.0, 0.30, 0.52)
	_cache["smite"] = _make_chord([587.33, 880.0, 1174.66, 1760.0], 0.44, 0.36)
	_cache["siege"] = _make_impact(98.0, 34.0, 0.36, 0.58)
	_cache["blink"] = _make_tone(320.0, 1180.0, 0.24, 0.34, "sine")
	_cache["rally"] = _make_horn([293.66, 440.0, 587.33], 0.58, 0.42)
	_cache["check"] = _make_chord([659.25, 987.77], 0.36, 0.40)
	_cache["level_up"] = _make_arpeggio([392.0, 493.88, 587.33, 783.99, 987.77], 0.085, 0.38)
	_cache["victory"] = _make_arpeggio([293.66, 369.99, 440.0, 587.33, 739.99, 880.0], 0.10, 0.42)
	_cache["defeat"] = _make_arpeggio([392.0, 349.23, 311.13, 261.63], 0.14, 0.38)


func _pcm_to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32767, 32767)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _make_tone(f0: float, f1: float, dur: float, amp: float, wave_type: String) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var f: float = lerpf(f0, f1, t)
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.06) * pow(maxf(0.0, 1.0 - t), 1.6)
		var raw: float = sin(phase) if wave_type == "sine" else (2.0 * (fposmod(phase / TAU, 1.0) - 0.5))
		out[i] = raw * env * amp
	return _pcm_to_wav(out)


func _make_wood_clack(heavy: bool) -> AudioStreamWAV:
	var dur: float = 0.18 if heavy else 0.095
	var n: int = maxi(1, int(dur * SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var lt: float = float(i) / float(SAMPLE_RATE)
		var body: float = sin(TAU * (195.0 if heavy else 310.0) * lt) * exp(-lt * (24.0 if heavy else 46.0))
		var knock: float = sin(TAU * (520.0 if heavy else 790.0) * lt) * exp(-lt * 65.0) * 0.65
		var noise: float = (randf() * 2.0 - 1.0) * exp(-lt * (35.0 if heavy else 85.0)) * (0.48 if heavy else 0.25)
		out[i] = clampf((body * 0.65 + knock * 0.55 + noise) * (0.62 if heavy else 0.45), -0.95, 0.95)
	return _pcm_to_wav(out)


func _make_shield_clang() -> AudioStreamWAV:
	var n: int = int(0.32 * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var lt: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-lt * 9.5)
		var ring: float = sin(TAU * 690.0 * lt) * 0.5 + sin(TAU * 1140.0 * lt) * 0.35 + sin(TAU * 1890.0 * lt) * 0.22
		var hit: float = (randf() * 2.0 - 1.0) * exp(-lt * 48.0) * 0.45
		out[i] = clampf((ring * env + hit) * 0.48, -0.95, 0.95)
	return _pcm_to_wav(out)


func _make_impact(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var lt: float = float(i) / float(SAMPLE_RATE)
		ph += TAU * lerpf(f0, f1, pow(t, 0.5)) / float(SAMPLE_RATE)
		var boom: float = sin(ph) * exp(-lt * 9.0)
		var crunch: float = (randf() * 2.0 - 1.0) * exp(-lt * 18.0) * 0.55
		out[i] = clampf((boom + crunch) * amp, -0.95, 0.95)
	return _pcm_to_wav(out)


func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_cnt: float = 1.0 / float(maxi(1, freqs.size()))
	for i in range(n):
		var lt: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, lt / 0.015) * exp(-lt * (5.2 / maxf(0.2, dur)))
		var s: float = 0.0
		for f in freqs:
			s += sin(TAU * float(f) * lt) + 0.25 * sin(TAU * float(f) * 2.0 * lt)
		out[i] = clampf(s * inv_cnt * env * amp, -0.95, 0.95)
	return _pcm_to_wav(out)


func _make_horn(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_cnt: float = 1.0 / float(maxi(1, freqs.size()))
	for i in range(n):
		var t: float = float(i) / float(n)
		var lt: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, lt / 0.05) * pow(maxf(0.0, 1.0 - t), 0.75)
		var s: float = 0.0
		for f in freqs:
			var hz: float = float(f)
			s += sin(TAU * hz * lt) + 0.52 * sin(TAU * hz * 2.0 * lt) + 0.28 * sin(TAU * hz * 3.0 * lt)
		out[i] = clampf(s * inv_cnt * env * amp, -0.95, 0.95)
	return _pcm_to_wav(out)


func _make_arpeggio(freqs: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var total_dur: float = step_dur * float(freqs.size()) + 0.34
	var n: int = maxi(1, int(total_dur * SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for k in range(freqs.size()):
		var start_i: int = int(float(k) * step_dur * SAMPLE_RATE)
		var note_n: int = int(0.42 * SAMPLE_RATE)
		var hz: float = float(freqs[k])
		for j in range(note_n):
			var idx: int = start_i + j
			if idx >= n:
				break
			var lt: float = float(j) / float(SAMPLE_RATE)
			var env: float = minf(1.0, lt / 0.01) * exp(-lt * 6.5)
			out[idx] = clampf(out[idx] + (sin(TAU * hz * lt) + 0.3 * sin(TAU * hz * 2.0 * lt)) * env * amp, -0.95, 0.95)
	return _pcm_to_wav(out)


func play_sfx(key: String, pitch_jitter: float = 0.04, vol_scale: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not GameSettings.sound_enabled or GameSettings.sfx_volume <= 0.005:
		return
	if not _cache.has(key):
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stream = _cache[key]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	var lin: float = clampf(GameSettings.sfx_volume * vol_scale, 0.004, 1.0)
	p.volume_db = linear_to_db(lin)
	p.play()


func play_ui_click() -> void: play_sfx("ui_click", 0.04, 0.72)
func play_error() -> void: play_sfx("error", 0.02, 0.75)
func play_move() -> void: play_sfx("move", 0.06, 0.90)
func play_capture() -> void: play_sfx("capture", 0.06, 1.0)
func play_shield_grant() -> void: play_sfx("shield_grant", 0.03, 0.85)
func play_shield_block() -> void: play_sfx("shield_block", 0.05, 0.95)
func play_level_up() -> void: play_sfx("level_up", 0.02, 0.95)
func play_check() -> void: play_sfx("check", 0.02, 0.95)
func play_victory() -> void: play_sfx("victory", 0.0, 1.0)
func play_defeat() -> void: play_sfx("defeat", 0.0, 0.92)


func play_ability(ptype: String) -> void:
	match ptype:
		RpgData.TYPE_PAWN: play_sfx("bash", 0.04, 0.95)
		RpgData.TYPE_KNIGHT: play_sfx("trample", 0.05, 0.95)
		RpgData.TYPE_BISHOP: play_sfx("smite", 0.03, 0.92)
		RpgData.TYPE_ROOK: play_sfx("siege", 0.04, 0.95)
		RpgData.TYPE_QUEEN: play_sfx("blink", 0.03, 0.90)
		RpgData.TYPE_KING: play_sfx("rally", 0.02, 0.98)
		_: play_ui_click()
