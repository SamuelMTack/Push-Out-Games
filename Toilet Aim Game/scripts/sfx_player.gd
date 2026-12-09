extends Node
## Procedural Web/Desktop-safe AudioStreamWAV synthesizer for Toilet Aim Game.
## Features 3 seamless looping surface-reactive stream voices (water splash, porcelain hiss,
## floor splatter) that crossfade in real time based on where your stream lands, plus
## toilet flush vortex, bullseye pings, pull-gust whooshes, and token purchase fanfare.

const MIX_RATE := 22050
const VOICE_COUNT := 12

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

# Continuous surface-reactive loop players
var _loop_water: AudioStreamPlayer
var _loop_porcelain: AudioStreamPlayer
var _loop_floor: AudioStreamPlayer

var _stream_active: bool = false
var _target_w_vol: float = 0.0
var _target_p_vol: float = 0.0
var _target_f_vol: float = 0.0
var _cur_w_vol: float = 0.0
var _cur_p_vol: float = 0.0
var _cur_f_vol: float = 0.0
var _target_w_pitch: float = 1.0
var _target_p_pitch: float = 1.0
var _target_f_pitch: float = 1.0

# One-shot synthesized clips
var _snd_ui: AudioStreamWAV
var _snd_bullseye: AudioStreamWAV
var _snd_gust: AudioStreamWAV
var _snd_flush: AudioStreamWAV
var _snd_token: AudioStreamWAV
var _snd_skin: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_round_ok: AudioStreamWAV
var _snd_round_great: AudioStreamWAV
var _snd_splat: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_loop_water = _make_loop_player(_build_water_stream_loop())
	_loop_porcelain = _make_loop_player(_build_porcelain_stream_loop())
	_loop_floor = _make_loop_player(_build_floor_stream_loop())

	_snd_ui = _build_tone_glide(660.0, 980.0, 0.036, 0.14)
	_snd_bullseye = _build_arpeggio(PackedFloat32Array([880.0, 1174.66, 1396.91]), 0.025, 0.19, 0.16)
	_snd_gust = _build_whoosh(0.32, 0.18)
	_snd_flush = _build_toilet_flush(1.75, 0.34)
	_snd_token = _build_arpeggio(PackedFloat32Array([659.25, 880.0, 1174.66, 1318.51, 1760.0]), 0.042, 0.48, 0.23)
	_snd_skin = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.50, 1567.98]), 0.038, 0.52, 0.21)
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([587.33, 783.99, 1174.66]), 0.032, 0.28, 0.19)
	_snd_round_ok = _build_arpeggio(PackedFloat32Array([440.0, 554.37, 659.25, 880.0]), 0.055, 0.54, 0.21)
	_snd_round_great = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98]), 0.052, 0.78, 0.24)
	_snd_splat = _build_splat(0.11, 0.18)


func _process(delta: float) -> void:
	var rate: float = clampf(delta * 14.0, 0.0, 1.0)
	var muted: bool = (not GameState.sound_enabled) or GameState.sfx_volume <= 0.01
	var tw: float = 0.0 if (muted or not _stream_active) else _target_w_vol
	var tp: float = 0.0 if (muted or not _stream_active) else _target_p_vol
	var tf: float = 0.0 if (muted or not _stream_active) else _target_f_vol

	_cur_w_vol = lerpf(_cur_w_vol, tw, rate)
	_cur_p_vol = lerpf(_cur_p_vol, tp, rate)
	_cur_f_vol = lerpf(_cur_f_vol, tf, rate)

	var master_scale: float = clampf(GameState.sfx_volume, 0.0, 1.0)
	_update_loop_player(_loop_water, _cur_w_vol * master_scale, _target_w_pitch)
	_update_loop_player(_loop_porcelain, _cur_p_vol * master_scale, _target_p_pitch)
	_update_loop_player(_loop_floor, _cur_f_vol * master_scale, _target_f_pitch)


