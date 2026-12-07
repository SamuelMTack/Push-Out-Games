extends Node
## Procedural Web/Desktop-safe sound effects engine using AudioStreamWAV.
## Zero external audio dependencies; respects GameState.sound_enabled.

const MIX_RATE := 22050
const VOICE_COUNT := 14

var _players: Array[AudioStreamPlayer] = []
var _voice_cursor: int = 0

var _snd_ui: AudioStreamWAV
var _snd_scrape_a: AudioStreamWAV
var _snd_scrape_b: AudioStreamWAV
var _snd_scrape_c: AudioStreamWAV
var _snd_glint: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_cant_afford: AudioStreamWAV
var _snd_sharpen: AudioStreamWAV
var _snd_overheat: AudioStreamWAV
var _snd_milestone_1: AudioStreamWAV
var _snd_milestone_2: AudioStreamWAV
var _snd_milestone_3: AudioStreamWAV
var _snd_peel: AudioStreamWAV
var _snd_complete: AudioStreamWAV
var _snd_refoil: AudioStreamWAV

var _scrape_variant: int = 0


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_snd_ui = _build_glide(560.0, 790.0, 0.038, 0.14)
	_snd_scrape_a = _build_foil_scrape(101, 0.058, 0.24)
	_snd_scrape_b = _build_foil_scrape(202, 0.054, 0.23)
	_snd_scrape_c = _build_foil_scrape(303, 0.062, 0.25)
	_snd_glint = _build_arpeggio(PackedFloat32Array([880.0, 1174.66, 1567.98, 2093.0]), 0.028, 0.34, 0.20)
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 1046.50]), 0.042, 0.30, 0.22)
	_snd_cant_afford = _build_glide(210.0, 140.0, 0.095, 0.16)
	_snd_sharpen = _build_metallic_ring(1480.0, 2217.0, 0.09, 0.16)
	_snd_overheat = _build_glide(320.0, 130.0, 0.22, 0.20)
	_snd_milestone_1 = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99]), 0.055, 0.42, 0.20)
	_snd_milestone_2 = _build_arpeggio(PackedFloat32Array([587.33, 739.99, 880.0, 1174.66]), 0.050, 0.46, 0.21)
	_snd_milestone_3 = _build_arpeggio(PackedFloat32Array([659.25, 830.61, 987.77, 1318.51]), 0.048, 0.50, 0.22)
	_snd_peel = _build_peel_swoosh(0.55, 0.24)
	_snd_complete = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.50, 1318.51, 1567.98, 2093.0]), 0.068, 0.85, 0.23)
	_snd_refoil = _build_peel_swoosh(0.28, 0.18)


func play_ui_click() -> void:
	_play(_snd_ui, -8.0, randf_range(0.97, 1.04))


func play_scrape_tick(intensity: float = 0.7, pitch_boost: float = 1.0) -> void:
	var stream: AudioStreamWAV = _snd_scrape_a
	match _scrape_variant % 3:
		1:
			stream = _snd_scrape_b
		2:
			stream = _snd_scrape_c
	_scrape_variant += 1
	var vol_db: float = lerpf(-20.0, -11.5, clampf(intensity, 0.0, 1.0))
	var pitch: float = clampf(pitch_boost, 0.75, 1.45) * randf_range(0.90, 1.12)
	_play(stream, vol_db, pitch)


func play_glint_pop(streak: float = 1.0) -> void:
	var pitch: float = clampf(0.96 + (streak - 1.0) * 0.14, 0.95, 1.32)
	_play(_snd_glint, -3.5, pitch)


func play_upgrade() -> void:
	_play(_snd_upgrade, -4.0, randf_range(0.98, 1.04))


func play_cant_afford() -> void:
	_play(_snd_cant_afford, -8.5, 1.0)


func play_sharpen() -> void:
	_play(_snd_sharpen, -7.5, randf_range(0.95, 1.08))


func play_overheat() -> void:
	_play(_snd_overheat, -7.0, 1.0)


