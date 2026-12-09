extends Node
## Procedural Web/Desktop-safe sound synthesizer for SandFall using AudioStreamWAV.
## Zero external audio dependencies; carefully rate-limited so dense physics reactions
## stay musical, crisp, and warm without clipping.

const MIX_RATE := 22050
const VOICE_COUNT := 16

var _players: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_ui: AudioStreamWAV
var _snd_sand: AudioStreamWAV
var _snd_water: AudioStreamWAV
var _snd_fire: AudioStreamWAV
var _snd_sizzle: AudioStreamWAV
var _snd_fuse: AudioStreamWAV
var _snd_whoosh: AudioStreamWAV
var _snd_firework: AudioStreamWAV
var _snd_crackle: AudioStreamWAV
var _snd_boom: AudioStreamWAV
var _snd_pop: AudioStreamWAV
var _snd_zap: AudioStreamWAV
var _snd_sprout: AudioStreamWAV
var _snd_freeze: AudioStreamWAV
var _snd_discover: AudioStreamWAV
var _snd_victory: AudioStreamWAV
var _snd_snapshot: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_snd_ui = _build_tone_glide(640.0, 960.0, 0.036, 0.14)
	_snd_sand = _build_filtered_noise(0.055, 0.09, 0.55, 11)
	_snd_water = _build_tone_glide(420.0, 760.0, 0.048, 0.11)
	_snd_fire = _build_filtered_noise(0.085, 0.11, 0.24, 29)
	_snd_sizzle = _build_filtered_noise(0.11, 0.13, 0.72, 47)
	_snd_fuse = _build_filtered_noise(0.045, 0.12, 0.85, 61)
	_snd_whoosh = _build_whoosh(0.28, 0.16)
	_snd_firework = _build_firework_burst(0.52, 0.26)
	_snd_crackle = _build_filtered_noise(0.075, 0.18, 0.78, 83)
	_snd_boom = _build_explosion(0.62, 0.34)
	_snd_pop = _build_explosion(0.18, 0.24)
	_snd_zap = _build_electric_zap(0.19, 0.22)
	_snd_sprout = _build_tone_glide(490.0, 740.0, 0.065, 0.12)
	_snd_freeze = _build_arpeggio(PackedFloat32Array([1318.5, 1760.0, 2093.0]), 0.018, 0.16, 0.12)
	_snd_discover = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51]), 0.045, 0.52, 0.22)
	_snd_victory = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98]), 0.055, 0.74, 0.25)
	_snd_snapshot = _build_arpeggio(PackedFloat32Array([880.0, 1174.66]), 0.025, 0.14, 0.16)


func play_ui() -> void:
	_play_throttled("ui", _snd_ui, 30, -10.5, randf_range(0.96, 1.05))


func play_discover() -> void:
	_play_throttled("discover", _snd_discover, 180, -4.0, 1.0)


func play_victory() -> void:
	_play_throttled("victory", _snd_victory, 300, -2.5, 1.0)


func play_snapshot() -> void:
	_play_throttled("snapshot", _snd_snapshot, 100, -7.0, 1.0)


func play_sim_event(kind: String, intensity: float = 1.0) -> void:
	var att: float = clampf(intensity, 0.35, 1.3)
	match kind:
		"sand":
			_play_throttled("sand", _snd_sand, 75, -18.0 + att * 2.0, randf_range(0.86, 1.24))
		"water":
			_play_throttled("water", _snd_water, 85, -18.5 + att * 2.5, randf_range(0.82, 1.32))
		"fire":
			_play_throttled("fire", _snd_fire, 110, -16.5 + att * 2.0, randf_range(0.85, 1.18))
		"sizzle":
			_play_throttled("sizzle", _snd_sizzle, 95, -14.5 + att * 3.0, randf_range(0.90, 1.22))
		"fuse":
			_play_throttled("fuse", _snd_fuse, 75, -15.5 + att * 2.5, randf_range(0.94, 1.28))
		"whoosh":
			_play_throttled("whoosh", _snd_whoosh, 110, -10.0 + att * 2.0, randf_range(0.88, 1.18))
		"firework":
			_play_throttled("firework", _snd_firework, 85, -5.0 + att * 1.5, randf_range(0.86, 1.16))
		"crackle":
			_play_throttled("crackle", _snd_crackle, 65, -11.5, randf_range(0.85, 1.38))
		"boom":
			_play_throttled("boom", _snd_boom, 105, -3.5 + minf(2.0, att * 1.5), randf_range(0.82, 1.08))
		"pop":
			_play_throttled("pop", _snd_pop, 65, -9.5 + att * 2.0, randf_range(0.90, 1.26))
		"zap":
			_play_throttled("zap", _snd_zap, 80, -7.5, randf_range(0.88, 1.18))
		"sprout":
			_play_throttled("sprout", _snd_sprout, 150, -16.0, randf_range(0.90, 1.26))
		"freeze":
			_play_throttled("freeze", _snd_freeze, 140, -14.0, randf_range(0.92, 1.16))