func set_stream_audio(active: bool, zone: int, closeness: float, pressure: float) -> void:
	## zone: 0=bullseye/inner water, 1=outer water, 2=inner porcelain wall, 3=rim, 4=floor miss
	_stream_active = active
	if not active:
		_target_w_vol = 0.0
		_target_p_vol = 0.0
		_target_f_vol = 0.0
		return

	var p_gain: float = clampf(pressure, 0.35, 1.35)
	if zone == 0:
		_target_w_vol = 0.56 * p_gain
		_target_p_vol = 0.04 * p_gain
		_target_f_vol = 0.0
		_target_w_pitch = lerpf(0.92, 1.18, closeness) * lerpf(0.94, 1.08, clampf(pressure - 0.5, 0.0, 1.0))
	elif zone == 1:
		_target_w_vol = 0.44 * p_gain
		_target_p_vol = 0.14 * p_gain
		_target_f_vol = 0.0
		_target_w_pitch = lerpf(0.86, 1.06, closeness)
		_target_p_pitch = 1.02
	elif zone == 2:
		_target_w_vol = 0.10 * p_gain
		_target_p_vol = 0.42 * p_gain
		_target_f_vol = 0.0
		_target_p_pitch = lerpf(0.94, 1.16, closeness)
	elif zone == 3:
		_target_w_vol = 0.02
		_target_p_vol = 0.48 * p_gain
		_target_f_vol = 0.14 * p_gain
		_target_p_pitch = 1.24
		_target_f_pitch = 1.08
	else:
		_target_w_vol = 0.0
		_target_p_vol = 0.05
		_target_f_vol = 0.50 * p_gain
		_target_f_pitch = lerpf(0.88, 1.04, clampf(pressure - 0.4, 0.0, 1.0))


func stop_stream_audio() -> void:
	_stream_active = false
	_target_w_vol = 0.0
	_target_p_vol = 0.0
	_target_f_vol = 0.0


func play_ui_click() -> void:
	_play_throttled("ui", _snd_ui, 35, -10.5, randf_range(0.96, 1.06))


func play_bullseye_ping(combo_mult: float = 1.0) -> void:
	var pitch: float = clampf(0.92 + (combo_mult - 1.0) * 0.10, 0.90, 1.45)
	_play_throttled("bull", _snd_bullseye, 380, -9.0, pitch)


func play_pull_gust() -> void:
	_play_throttled("gust", _snd_gust, 500, -9.5, randf_range(0.86, 1.18))


func play_flush() -> void:
	_play_throttled("flush", _snd_flush, 600, -3.5, randf_range(0.96, 1.04))


func play_token_buy() -> void:
	_play_throttled("token", _snd_token, 120, -3.5, 1.0)


func play_skin_apply() -> void:
	_play_throttled("skin", _snd_skin, 140, -4.5, 1.0)


func play_upgrade() -> void:
	_play_throttled("upg", _snd_upgrade, 80, -6.5, randf_range(0.98, 1.06))


func play_round_complete(is_high_grade: bool) -> void:
	var clip: AudioStreamWAV = _snd_round_great if is_high_grade else _snd_round_ok
	_play_throttled("round_end", clip, 300, -4.0, 1.0)


func play_miss_splat() -> void:
	_play_throttled("splat", _snd_splat, 260, -11.5, randf_range(0.84, 1.18))


func _make_loop_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Master"
	p.stream = stream
	p.volume_db = -80.0
	add_child(p)
	return p


func _update_loop_player(p: AudioStreamPlayer, linear_vol: float, pitch: float) -> void:
	if p == null:
		return
	if linear_vol <= 0.004:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(clampf(linear_vol, 0.004, 1.0)) - 6.0
	p.pitch_scale = clampf(pitch, 0.65, 1.65)
	if not p.playing:
		p.play()


func _play_throttled(key: String, stream: AudioStreamWAV, min_ms: int, base_db: float, pitch: float) -> void:
	if stream == null or not GameState.sound_enabled or GameState.sfx_volume <= 0.01:
		return
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_cooldowns_ms.get(key, -99999))
	if now - prev < min_ms:
		return
	_cooldowns_ms[key] = now

	var vol_offset: float = linear_to_db(clampf(GameState.sfx_volume, 0.02, 1.0))
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stop()
	p.stream = stream
	p.volume_db = base_db + vol_offset
	p.pitch_scale = clampf(pitch, 0.55, 1.85)
	p.play()


func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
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
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _crossfade_loop(samples: PackedFloat32Array, fade_len: int) -> void:
	var n: int = samples.size()
	var fl: int = mini(fade_len, n / 4)
	for i in range(fl):
		var t: float = float(i) / float(fl)
		var end_idx: int = n - fl + i
		samples[i] = lerpf(samples[end_idx], samples[i], t)


