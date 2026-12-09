extends Node
## Procedural Web/Desktop-safe arcade sound effects synth using AudioStreamWAV.
## Zero external audio dependencies; respects GameState.sound_enabled.

const MIX_RATE := 22050
const VOICE_COUNT := 16

var _players: Array[AudioStreamPlayer] = []
var _voice_cursor: int = 0
var _jump_cooldown_ms: int = 0

var _snd_ui: AudioStreamWAV
var _snd_jump: AudioStreamWAV
var _snd_spring: AudioStreamWAV
var _snd_fragile: AudioStreamWAV
var _snd_gold: AudioStreamWAV
var _snd_gem: AudioStreamWAV
var _snd_air_hop: AudioStreamWAV
var _snd_powerup: AudioStreamWAV
var _snd_jetpack: AudioStreamWAV
var _snd_shield_save: AudioStreamWAV
var _snd_evolve: AudioStreamWAV
var _snd_unlock: AudioStreamWAV
var _snd_cant_afford: AudioStreamWAV
var _snd_game_over: AudioStreamWAV


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_snd_ui = _build_glide(580.0, 880.0, 0.038, 0.14)
	_snd_jump = _build_glide(260.0, 620.0, 0.095, 0.18)
	_snd_spring = _build_spring_boing(0.24, 0.22)
	_snd_fragile = _build_noise_poof(420.0, 150.0, 0.11, 0.17, 0.52)
	_snd_gold = _build_arpeggio(PackedFloat32Array([783.99, 1046.5, 1318.51]), 0.032, 0.24, 0.19)
	_snd_gem = _build_arpeggio(PackedFloat32Array([987.77, 1479.98]), 0.024, 0.15, 0.16)
	_snd_air_hop = _build_noise_poof(440.0, 960.0, 0.12, 0.17, 0.35)
	_snd_powerup = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.04, 0.34, 0.21)
	_snd_jetpack = _build_noise_poof(180.0, 420.0, 0.16, 0.14, 0.72)
	_snd_shield_save = _build_arpeggio(PackedFloat32Array([392.0, 587.33, 783.99, 1174.66]), 0.035, 0.38, 0.23)
	_snd_evolve = _build_arpeggio(
		PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98, 2093.0]),
		0.052,
		0.76,
		0.25
	)
	_snd_unlock = _build_arpeggio(
		PackedFloat32Array([440.0, 554.37, 659.25, 880.0, 1108.73, 1318.51]),
		0.048,
		0.62,
		0.24
	)
	_snd_cant_afford = _build_glide(220.0, 130.0, 0.10, 0.15)
	_snd_game_over = _build_arpeggio(PackedFloat32Array([440.0, 392.0, 329.63, 246.94]), 0.095, 0.56, 0.20)


func play_ui_click() -> void:
	_play(_snd_ui, -9.0, randf_range(0.96, 1.05))


func play_jump(combo_step: int = 0) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _jump_cooldown_ms < 45:
		return
	_jump_cooldown_ms = now
	var pitch: float = clampf(0.96 + float(mini(combo_step, 12)) * 0.025 + randf_range(-0.03, 0.03), 0.9, 1.38)
	_play(_snd_jump, -10.0, pitch)


func play_spring() -> void:
	_play(_snd_spring, -6.0, randf_range(0.96, 1.06))


func play_fragile() -> void:
	_play(_snd_fragile, -9.5, randf_range(0.92, 1.08))


func play_gold_platform() -> void:
	_play(_snd_gold, -7.5, randf_range(0.97, 1.05))


func play_gem(streak: int = 0) -> void:
	var pitch: float = clampf(0.95 + float(mini(streak, 10)) * 0.045, 0.92, 1.48)
	_play(_snd_gem, -10.0, pitch)


func play_air_hop() -> void:
	_play(_snd_air_hop, -7.5, randf_range(0.98, 1.08))


func play_powerup() -> void:
	_play(_snd_powerup, -5.5, 1.0)


func play_jetpack_tick() -> void:
	_play(_snd_jetpack, -13.5, randf_range(0.92, 1.12))


func play_shield_save() -> void:
	_play(_snd_shield_save, -4.5, 1.0)


func play_evolve(stage_index: int = 1) -> void:
	var p: float = clampf(0.92 + float(stage_index) * 0.045, 0.92, 1.25)
	_play(_snd_evolve, -2.5, p)


func play_unlock() -> void:
	_play(_snd_unlock, -3.0, 1.0)


func play_cant_afford() -> void:
	_play(_snd_cant_afford, -8.5, 1.0)


func play_game_over() -> void:
	_play(_snd_game_over, -6.5, 1.0)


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
		var env: float = minf(1.0, t * 28.0) * pow(1.0 - t, 1.6)
		out[i] = (sin(phase) * 0.8 + sin(phase * 2.0) * 0.2) * env * amp
	return _pack_pcm16(out)


func _build_spring_boing(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var base_f: float = lerpf(240.0, 860.0, pow(t, 0.55))
		var wob: float = 1.0 + 0.16 * sin(t * TAU * 14.0) * (1.0 - t)
		phase += TAU * (base_f * wob) / float(MIX_RATE)
		var env: float = minf(1.0, t * 35.0) * pow(1.0 - t, 1.35)
		out[i] = (sin(phase) * 0.72 + sin(phase * 2.0) * 0.28) * env * amp
	return _pack_pcm16(out)


func _build_noise_poof(f0: float, f1: float, dur: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 11.0 + f1 * 19.0)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.7))
		phase += TAU * freq / float(MIX_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.30)
		var env: float = minf(1.0, t * 30.0) * pow(1.0 - t, 1.55)
		out[i] = lerpf(sin(phase), lp, noise_mix) * env * amp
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
			var env: float = minf(1.0, lt * 34.0) * pow(1.0 - lt, 1.8)
			var ph: float = TAU * f * float(j) / float(MIX_RATE)
			var s: float = (sin(ph) * 0.72 + sin(ph * 2.0) * 0.20 + sin(ph * 3.0) * 0.08) * env
			out[start_i + j] += s * amp / sqrt(float(maxi(1, freqs.size())) * 0.65)
	return _pack_pcm16(out)