func _play_throttled(key: String, stream: AudioStreamWAV, min_ms: int, base_db: float, pitch: float) -> void:
	if stream == null or not GameState.sound_enabled or GameState.sfx_volume <= 0.01:
		return
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_cooldowns_ms.get(key, -99999))
	if now - prev < min_ms:
		return
	_cooldowns_ms[key] = now

	var vol_offset: float = linear_to_db(clampf(GameState.sfx_volume, 0.02, 1.0))
	var p: AudioStreamPlayer = _players[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _players.size()
	p.stop()
	p.stream = stream
	p.volume_db = base_db + vol_offset
	p.pitch_scale = clampf(pitch, 0.55, 1.85)
	p.play()


func _pack_pcm16(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var s: float = clampf(samples[i], -1.0, 1.0)
		var v: int = int(round(s * 32767.0))
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_tone_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.65))
		ph += TAU * freq / float(MIX_RATE)
		var env: float = minf(1.0, t * 30.0) * pow(1.0 - t, 1.7)
		out[i] = (sin(ph) * 0.82 + sin(ph * 2.0) * 0.18) * env * amp
	return _pack_pcm16(out)


func _build_filtered_noise(dur: float, amp: float, brightness: float, seed_val: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp: float = 0.0
	var prev_raw: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var raw: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, clampf(0.12 + brightness * 0.55, 0.05, 0.95))
		var hp: float = raw - prev_raw * 0.72
		prev_raw = raw
		var sig: float = lerpf(lp, hp, brightness * 0.75)
		var env: float = minf(1.0, t * 24.0) * pow(1.0 - t, 1.45)
		out[i] = sig * env * amp
	return _pack_pcm16(out)


func _build_whoosh(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 109
	var ph: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(520.0, 1480.0, pow(t, 0.8))
		ph += TAU * freq / float(MIX_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.25 + t * 0.45)
		var env: float = sin(t * PI) * pow(1.0 - t, 0.5)
		out[i] = (lp * 0.72 + sin(ph) * 0.28) * env * amp
	return _pack_pcm16(out)


func _build_firework_burst(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 211
	var ph: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var thump_f: float = lerpf(165.0, 42.0, pow(t, 0.35))
		ph += TAU * thump_f / float(MIX_RATE)
		var thump: float = sin(ph) * exp(-t * 14.0) * 0.85
		var raw: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, lerpf(0.75, 0.18, t))
		var burst_noise: float = lp * exp(-t * 6.5) * 0.75
		# Sparkling crackle ticks in the second half!
		var crack: float = 0.0
		if t > 0.14 and rng.randf() < 0.018 * (1.0 - t):
			crack = rng.randf_range(-1.0, 1.0) * 0.9
		var chime: float = sin(TAU * 1568.0 * float(i) / float(MIX_RATE)) * exp(-t * 8.5) * 0.08
		out[i] = (thump + burst_noise + crack + chime) * amp
	return _pack_pcm16(out)


func _build_explosion(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(dur * 500.0) + 17
	var ph: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(130.0, 28.0, pow(t, 0.42))
		ph += TAU * freq / float(MIX_RATE)
		var raw: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, lerpf(0.68, 0.09, pow(t, 0.6)))
		var env: float = minf(1.0, t * 80.0) * pow(1.0 - t, 1.85)
		out[i] = (sin(ph) * 0.62 + lp * 0.88) * env * amp
	return _pack_pcm16(out)


func _build_electric_zap(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 337
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(920.0, 210.0, t) + rng.randf_range(-180.0, 180.0)
		ph += TAU * freq / float(MIX_RATE)
		var saw: float = 2.0 * (fmod(ph / TAU, 1.0) - 0.5)
		var env: float = minf(1.0, t * 65.0) * pow(1.0 - t, 1.5)
		out[i] = (saw * 0.55 + rng.randf_range(-0.45, 0.45)) * env * amp
	return _pack_pcm16(out)


func _build_arpeggio(freqs: PackedFloat32Array, step_s: float, total_dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(total_dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for ni in range(freqs.size()):
		var start_s: float = float(ni) * step_s
		var start_i: int = int(start_s * MIX_RATE)
		var f: float = freqs[ni]
		var nd: float = maxf(0.08, total_dur - start_s)
		var nn: int = mini(n - start_i, int(nd * MIX_RATE))
		for j in range(nn):
			var lt: float = float(j) / float(maxi(1, nn))
			var env: float = minf(1.0, lt * 36.0) * pow(1.0 - lt, 1.85)
			var ph: float = TAU * f * float(j) / float(MIX_RATE)
			var s: float = (sin(ph) * 0.74 + sin(ph * 2.0) * 0.18 + sin(ph * 3.0) * 0.08) * env
			out[start_i + j] += s * amp / sqrt(float(maxi(1, freqs.size())) * 0.65)
	return _pack_pcm16(out)
