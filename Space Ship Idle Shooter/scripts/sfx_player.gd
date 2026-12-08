extends Node
## Procedural Web/Desktop-safe sci-fi sound effects engine using AudioStreamWAV.
## Zero external audio dependencies; respects GameState.sound_enabled.

const MIX_RATE := 22050
const VOICE_COUNT := 16

var _players: Array[AudioStreamPlayer] = []
var _voice_cursor: int = 0
var _shot_cooldown_ms: int = 0
var _hit_cooldown_ms: int = 0

var _snd_ui: AudioStreamWAV
var _snd_pulse: AudioStreamWAV
var _snd_spread: AudioStreamWAV
var _snd_railgun: AudioStreamWAV
var _snd_nova: AudioStreamWAV
var _snd_missile: AudioStreamWAV
var _snd_tesla: AudioStreamWAV
var _snd_hit: AudioStreamWAV
var _snd_crit: AudioStreamWAV
var _snd_pop: AudioStreamWAV
var _snd_boss_kill: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_cant_afford: AudioStreamWAV
var _snd_weapon_unlock: AudioStreamWAV
var _snd_overdrive: AudioStreamWAV
var _snd_gallery_unlock: AudioStreamWAV
var _snd_wave_clear: AudioStreamWAV
var _snd_boss_warn: AudioStreamWAV


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_snd_ui = _build_glide(620.0, 920.0, 0.036, 0.14)
	_snd_pulse = _build_glide(960.0, 340.0, 0.055, 0.16)
	_snd_spread = _build_noise_glide(720.0, 260.0, 0.068, 0.17, 0.25)
	_snd_railgun = _build_harmonic_glide(1520.0, 180.0, 0.145, 0.22)
	_snd_nova = _build_noise_glide(420.0, 95.0, 0.16, 0.23, 0.35)
	_snd_missile = _build_noise_glide(520.0, 1080.0, 0.11, 0.16, 0.45)
	_snd_tesla = _build_zap(0.11, 0.20)
	_snd_hit = _build_glide(360.0, 180.0, 0.026, 0.11)
	_snd_crit = _build_arpeggio(PackedFloat32Array([1046.5, 1567.98]), 0.02, 0.11, 0.16)
	_snd_pop = _build_noise_glide(320.0, 68.0, 0.13, 0.21, 0.50)
	_snd_boss_kill = _build_boss_boom(0.62, 0.28)
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 1046.5]), 0.038, 0.28, 0.21)
	_snd_cant_afford = _build_glide(210.0, 130.0, 0.09, 0.15)
	_snd_weapon_unlock = _build_arpeggio(PackedFloat32Array([440.0, 554.37, 659.25, 880.0, 1108.73]), 0.048, 0.52, 0.23)
	_snd_overdrive = _build_arpeggio(PackedFloat32Array([392.0, 587.33, 783.99, 1174.66, 1567.98]), 0.04, 0.46, 0.23)
	_snd_gallery_unlock = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98, 2093.0]), 0.062, 0.88, 0.24)
	_snd_wave_clear = _build_arpeggio(PackedFloat32Array([587.33, 739.99, 880.0]), 0.045, 0.30, 0.18)
	_snd_boss_warn = _build_arpeggio(PackedFloat32Array([220.0, 185.0, 220.0, 164.81]), 0.11, 0.58, 0.20)


func play_ui_click() -> void:
	_play(_snd_ui, -9.0, randf_range(0.96, 1.05))


