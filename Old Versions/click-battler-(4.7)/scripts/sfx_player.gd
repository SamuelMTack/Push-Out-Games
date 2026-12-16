extends Node
## Procedural 16-bit AudioStreamWAV synthesizer for Click Battler.
## Zero external audio dependencies — works seamlessly on Desktop & HTML5 Web exports!
## Synthesizes Osu!-style percussive hit clacks, blazing sword slashes, metallic shield
## blocks, electric Perfect Parry chimes, resonant golden Counter ripostes, Villain
## telegraph warning glints, guard-break thuds, and KO fanfares.

const MIX_RATE := 22050
const VOICE_COUNT := 16

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_attack_hit: AudioStreamWAV
var _snd_attack_perfect: AudioStreamWAV
var _snd_block_good: AudioStreamWAV
var _snd_block_parry: AudioStreamWAV
var _snd_counter_hit: AudioStreamWAV
var _snd_counter_perfect: AudioStreamWAV
var _snd_telegraph: AudioStreamWAV
var _snd_miss: AudioStreamWAV
var _snd_hero_hurt: AudioStreamWAV
var _snd_ko_fanfare: AudioStreamWAV
var _snd_defeat: AudioStreamWAV
var _snd_perk: AudioStreamWAV
var _snd_ui: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_attack_hit = _build_sword_slash(220.0, 0.12, 0.30, false)
	_snd_attack_perfect = _build_sword_slash(290.0, 0.18, 0.34, true)
	_snd_block_good = _build_shield_clang(420.0, 0.17, 0.30, false)
	_snd_block_parry = _build_shield_clang(660.0, 0.34, 0.36, true)
	_snd_counter_hit = _build_counter_riposte(0.32, 0.34, false)
	_snd_counter_perfect = _build_counter_riposte(0.46, 0.38, true)
	_snd_telegraph = _build_telegraph_ping(0.11, 0.22)
	_snd_miss = _build_miss_thud(0.12, 0.24)
	_snd_hero_hurt = _build_hero_hurt(0.24, 0.34)
	_snd_ko_fanfare = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.50]), 0.045, 0.72, 0.28)
	_snd_defeat = _build_arpeggio(PackedFloat32Array([349.23, 311.13, 261.63, 196.0]), 0.085, 0.75, 0.26)
	_snd_perk = _build_arpeggio(PackedFloat32Array([587.33, 880.0, 1174.66]), 0.036, 0.34, 0.24)
	_snd_ui = _build_tone_glide(560.0, 880.0, 0.035, 0.16)


func play_attack(is_perfect: bool, combo: int = 0) -> void:
	if not _can_play(&"attack", 24):
		return
	var pitch: float = clampf(0.95 + float(mini(combo, 24)) * 0.012 + randf_range(-0.02, 0.02), 0.90, 1.32)
	_play_clip(_snd_attack_perfect if is_perfect else _snd_attack_hit, 0.95, pitch)


func play_block(is_parry: bool) -> void:
	if not _can_play(&"block", 28):
		return
	_play_clip(_snd_block_parry if is_parry else _snd_block_good, 0.98, randf_range(0.97, 1.04))


func play_counter(is_perfect: bool) -> void:
	if not _can_play(&"counter", 35):
		return
	_play_clip(_snd_counter_perfect if is_perfect else _snd_counter_hit, 1.0, randf_range(0.98, 1.03))


func play_telegraph() -> void:
	if not _can_play(&"telegraph", 90):
		return
	_play_clip(_snd_telegraph, 0.72, randf_range(0.96, 1.06))


func play_miss() -> void:
	if not _can_play(&"miss", 45):
		return
	_play_clip(_snd_miss, 0.85, randf_range(0.92, 1.04))


func play_hero_hurt() -> void:
	if not _can_play(&"hurt", 80):
		return
	_play_clip(_snd_hero_hurt, 1.0, randf_range(0.94, 1.02))


func play_ko_fanfare() -> void:
	_play_clip(_snd_ko_fanfare, 0.96, 1.0)


func play_defeat() -> void:
	_play_clip(_snd_defeat, 0.92, 1.0)


func play_perk_select() -> void:
	_play_clip(_snd_perk, 0.88, 1.0)


func play_ui_click() -> void:
	if not _can_play(&"ui", 32):
		return
	_play_clip(_snd_ui, 0.75, randf_range(0.96, 1.05))


func _can_play(key: StringName, min_gap_ms: int) -> bool:
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_cooldowns_ms.get(key, -9999))
	if now - prev < min_gap_ms:
		return false
	_cooldowns_ms[key] = now
	return true