func play_milestone(index: int) -> void:
	match index:
		0:
			_play(_snd_milestone_1, -3.5, 1.0)
		1:
			_play(_snd_milestone_2, -3.0, 1.0)
		_:
			_play(_snd_milestone_3, -2.5, 1.0)


func play_peel_sweep() -> void:
	_play(_snd_peel, -5.0, 1.0)


func play_photo_complete() -> void:
	_play(_snd_complete, -1.8, 1.0)


func play_refoil() -> void:
	_play(_snd_refoil, -6.5, 1.25)


func _play(stream: AudioStreamWAV, volume_db: float, pitch_scale: float) -> void:
	if stream == null or not GameState.sound_enabled:
		return
	var player: AudioStreamPlayer = _players[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % _players.size()
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var s: float = clampf(samples[i], -1.0, 1.0)
		var v: int = int(roundf(s * 32767.0))
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _build_glide(f0: float, f1: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = minf(1.0, t / 0.12) * pow(1.0 - t, 1.6)
		samples[i] = sin(phase) * env * amp
	return _make_wav(samples)


func _build_foil_scrape(seed_val: int, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp_fast: float = 0.0
	var lp_slow: float = 0.0
	var grit_phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var white: float = rng.randf_range(-1.0, 1.0)
		# Crisp band-pass difference approximates coin dragging over matte metallic latex foil
		lp_fast = lerpf(lp_fast, white, 0.56)
		lp_slow = lerpf(lp_slow, white, 0.16)
		var band: float = lp_fast - lp_slow
		grit_phase += TAU * lerpf(1650.0, 2600.0, t) / float(MIX_RATE)
		var micro_shimmer: float = sin(grit_phase) * 0.08 * (0.5 + 0.5 * absf(white))
		var env: float = sin(PI * t) * (1.0 - t * 0.25)
		samples[i] = (band * 1.45 + micro_shimmer) * env * amp
	return _make_wav(samples)


func _build_metallic_ring(f0: float, f1: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lp: float = 0.0
	for i in range(count):
		var sec: float = float(i) / float(MIX_RATE)
		var t: float = sec / maxf(0.001, duration)
		var freq: float = lerpf(f0, f1, t)
		var tone: float = sin(TAU * freq * sec) * 0.65 + sin(TAU * freq * 1.48 * sec) * 0.35
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.45)
		var env: float = minf(1.0, t / 0.08) * exp(-t * 4.5)
		samples[i] = (tone * 0.72 + lp * 0.28) * env * amp
	return _make_wav(samples)


func _build_arpeggio(freqs: PackedFloat32Array, step_sec: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var sec: float = float(i) / float(MIX_RATE)
		var mix: float = 0.0
		for n_idx in range(freqs.size()):
			var local_t: float = sec - float(n_idx) * step_sec
			if local_t < 0.0:
				continue
			var f: float = freqs[n_idx]
			var env: float = minf(1.0, local_t / 0.006) * exp(-local_t * 6.8)
			var bell: float = sin(TAU * f * local_t) * 0.72 + sin(TAU * f * 2.0 * local_t) * 0.22 + sin(TAU * f * 3.0 * local_t) * 0.06
			mix += bell * env
		samples[i] = clampf(mix * amp / maxf(1.0, sqrt(float(freqs.size()) * 0.65)), -1.0, 1.0)
	return _make_wav(samples)


func _build_peel_swoosh(duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var lp_a: float = 0.0
	var lp_b: float = 0.0
	var shimmer_phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var white: float = rng.randf_range(-1.0, 1.0)
		var cutoff: float = lerpf(0.18, 0.62, sin(PI * t))
		lp_a = lerpf(lp_a, white, cutoff)
		lp_b = lerpf(lp_b, white, cutoff * 0.35)
		shimmer_phase += TAU * lerpf(520.0, 1760.0, t) / float(MIX_RATE)
		var env: float = pow(sin(PI * t), 0.85)
		samples[i] = ((lp_a - lp_b) * 1.4 + sin(shimmer_phase) * 0.14) * env * amp
	return _make_wav(samples)
