extends Node
## Procedural 16-bit AudioStreamWAV synthesizer for Manga Exchange.
## Zero external audio dependencies — generates Tokyo Exchange opening/closing bells,
## cash-register buy/sell fills, ticker blips, urgent advance hype-wire alerts,
## hype boom surges, crash alarms, countdown heartbeats, upgrade chimes, and fanfares.

const MIX_RATE := 22050
const VOICE_COUNT := 20

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_ui: AudioStreamWAV
var _snd_select: AudioStreamWAV
var _snd_buy: AudioStreamWAV
var _snd_sell_profit: AudioStreamWAV
var _snd_sell_loss: AudioStreamWAV
var _snd_error: AudioStreamWAV
var _snd_bell_open: AudioStreamWAV
var _snd_bell_close: AudioStreamWAV
var _snd_brief_ping: AudioStreamWAV
var _snd_hype_boom: AudioStreamWAV
var _snd_hype_crash: AudioStreamWAV
var _snd_tick_urgent: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_day_pass: AudioStreamWAV
var _snd_day_fail: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_ui = _build_glide(580.0, 860.0, 0.036, 0.16)
	_snd_select = _build_glide(420.0, 640.0, 0.042, 0.18)
	_snd_buy = _build_arpeggio(PackedFloat32Array([523.25, 783.99]), 0.024, 0.15, 0.28)
	_snd_sell_profit = _build_arpeggio(PackedFloat32Array([659.25, 987.77, 1318.51, 1567.98]), 0.028, 0.34, 0.30)
	_snd_sell_loss = _build_glide(340.0, 200.0, 0.16, 0.24)
	_snd_error = _build_buzz(190.0, 140.0, 0.09, 0.22)
	_snd_bell_open = _build_exchange_bell(0.75, 0.36, 988.0)
	_snd_bell_close = _build_exchange_bell(0.95, 0.40, 740.0)
	_snd_brief_ping = _build_news_teletype(0.24, 0.28)
	_snd_hype_boom = _build_arpeggio(PackedFloat32Array([440.0, 659.25, 880.0, 1318.51]), 0.034, 0.42, 0.32)
	_snd_hype_crash = _build_buzz(320.0, 115.0, 0.32, 0.30)
	_snd_tick_urgent = _build_tick_pulse(0.055, 0.26)
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.032, 0.32, 0.28)
	_snd_day_pass = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98]), 0.048, 0.78, 0.34)
	_snd_day_fail = _build_arpeggio(PackedFloat32Array([392.0, 369.99, 329.63, 261.63]), 0.11, 0.68, 0.30)


func play_ui_click() -> void:
	if _can_play(&"ui", 28):
		_play_clip(_snd_ui, 0.62, randf_range(0.96, 1.06))


func play_select(slot_idx: int = 0) -> void:
	if _can_play(&"sel", 24):
		var pitch: float = clampf(0.92 + float(slot_idx) * 0.035, 0.90, 1.24)
		_play_clip(_snd_select, 0.58, pitch)


func play_buy(qty: int = 1) -> void:
	if _can_play(&"buy", 35):
		var pitch: float = clampf(0.96 + log(float(maxi(1, qty))) * 0.05, 0.94, 1.20)
		_play_clip(_snd_buy, 0.85, pitch)


func play_sell(profit_pct: float) -> void:
	if _can_play(&"sell", 35):
		if profit_pct >= 0.0:
			var boost: float = clampf(profit_pct * 0.004, 0.0, 0.28)
			_play_clip(_snd_sell_profit, 0.92, 0.98 + boost)
		else:
			_play_clip(_snd_sell_loss, 0.78, 0.96)


func play_error() -> void:
	if _can_play(&"err", 90):
		_play_clip(_snd_error, 0.68, 1.0)


func play_opening_bell() -> void:
	_play_clip(_snd_bell_open, 0.96, 1.0)


func play_closing_bell() -> void:
	_play_clip(_snd_bell_close, 1.0, 1.0)


func play_brief_incoming() -> void:
	if _can_play(&"brief", 220):
		_play_clip(_snd_brief_ping, 0.86, randf_range(0.97, 1.05))


func play_hype_trigger(is_bullish: bool) -> void:
	if _can_play(&"hype", 180):
		if is_bullish:
			_play_clip(_snd_hype_boom, 0.92, randf_range(0.96, 1.06))
		else:
			_play_clip(_snd_hype_crash, 0.86, randf_range(0.94, 1.04))


func play_urgent_tick(seconds_left: float) -> void:
	if _can_play(&"urg", 350):
		var pitch: float = clampf(1.0 + (15.0 - seconds_left) * 0.025, 1.0, 1.42)
		_play_clip(_snd_tick_urgent, 0.82, pitch)


func play_upgrade() -> void:
	if _can_play(&"upg", 45):
		_play_clip(_snd_upgrade, 0.88, randf_range(0.97, 1.06))


func play_day_result(passed: bool) -> void:
	if passed:
		_play_clip(_snd_day_pass, 0.98, 1.0)
	else:
		_play_clip(_snd_day_fail, 0.92, 1.0)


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
	p.volume_db = linear_to_db(clampf(gain * GameState.sfx_volume, 0.001, 1.25))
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


func _build_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(PI * minf(t * 6.0, 0.5)) * pow(1.0 - t, 1.55)
		buf[i] = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env * amp
	return _pack_samples(buf)


func _build_buzz(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var sq: float = 1.0 if sin(phase) >= 0.0 else -1.0
		var env: float = pow(1.0 - t, 1.7)
		buf[i] = (sq * 0.45 + sin(phase) * 0.55) * env * amp
	return _pack_samples(buf)


func _build_exchange_bell(dur: float, amp: float, base_f: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	var p3: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		p1 += TAU * base_f / float(MIX_RATE)
		p2 += TAU * (base_f * 2.756) / float(MIX_RATE)
		p3 += TAU * (base_f * 5.404) / float(MIX_RATE)
		var strike: float = 1.0
		if t > 0.24 and t < 0.29:
			strike = 1.35
		var env: float = minf(t * 95.0, 1.0) * pow(1.0 - t, 1.85) * strike
		var sig: float = sin(p1) * 0.60 + sin(p2) * 0.28 * pow(1.0 - t, 1.2) + sin(p3) * 0.14 * pow(1.0 - t, 2.4)
		buf[i] = clampf(sig * env * amp, -0.95, 0.95)
	return _pack_samples(buf)


func _build_news_teletype(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var freqs: PackedFloat32Array = PackedFloat32Array([1174.66, 1567.98, 1174.66, 1760.0])
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var seg: int = mini(freqs.size() - 1, int(t * float(freqs.size())))
		var local_t: float = fposmod(t * float(freqs.size()), 1.0)
		phase += TAU * freqs[seg] / float(MIX_RATE)
		var env: float = minf(local_t * 18.0, 1.0) * pow(1.0 - local_t, 1.6)
		buf[i] = (sin(phase) * 0.74 + sin(phase * 2.0) * 0.26) * env * amp
	return _pack_samples(buf)


func _build_tick_pulse(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		phase += TAU * lerpf(980.0, 620.0, t) / float(MIX_RATE)
		var env: float = minf(t * 40.0, 1.0) * pow(1.0 - t, 2.8)
		buf[i] = sin(phase) * env * amp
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
			var env: float = minf(t * 20.0, 1.0) * pow(1.0 - t, 1.85)
			buf[idx] += (sin(phase) * 0.76 + sin(phase * 2.0) * 0.24) * env * amp * 0.70
	for i in range(n):
		buf[i] = clampf(buf[i], -0.95, 0.95)
	return _pack_samples(buf)
