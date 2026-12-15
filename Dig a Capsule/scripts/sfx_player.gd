extends Node
## Procedural 16-bit AudioStreamWAV synthesizer for Dig a Capsule.
## Zero external audio dependencies — synthesizes soil scoops, stone scrapes, metallic clinks,
## falling sand cascades, boulder thuds, 6-tier coin chimes, capsule pops, reveal fanfares,
## seismic shockwaves, and forge upgrade sounds.

const MIX_RATE := 22050
const VOICE_COUNT := 18

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_dig_dirt: AudioStreamWAV
var _snd_dig_rock: AudioStreamWAV
var _snd_dig_clink: AudioStreamWAV
var _snd_sand_fall: AudioStreamWAV
var _snd_boulder_thud: AudioStreamWAV
var _snd_boulder_break: AudioStreamWAV
var _snd_coin_pop: AudioStreamWAV
var _snd_coin_bounce: AudioStreamWAV
var _snd_coin_collect: AudioStreamWAV
var _snd_coin_rare: AudioStreamWAV
var _snd_capsule_free: AudioStreamWAV
var _snd_capsule_crack: AudioStreamWAV
var _snd_shockwave: AudioStreamWAV
var _snd_radar: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_shovel_tier: AudioStreamWAV
var _snd_cant_afford: AudioStreamWAV
var _snd_ui: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_dig_dirt = _build_dirt_scoop(0.085, 0.24)
	_snd_dig_rock = _build_rock_chip(0.075, 0.25)
	_snd_dig_clink = _build_metallic_ping(1180.0, 1680.0, 0.09, 0.20)
	_snd_sand_fall = _build_sand_shimmer(0.11, 0.14)
	_snd_boulder_thud = _build_thud(120.0, 42.0, 0.19, 0.34)
	_snd_boulder_break = _build_rock_shatter(0.24, 0.30)
	_snd_coin_pop = _build_pop(420.0, 880.0, 0.085, 0.20)
	_snd_coin_bounce = _build_metallic_ping(1620.0, 1480.0, 0.055, 0.12)
	_snd_coin_collect = _build_coin_bell(880.0, 1320.0, 0.15, 0.26)
	_snd_coin_rare = _build_arpeggio(PackedFloat32Array([783.99, 1046.5, 1318.51, 1567.98]), 0.028, 0.34, 0.26)
	_snd_capsule_free = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51]), 0.042, 0.56, 0.28)
	_snd_capsule_crack = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 987.77, 1046.5, 1318.51, 1567.98]), 0.048, 0.88, 0.30)
	_snd_shockwave = _build_shockwave(0.45, 0.36)
	_snd_radar = _build_glide(920.0, 1260.0, 0.16, 0.16)
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 987.77]), 0.032, 0.24, 0.24)
	_snd_shovel_tier = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.5]), 0.045, 0.58, 0.28)
	_snd_cant_afford = _build_glide(240.0, 165.0, 0.11, 0.18)
	_snd_ui = _build_glide(520.0, 760.0, 0.036, 0.14)


func play_dig_dirt() -> void:
	if _can_play(&"dig_dirt", 52):
		_play_clip(_snd_dig_dirt, 0.72, randf_range(0.86, 1.18))


func play_dig_rock() -> void:
	if _can_play(&"dig_rock", 58):
		_play_clip(_snd_dig_rock, 0.76, randf_range(0.84, 1.16))


func play_dig_clink() -> void:
	if _can_play(&"dig_clink", 110):
		_play_clip(_snd_dig_clink, 0.65, randf_range(0.92, 1.14))


func play_sand_fall() -> void:
	if _can_play(&"sand", 140):
		_play_clip(_snd_sand_fall, 0.45, randf_range(0.88, 1.18))


func play_boulder_thud(impact_strength: float = 1.0) -> void:
	if _can_play(&"boulder_thud", 85):
		var gain: float = clampf(0.45 + impact_strength * 0.45, 0.35, 0.95)
		_play_clip(_snd_boulder_thud, gain, randf_range(0.86, 1.08))


func play_boulder_break() -> void:
	if _can_play(&"boulder_break", 90):
		_play_clip(_snd_boulder_break, 0.88, randf_range(0.90, 1.10))


func play_coin_pop() -> void:
	if _can_play(&"coin_pop", 38):
		_play_clip(_snd_coin_pop, 0.65, randf_range(0.92, 1.16))


func play_coin_bounce(tier: int = 0) -> void:
	if _can_play(&"coin_bounce", 65):
		var pitch: float = 0.88 + float(tier) * 0.07 + randf_range(-0.04, 0.04)
		_play_clip(_snd_coin_bounce, 0.42, pitch)


func play_coin_collect(tier: int = 0, streak: int = 1) -> void:
	if _can_play(&"coin_collect", 32):
		var streak_lift: float = minf(float(maxi(0, streak - 1)) * 0.032, 0.38)
		var base_pitch: float = 0.84 + float(tier) * 0.075 + streak_lift
		if tier >= 3:
			_play_clip(_snd_coin_rare, 0.82, clampf(base_pitch * 0.88, 0.82, 1.48))
		else:
			_play_clip(_snd_coin_collect, 0.78, clampf(base_pitch, 0.80, 1.55))


func play_capsule_free() -> void:
	_play_clip(_snd_capsule_free, 0.94, 1.0)


func play_capsule_crack() -> void:
	_play_clip(_snd_capsule_crack, 0.98, 1.0)


func play_shockwave() -> void:
	_play_clip(_snd_shockwave, 0.96, randf_range(0.95, 1.05))


