extends Node

## Self-contained procedural synthwave soundtrack + vape coil/trick/arena SFX synthesizer
## for "Vape Simulator - Dopeius MaxNicius".

const SAMPLE_RATE := 22050

var muted: bool = false
var bgm_contest_mode: bool = false

var _bgm_player: AudioStreamPlayer
var _coil_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

var _bgm_chill: AudioStreamWAV
var _bgm_hype: AudioStreamWAV
var _sfx_cache: Dictionary = {}


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)

	_coil_player = AudioStreamPlayer.new()
	_coil_player.volume_db = -8.0
	add_child(_coil_player)

	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_sfx_pool.append(p)

	_build_sounds()
	_bgm_player.stream = _bgm_chill
	_bgm_player.play()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	if muted:
		_bgm_player.stop()
		_coil_player.stop()
	else:
		_bgm_player.stream = _bgm_hype if bgm_contest_mode else _bgm_chill
		_bgm_player.play()


func set_music_mode(contest_mode: bool) -> void:
	if bgm_contest_mode == contest_mode and _bgm_player.playing:
		return
	bgm_contest_mode = contest_mode
	if muted:
		return
	_bgm_player.stream = _bgm_hype if contest_mode else _bgm_chill
	_bgm_player.volume_db = -10.5 if contest_mode else -13.0
	_bgm_player.play()


func start_coil_crackle(intensity: float = 0.5) -> void:
	if muted:
		return
	if not _coil_player.playing:
		_coil_player.stream = _sfx_cache["coil_loop"]
		_coil_player.play()
	_coil_player.pitch_scale = lerpf(0.85, 1.55, clampf(intensity, 0.0, 1.0))
	_coil_player.volume_db = lerpf(-13.0, -5.0, clampf(intensity, 0.0, 1.0))


func update_coil_crackle(intensity: float, overheating: bool) -> void:
	if muted or not _coil_player.playing:
		return
	var target_pitch: float = lerpf(0.88, 1.65, clampf(intensity, 0.0, 1.0))
	if overheating:
		target_pitch += 0.25
	_coil_player.pitch_scale = target_pitch
	_coil_player.volume_db = lerpf(-12.0, -3.5, clampf(intensity, 0.0, 1.0))


func stop_coil_crackle() -> void:
	if _coil_player.playing:
		_coil_player.stop()