func _build_water_stream_loop() -> AudioStreamWAV:
	## Hollow bubbling resonant splash loop when hitting bowl water!
	var n: int = int(1.1 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var lp1: float = 0.0
	var lp2: float = 0.0
	var bp: float = 0.0
	var bub_ph: float = 0.0
	var bub_f: float = 520.0
	var bub_env: float = 0.0

	for i in range(n):
		var raw: float = rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, raw, 0.24)
		lp2 = lerpf(lp2, lp1, 0.16)
		bp = lp1 - lp2 * 0.72
		if rng.randf() < 0.0022:
			bub_f = rng.randf_range(380.0, 960.0)
			bub_env = rng.randf_range(0.18, 0.36)
		bub_ph += TAU * bub_f / float(MIX_RATE)
		bub_f *= 1.00045
		bub_env *= 0.9962
		var bubble: float = sin(bub_ph) * bub_env
		var mod: float = 0.85 + 0.15 * sin(float(i) * 0.0018)
		out[i] = (bp * 0.62 + bubble * 0.55) * mod * 0.55
	_crossfade_loop(out, 1800)
	return _pack_pcm16(out, true)


func _build_porcelain_stream_loop() -> AudioStreamWAV:
	## Brighter crisp ceramic hiss/spray loop when hitting inner bowl wall or rim!
	var n: int = int(0.95 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var prev: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var raw: float = rng.randf_range(-1.0, 1.0)
		var hp: float = raw - prev * 0.68
		prev = raw
		lp = lerpf(lp, hp, 0.42)
		var shimmer: float = 0.88 + 0.12 * sin(float(i) * 0.0031)
		out[i] = lp * shimmer * 0.40
	_crossfade_loop(out, 1600)
	return _pack_pcm16(out, true)


func _build_floor_stream_loop() -> AudioStreamWAV:
	## Flat dull splattering puddle sound when missing onto the tiles!
	var n: int = int(0.90 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	var lp: float = 0.0
	var prev: float = 0.0
	var tick_env: float = 0.0
	for i in range(n):
		var raw: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, 0.14)
		var hp: float = raw - prev * 0.80
		prev = raw
		if rng.randf() < 0.0035:
			tick_env = rng.randf_range(0.35, 0.70)
		tick_env *= 0.992
		out[i] = (lp * 0.52 + hp * tick_env * 0.55) * 0.46
	_crossfade_loop(out, 1500)
	return _pack_pcm16(out, true)


func _build_toilet_flush(dur: float, amp: float) -> AudioStreamWAV:
	## Lever clack + rushing torrent + swirling drain rumble + refill trickle!
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lp_low: float = 0.0
	var lp_mid: float = 0.0
	var prev: float = 0.0
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var raw: float = rng.randf_range(-1.0, 1.0)
		# Initial chrome lever clack
		var clack: float = 0.0
		if t < 0.03:
			var ct: float = t / 0.03
			clack = sin(TAU * 920.0 * t) * exp(-ct * 7.0) * 0.55
		# Main swirl rush envelope
		var rush_env: float = sin(clampf((t - 0.02) / 0.82, 0.0, 1.0) * PI)
		var cutoff: float = lerpf(0.08, 0.34, rush_env)
		lp_mid = lerpf(lp_mid, raw, cutoff)
		lp_low = lerpf(lp_low, lp_mid, 0.08)
		var swirl_mod: float = 0.72 + 0.28 * sin(t * 26.0 + t * t * 18.0)
		# Deep drain glug near end of flush (t=0.58..0.82)
		var glug_env: float = exp(-pow((t - 0.70) * 8.5, 2.0))
		var glug_f: float = lerpf(170.0, 72.0, clampf((t - 0.55) / 0.30, 0.0, 1.0))
		ph += TAU * glug_f / float(MIX_RATE)
		var glug: float = sin(ph) * glug_env * 0.45
		# Gentle tank refill hiss tail
		var hp: float = raw - prev * 0.78
		prev = raw
		var refill: float = hp * smoothstep(0.60, 0.85, t) * (1.0 - t) * 0.28
		out[i] = (clack + (lp_mid * 0.75 + lp_low * 0.65) * rush_env * swirl_mod + glug + refill) * amp
	return _pack_pcm16(out)


func _build_splat(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 818
	var ph: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var f: float = lerpf(290.0, 90.0, pow(t, 0.55))
		ph += TAU * f / float(MIX_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.32)
		var env: float = minf(1.0, t * 45.0) * pow(1.0 - t, 1.8)
		out[i] = (sin(ph) * 0.48 + lp * 0.65) * env * amp
	return _pack_pcm16(out)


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


func _build_whoosh(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var ph: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(320.0, 920.0, sin(t * PI))
		ph += TAU * freq / float(MIX_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.15 + sin(t * PI) * 0.35)
		var env: float = sin(t * PI) * pow(1.0 - t, 0.35)
		out[i] = (lp * 0.78 + sin(ph) * 0.22) * env * amp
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