func play_radar_ping() -> void:
	if _can_play(&"radar", 260):
		_play_clip(_snd_radar, 0.60, randf_range(0.96, 1.08))


func play_upgrade() -> void:
	if _can_play(&"upgrade", 45):
		_play_clip(_snd_upgrade, 0.82, randf_range(0.96, 1.08))


func play_shovel_tier() -> void:
	_play_clip(_snd_shovel_tier, 0.95, 1.0)


func play_cant_afford() -> void:
	if _can_play(&"cant", 110):
		_play_clip(_snd_cant_afford, 0.65, 1.0)


func play_ui_click() -> void:
	if _can_play(&"ui", 32):
		_play_clip(_snd_ui, 0.65, randf_range(0.96, 1.06))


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
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(clampf(gain * GameState.sfx_volume, 0.001, 1.2))
	p.play()


func _pack_samples(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_dirt_scoop(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_val: int = 271828
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		lp = lp * 0.72 + noise * 0.28
		var freq: float = lerpf(170.0, 95.0, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(PI * minf(t * 3.5, 0.5)) * pow(1.0 - t, 1.45)
		buf[i] = clampf((lp * 0.95 + sin(phase) * 0.42), -1.0, 1.0) * env * amp
	return _pack_samples(buf)


func _build_rock_chip(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_val: int = 314159
	var prev: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		var hp: float = noise - prev * 0.55
		prev = noise
		phase += TAU * lerpf(560.0, 290.0, t) / float(MIX_RATE)
		var env: float = pow(1.0 - t, 2.2)
		buf[i] = clampf((hp * 0.62 + sin(phase) * 0.45), -1.0, 1.0) * env * amp
	return _pack_samples(buf)


func _build_sand_shimmer(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_val: int = 8675309
	var prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		var hp: float = noise - prev * 0.72
		prev = noise
		var env: float = sin(PI * t)
		buf[i] = clampf(hp * 0.65, -1.0, 1.0) * env * amp
	return _pack_samples(buf)


func _build_rock_shatter(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_val: int = 551133
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		phase += TAU * lerpf(190.0, 58.0, pow(t, 0.6)) / float(MIX_RATE)
		var burst: float = 1.0 + 0.35 * sin(t * 48.0)
		var env: float = pow(1.0 - t, 1.65)
		buf[i] = clampf((noise * 0.65 + sin(phase) * 0.55) * burst, -1.0, 1.0) * env * amp
	return _pack_samples(buf)


func _build_metallic_ping(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, t)
		p1 += TAU * freq / float(MIX_RATE)
		p2 += TAU * (freq * 2.41) / float(MIX_RATE)
		var env: float = pow(1.0 - t, 2.6)
		buf[i] = (sin(p1) * 0.68 + sin(p2) * 0.32) * env * amp
	return _pack_samples(buf)


func _build_coin_bell(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = f0 if t < 0.28 else f1
		p1 += TAU * freq / float(MIX_RATE)
		p2 += TAU * (freq * 2.0) / float(MIX_RATE)
		var env: float = minf(t * 28.0, 1.0) * pow(1.0 - t, 1.85)
		buf[i] = (sin(p1) * 0.76 + sin(p2) * 0.24) * env * amp
	return _pack_samples(buf)


func _build_shockwave(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var shimmer: float = 0.0
	var seed_val: int = 99991
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(145.0, 32.0, pow(t, 0.42))
		phase += TAU * freq / float(MIX_RATE)
		shimmer += TAU * lerpf(620.0, 1180.0, t) / float(MIX_RATE)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = ((float(seed_val % 2000) / 1000.0) - 1.0) * pow(1.0 - t, 2.8)
		var env: float = pow(1.0 - t, 1.25)
		buf[i] = clampf(sin(phase) * 0.72 + noise * 0.40 + sin(shimmer) * 0.14 * (1.0 - t), -1.0, 1.0) * env * amp
	return _pack_samples(buf)


func _build_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(PI * minf(t * 6.0, 0.5)) * pow(1.0 - t, 1.5)
		buf[i] = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env * amp
	return _pack_samples(buf)


func _build_pop(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.52))
		phase += TAU * freq / float(MIX_RATE)
		var env: float = pow(1.0 - t, 2.2)
		buf[i] = sin(phase) * env * amp
	return _pack_samples(buf)


func _build_thud(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var seed_val: int = 9001
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.45))
		phase += TAU * freq / float(MIX_RATE)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = ((float(seed_val % 2000) / 1000.0) - 1.0) * pow(1.0 - t, 3.8)
		var env: float = pow(1.0 - t, 1.6)
		buf[i] = clampf(sin(phase) * 0.82 + noise * 0.34, -1.0, 1.0) * env * amp
	return _pack_samples(buf)


func _build_arpeggio(freqs: PackedFloat32Array, step_sec: float, total_dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(total_dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for note_idx in range(freqs.size()):
		var start_i: int = int(float(note_idx) * step_sec * float(MIX_RATE))
		var freq: float = freqs[note_idx]
		var note_len: int = maxi(1, n - start_i)
		var phase: float = 0.0
		for j in range(note_len):
			var idx: int = start_i + j
			if idx >= n:
				break
			var t: float = float(j) / float(note_len)
			phase += TAU * freq / float(MIX_RATE)
			var env: float = minf(t * 16.0, 1.0) * pow(1.0 - t, 1.85)
			buf[idx] += (sin(phase) * 0.76 + sin(phase * 2.0) * 0.24) * env * amp * 0.70
	for i in range(n):
		buf[i] = clampf(buf[i], -0.95, 0.95)
	return _pack_samples(buf)