func play_sfx(id: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if muted or not _sfx_cache.has(id):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _sfx_cache[id]
	p.pitch_scale = pitch
	p.volume_db = vol_db
	p.play()


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _build_sounds() -> void:
	_bgm_chill = _synth_bgm(false)
	_bgm_hype = _synth_bgm(true)
	_sfx_cache["coil_loop"] = _synth_coil_loop()
	_sfx_cache["exhale"] = _synth_whoosh(0.55, 220.0, 70.0)
	_sfx_cache["o_ring"] = _synth_o_ring()
	_sfx_cache["ghost_snap"] = _synth_ghost_snap()
	_sfx_cache["jellyfish"] = _synth_jellyfish()
	_sfx_cache["dragon"] = _synth_dragon()
	_sfx_cache["tornado"] = _synth_tornado()
	_sfx_cache["nova"] = _synth_nova()
	_sfx_cache["sweet_spot"] = _synth_chime([523.25, 659.25, 783.99, 1046.5], 0.34)
	_sfx_cache["judge_ding"] = _synth_chime([659.25, 880.0, 1318.5], 0.42)
	_sfx_cache["cough"] = _synth_cough()
	_sfx_cache["buy"] = _synth_chime([587.33, 880.0, 1174.66], 0.28)
	_sfx_cache["click"] = _synth_click()
	_sfx_cache["win_fanfare"] = _synth_chime([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.72)
	_sfx_cache["lose_horn"] = _synth_lose()


func _synth_bgm(hype: bool) -> AudioStreamWAV:
	# 8-bar looping synthwave groove (112 BPM chill vs 126 BPM contest hype)
	var bpm: float = 126.0 if hype else 104.0
	var beat_sec: float = 60.0 / bpm
	var total_beats: int = 16
	var total_sec: float = beat_sec * float(total_beats)
	var n: int = int(total_sec * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)

	# 4 chords across 16 beats (Am -> F -> C -> G vaporwave progression)
	var roots := [110.0, 87.31, 130.81, 98.0]
	var chords := [
		[220.0, 261.63, 329.63, 392.0],
		[174.61, 220.0, 261.63, 329.63],
		[261.63, 329.63, 392.0, 493.88],
		[196.0, 246.94, 293.66, 392.0],
	]
	var arp_notes := [440.0, 523.25, 659.25, 783.99, 659.25, 523.25, 587.33, 493.88]

	var rng := RandomNumberGenerator.new()
	rng.seed = 42069 if hype else 1337

	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var beat_f: float = t / beat_sec
		var beat_i: int = int(floor(beat_f))
		var beat_frac: float = beat_f - float(beat_i)
		var chord_idx: int = (beat_i / 4) % 4

		# Warm saw/sine synth pad
		var pad: float = 0.0
		var c: Array = chords[chord_idx]
		for freq in c:
			var f: float = float(freq)
			pad += sin(TAU * f * t) * 0.16 + sin(TAU * f * 2.0 * t) * 0.04
		var pad_env: float = 0.72 + 0.28 * sin(TAU * beat_f * 0.5)
		pad *= pad_env * (0.28 if hype else 0.34)

		# Driving 8th-note synth bass
		var eighth_frac: float = fmod(beat_f * 2.0, 1.0)
		var bass_freq: float = float(roots[chord_idx]) * (2.0 if (int(beat_f * 2.0) % 2 == 1 and hype) else 1.0)
		var bass_env: float = exp(-eighth_frac * (4.5 if hype else 6.0))
		var bass: float = (sin(TAU * bass_freq * t) * 0.65 + sin(TAU * bass_freq * 2.0 * t) * 0.35) * bass_env * (0.34 if hype else 0.24)

		# Sparkly vaporwave arpeggio
		var sixteenth_i: int = int(floor(beat_f * 4.0))
		var sixteenth_frac: float = fmod(beat_f * 4.0, 1.0)
		var arp_f: float = float(arp_notes[sixteenth_i % arp_notes.size()])
		if chord_idx == 1:
			arp_f *= 0.89
		elif chord_idx == 3:
			arp_f *= 0.94
		var arp_env: float = exp(-sixteenth_frac * 9.0)
		var arp: float = sin(TAU * arp_f * t) * arp_env * (0.14 if hype else 0.08)

		# Kick on every beat (hype) or beats 0, 2 (chill)
		var kick: float = 0.0
		if hype or (beat_i % 2 == 0):
			var k_env: float = exp(-beat_frac * 18.0)
			var k_freq: float = 48.0 + 115.0 * exp(-beat_frac * 28.0)
			kick = sin(TAU * k_freq * beat_frac * beat_sec) * k_env * (0.36 if hype else 0.22)

		# Snare/clap on beats 1 and 3
		var snare: float = 0.0
		if beat_i % 2 == 1 and beat_frac < 0.22:
			var s_env: float = exp(-beat_frac * 24.0)
			snare = rng.randf_range(-1.0, 1.0) * s_env * (0.16 if hype else 0.09)

		# Subtle hi-hat on off-eighths
		var hat: float = 0.0
		if hype and eighth_frac < 0.08 and (int(beat_f * 2.0) % 2 == 1):
			hat = rng.randf_range(-1.0, 1.0) * exp(-eighth_frac * 55.0) * 0.07

		buf[i] = clampf((pad + bass + arp + kick + snare + hat) * 0.65, -0.95, 0.95)
	return _make_wav(buf, true)


func _synth_coil_loop() -> AudioStreamWAV:
	# Realistic vaping coil crackle + warm airflow hiss
	var n: int = int(1.2 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var lp: float = 0.0
	var pop_env: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.72 + white * 0.28
		var hiss: float = (white - lp) * 0.35 + lp * 0.25
		if rng.randf() < 0.008:
			pop_env = rng.randf_range(0.45, 0.95)
		pop_env *= 0.92
		var crackle: float = rng.randf_range(-1.0, 1.0) * pop_env * 0.55
		var hum: float = sin(TAU * 135.0 * t) * 0.09 + sin(TAU * 270.0 * t) * 0.05
		buf[i] = clampf(hiss + crackle + hum, -0.95, 0.95)
	return _make_wav(buf, true)


func _synth_whoosh(dur: float, start_f: float, end_f: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var lp: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var env: float = sin(PI * p) * exp(-p * 1.4)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * lerpf(0.75, 0.94, p) + white * lerpf(0.25, 0.06, p)
		var sub: float = sin(TAU * lerpf(start_f, end_f, p) * float(i) / float(SAMPLE_RATE)) * 0.28
		buf[i] = clampf((lp * 0.85 + sub) * env, -0.95, 0.95)
	return _make_wav(buf)


func _synth_o_ring() -> AudioStreamWAV:
	# Bouncy resonant bubble-pop + airy puff
	var dur := 0.22
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	var phase: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var f: float = lerpf(185.0, 560.0, pow(p, 0.55))
		phase += TAU * f / float(SAMPLE_RATE)
		var pop: float = sin(phase) * exp(-p * 7.5) * 0.65
		var air: float = rng.randf_range(-1.0, 1.0) * exp(-p * 11.0) * 0.24
		buf[i] = clampf(pop + air, -0.95, 0.95)
	return _make_wav(buf)


func _synth_ghost_snap() -> AudioStreamWAV:
	var dur := 0.34
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var f: float = lerpf(240.0, 1180.0, p * p)
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = pow(sin(PI * p), 0.7)
		var shimmer: float = sin(TAU * 1320.0 * float(i) / float(SAMPLE_RATE)) * maxf(0.0, p - 0.55) * 0.6
		buf[i] = clampf((sin(phase) * 0.55 + shimmer) * env, -0.95, 0.95)
	return _make_wav(buf)


func _synth_jellyfish() -> AudioStreamWAV:
	var dur := 0.52
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var wob: float = sin(TAU * 9.0 * t) * 65.0
		var f: float = lerpf(260.0, 680.0, p) + wob
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = sin(PI * p) * exp(-p * 0.9)
		buf[i] = clampf((sin(phase) * 0.5 + sin(phase * 1.5) * 0.25) * env, -0.95, 0.95)
	return _make_wav(buf)


func _synth_dragon() -> AudioStreamWAV:
	var dur := 0.68
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var lp: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = smoothstep(0.0, 0.08, p) * exp(-p * 2.2)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.68 + white * 0.32
		var roar: float = sin(TAU * lerpf(130.0, 52.0, p) * t) * 0.55
		buf[i] = clampf((lp * 0.72 + roar) * env, -0.95, 0.95)
	return _make_wav(buf)


func _synth_tornado() -> AudioStreamWAV:
	var dur := 0.62
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * p)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.78 + white * 0.22
		var swirl_f: float = 220.0 + 540.0 * p + sin(TAU * 12.0 * t) * 90.0
		phase += TAU * swirl_f / float(SAMPLE_RATE)
		buf[i] = clampf((lp * 0.55 + sin(phase) * 0.35) * env, -0.95, 0.95)
	return _make_wav(buf)


func _synth_nova() -> AudioStreamWAV:
	var dur := 1.15
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	var chord := [261.63, 329.63, 392.0, 523.25, 659.25, 1046.5]
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var boom: float = sin(TAU * lerpf(145.0, 38.0, pow(p, 0.45)) * t) * exp(-p * 3.2) * 0.55
		var brass: float = 0.0
		for f in chord:
			brass += sin(TAU * float(f) * t) * 0.14
		brass *= smoothstep(0.0, 0.06, p) * exp(-p * 1.9)
		var crowd: float = rng.randf_range(-1.0, 1.0) * smoothstep(0.05, 0.25, p) * exp(-p * 1.5) * 0.16
		buf[i] = clampf(boom + brass + crowd, -0.95, 0.95)
	return _make_wav(buf)


func _synth_cough() -> AudioStreamWAV:
	var dur := 0.48
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		# Two comedic cough barks
		var b1: float = exp(-pow((p - 0.18) * 14.0, 2.0))
		var b2: float = exp(-pow((p - 0.56) * 12.0, 2.0))
		var env: float = b1 + b2 * 0.85
		var rasp: float = rng.randf_range(-1.0, 1.0) * 0.45 + sin(TAU * lerpf(210.0, 110.0, p) * t) * 0.45
		buf[i] = clampf(rasp * env, -0.95, 0.95)
	return _make_wav(buf)


func _synth_chime(notes: Array, dur: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var step: float = dur / float(maxi(notes.size(), 1))
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var val: float = 0.0
		for idx in range(notes.size()):
			var local_t: float = t - float(idx) * step * 0.65
			if local_t >= 0.0:
				var f: float = float(notes[idx])
				var env: float = exp(-local_t * 9.0)
				val += (sin(TAU * f * local_t) * 0.65 + sin(TAU * f * 2.0 * local_t) * 0.25) * env
		buf[i] = clampf(val * 0.42, -0.95, 0.95)
	return _make_wav(buf)


func _synth_click() -> AudioStreamWAV:
	var dur := 0.055
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		buf[i] = sin(TAU * lerpf(880.0, 440.0, p) * t) * exp(-p * 18.0) * 0.45
	return _make_wav(buf)


func _synth_lose() -> AudioStreamWAV:
	var dur := 0.72
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [311.13, 293.66, 277.18, 246.94]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = float(i) / float(n)
		var idx: int = mini(int(p * float(notes.size())), notes.size() - 1)
		var f: float = float(notes[idx])
		var env: float = exp(-fmod(p * float(notes.size()), 1.0) * 2.6) * (1.0 - p * 0.25)
		buf[i] = clampf((sin(TAU * f * t) * 0.55 + sin(TAU * f * 2.0 * t) * 0.2) * env * 0.6, -0.95, 0.95)
	return _make_wav(buf)