func _play_clip(clip: AudioStreamWAV, gain: float, pitch: float) -> void:
	if clip == null or not GameState.sound_enabled or GameState.sfx_volume <= 0.01:
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stream = clip
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = linear_to_db(clampf(gain * GameState.sfx_volume, 0.001, 1.0))
	p.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_sword_slash(base_freq: float, dur: float, amp: float, is_perfect: bool) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4102 if is_perfect else 2108
	var noise_lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env_punch: float = exp(-t * 36.0)
		var env_whoosh: float = sin(minf(1.0, t / (dur * 0.25)) * PI * 0.5) * exp(-t * 16.0)
		var freq: float = lerpf(base_freq * 2.1, base_freq * 0.62, minf(1.0, t * 14.0))
		phase += TAU * freq / float(MIX_RATE)
		var drum: float = sin(phase) * env_punch * 0.78
		var raw_n: float = rng.randf_range(-1.0, 1.0)
		noise_lp = lerpf(noise_lp, raw_n, 0.42)
		var slash: float = (raw_n - noise_lp * 0.45) * env_whoosh * 0.58
		var ring: float = 0.0
		if is_perfect:
			ring = (sin(TAU * 1318.5 * t) * 0.45 + sin(TAU * 1975.5 * t) * 0.30) * exp(-t * 15.0)
		buf[i] = clampf((drum + slash + ring) * amp, -1.0, 1.0)
	return _make_wav(buf)


func _build_shield_clang(base_freq: float, dur: float, amp: float, is_parry: bool) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711 if is_parry else 5510
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var strike: float = exp(-t * 48.0) * (sin(TAU * 150.0 * t) * 0.65 + rng.randf_range(-0.5, 0.5))
		var metallic: float = (
			sin(TAU * base_freq * t) * 0.55
			+ sin(TAU * base_freq * 1.498 * t) * 0.38
			+ sin(TAU * base_freq * 2.756 * t) * 0.25
		) * exp(-t * (8.5 if is_parry else 18.0))
		var shimmer: float = 0.0
		if is_parry:
			shimmer = (
				sin(TAU * 1567.98 * t) * 0.36
				+ sin(TAU * 2093.0 * t) * 0.28
			) * exp(-t * 7.2) * (1.0 - exp(-t * 90.0))
		buf[i] = clampf((strike * 0.55 + metallic * 0.72 + shimmer) * amp, -1.0, 1.0)
	return _make_wav(buf)


func _build_counter_riposte(dur: float, amp: float, is_perfect: bool) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9901
	var chord: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1567.98]) if is_perfect else PackedFloat32Array([440.0, 554.37, 659.25, 880.0])
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var sub: float = sin(TAU * lerpf(165.0, 52.0, minf(1.0, t * 7.0)) * t) * exp(-t * 14.0) * 0.85
		var crack: float = rng.randf_range(-1.0, 1.0) * exp(-t * 42.0) * 0.55
		var harm: float = 0.0
		for j in range(chord.size()):
			var delay: float = float(j) * 0.016
			if t >= delay:
				var lt: float = t - delay
				harm += sin(TAU * chord[j] * lt) * exp(-lt * 6.5) * (0.28 / sqrt(float(j + 1)))
		buf[i] = clampf((sub + crack + harm * 1.15) * amp, -1.0, 1.0)
	return _make_wav(buf)


func _build_telegraph_ping(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var p: float = t / maxf(0.001, dur)
		var freq: float = lerpf(880.0, 1480.0, p)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(minf(1.0, p * 4.0) * PI * 0.5) * exp(-t * 24.0)
		buf[i] = clampf((sin(phase) * 0.72 + sin(phase * 2.0) * 0.25) * env * amp, -1.0, 1.0)
	return _make_wav(buf)


func _build_miss_thud(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(150.0, 74.0, minf(1.0, t / dur))
		phase += TAU * freq / float(MIX_RATE)
		buf[i] = clampf(sin(phase) * exp(-t * 22.0) * amp, -1.0, 1.0)
	return _make_wav(buf)


func _build_hero_hurt(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3301
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(130.0, 44.0, minf(1.0, t / dur))
		phase += TAU * freq / float(MIX_RATE)
		var body: float = tanh(sin(phase) * 1.9) * exp(-t * 11.0)
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 26.0) * 0.55
		buf[i] = clampf((body * 0.78 + grit) * amp, -1.0, 1.0)
	return _make_wav(buf)


func _build_arpeggio(freqs: PackedFloat32Array, step_s: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var s: float = 0.0
		for j in range(freqs.size()):
			var st: float = float(j) * step_s
			if t >= st:
				var lt: float = t - st
				var env: float = (1.0 - exp(-lt * 110.0)) * exp(-lt * 5.2)
				s += (sin(TAU * freqs[j] * lt) * 0.72 + sin(TAU * freqs[j] * 2.0 * lt) * 0.22) * env
		buf[i] = clampf(s * (amp / maxf(1.0, sqrt(float(freqs.size())))), -1.0, 1.0)
	return _make_wav(buf)


func _build_tone_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(float(MIX_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var p: float = t / maxf(0.001, dur)
		phase += TAU * lerpf(f0, f1, p) / float(MIX_RATE)
		buf[i] = clampf(sin(phase) * (1.0 - p) * amp, -1.0, 1.0)
	return _make_wav(buf)