func play_shot(bullet_id: StringName, overdrive: bool = false, is_drone: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	var min_gap: int = 58 if is_drone else 42
	if now - _shot_cooldown_ms < min_gap:
		return
	_shot_cooldown_ms = now
	var pitch_boost: float = 1.12 if overdrive else 1.0
	if is_drone:
		pitch_boost *= 1.24
	var vol_offset: float = -7.0 if is_drone else 0.0
	match bullet_id:
		&"spread":
			_play(_snd_spread, -14.5 + vol_offset, randf_range(0.92, 1.08) * pitch_boost)
		&"railgun":
			_play(_snd_railgun, -11.5 + vol_offset, randf_range(0.95, 1.05) * pitch_boost)
		&"nova":
			_play(_snd_nova, -12.0 + vol_offset, randf_range(0.93, 1.07) * pitch_boost)
		&"missile":
			_play(_snd_missile, -14.0 + vol_offset, randf_range(0.92, 1.10) * pitch_boost)
		&"tesla":
			_play(_snd_tesla, -12.5 + vol_offset, randf_range(0.88, 1.16) * pitch_boost)
		_:
			_play(_snd_pulse, -15.5 + vol_offset, randf_range(0.94, 1.08) * pitch_boost)


func play_hit(is_crit: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _hit_cooldown_ms < 48:
		return
	_hit_cooldown_ms = now
	if is_crit:
		_play(_snd_crit, -13.0, randf_range(0.96, 1.10))
	else:
		_play(_snd_hit, -19.5, randf_range(0.88, 1.18))


func play_enemy_pop(is_treasure: bool = false) -> void:
	if is_treasure:
		_play(_snd_weapon_unlock, -5.0, 1.18)
	else:
		_play(_snd_pop, -12.0, randf_range(0.86, 1.20))


func play_boss_kill() -> void:
	_play(_snd_boss_kill, -4.0, 1.0)
	_play(_snd_wave_clear, -4.5, 1.12)


func play_upgrade() -> void:
	_play(_snd_upgrade, -5.0, randf_range(0.98, 1.05))


func play_cant_afford() -> void:
	_play(_snd_cant_afford, -9.0, 1.0)


func play_weapon_unlock() -> void:
	_play(_snd_weapon_unlock, -3.5, 1.0)


func play_overdrive() -> void:
	_play(_snd_overdrive, -3.5, 1.0)


func play_gallery_unlock() -> void:
	_play(_snd_gallery_unlock, -2.0, 1.0)


func play_wave_clear() -> void:
	_play(_snd_wave_clear, -7.5, 1.0)


func play_boss_warn() -> void:
	_play(_snd_boss_warn, -6.5, 1.0)


func _play(stream: AudioStreamWAV, volume_db: float, pitch_scale: float) -> void:
	if stream == null or not GameState.sound_enabled:
		return
	var player: AudioStreamPlayer = _players[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % _players.size()
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = clampf(pitch_scale, 0.5, 2.0)
	player.play()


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


func _build_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.65))
		phase += TAU * freq / float(MIX_RATE)
		var env: float = minf(1.0, t * 24.0) * pow(1.0 - t, 1.65)
		out[i] = sin(phase) * env * amp
	return _pack_pcm16(out)


func _build_harmonic_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = f0 * pow(f1 / maxf(1.0, f0), pow(t, 0.55))
		phase += TAU * freq / float(MIX_RATE)
		var env: float = minf(1.0, t * 40.0) * pow(1.0 - t, 1.45)
		var wave: float = sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.10
		out[i] = wave * env * amp
	return _pack_pcm16(out)


func _build_noise_glide(f0: float, f1: float, dur: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 13.0 + f1 * 7.0)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.7))
		phase += TAU * freq / float(MIX_RATE)
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_noise, 0.28)
		var env: float = minf(1.0, t * 28.0) * pow(1.0 - t, 1.55)
		var tone: float = sin(phase)
		out[i] = lerpf(tone, lp, noise_mix) * env * amp
	return _pack_pcm16(out)


func _build_zap(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var jitter: float = 1.0 + rng.randf_range(-0.35, 0.35)
		var freq: float = lerpf(1850.0, 460.0, t) * jitter
		phase += TAU * freq / float(MIX_RATE)
		var sq: float = clampf(sin(phase) * 2.6, -1.0, 1.0)
		var env: float = minf(1.0, t * 50.0) * pow(1.0 - t, 1.35)
		out[i] = (sq * 0.6 + rng.randf_range(-0.4, 0.4)) * env * amp
	return _pack_pcm16(out)


func _build_boss_boom(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(150.0, 32.0, pow(t, 0.5))
		phase += TAU * freq / float(MIX_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), lerpf(0.32, 0.06, t))
		var pulse: float = 1.0 + 0.25 * sin(t * TAU * 7.0)
		var env: float = minf(1.0, t * 35.0) * pow(1.0 - t, 1.6) * pulse
		out[i] = (sin(phase) * 0.55 + lp * 0.65) * env * amp
	return _pack_pcm16(out)


func _build_arpeggio(freqs: PackedFloat32Array, step: float, total_dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(total_dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for note_idx in range(freqs.size()):
		var start_s: float = float(note_idx) * step
		var start_i: int = int(start_s * MIX_RATE)
		var f: float = freqs[note_idx]
		var note_dur: float = maxf(0.10, total_dur - start_s)
		var note_n: int = mini(n - start_i, int(note_dur * MIX_RATE))
		for j in range(note_n):
			var lt: float = float(j) / float(maxi(1, note_n))
			var env: float = minf(1.0, lt * 32.0) * pow(1.0 - lt, 1.85)
			var ph: float = TAU * f * float(j) / float(MIX_RATE)
			var s: float = (sin(ph) * 0.72 + sin(ph * 2.0) * 0.20 + sin(ph * 3.0) * 0.08) * env
			out[start_i + j] += s * amp / sqrt(float(maxi(1, freqs.size())) * 0.65)
	return _pack_pcm16(out)
