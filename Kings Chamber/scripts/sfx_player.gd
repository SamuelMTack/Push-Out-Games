extends Node
## Procedural 16-bit AudioStreamWAV synthesizer for Kings Chamber.
## Zero external audio dependencies — synthesizes metallic key jingles, brass tumbler clicks,
## deadbolt unlocks, key snaps, ward parries, card flourishes, token chimes, and boss horns.

const MIX_RATE := 22050
const VOICE_COUNT := 16

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_key_jingle: AudioStreamWAV
var _snd_card_play: AudioStreamWAV
var _snd_card_buff: AudioStreamWAV
var _snd_tumbler_tick: AudioStreamWAV
var _snd_unlock: AudioStreamWAV
var _snd_resonance: AudioStreamWAV
var _snd_key_snap: AudioStreamWAV
var _snd_shield_save: AudioStreamWAV
var _snd_token_earn: AudioStreamWAV
var _snd_vault_buy: AudioStreamWAV
var _snd_boss_door: AudioStreamWAV
var _snd_run_over: AudioStreamWAV
var _snd_ui: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_key_jingle = _build_metallic_chime(PackedFloat32Array([1480.0, 2120.0, 2680.0]), 0.018, 0.14, 0.18)
	_snd_card_play = _build_swoosh(0.13, 0.22)
	_snd_card_buff = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.032, 0.34, 0.22)
	_snd_tumbler_tick = _build_click_tick(940.0, 0.032, 0.22)
	_snd_unlock = _build_unlock_fanfare()
	_snd_resonance = _build_arpeggio(PackedFloat32Array([587.33, 880.0, 1174.66, 1479.98, 1760.0]), 0.036, 0.56, 0.24)
	_snd_key_snap = _build_snap_clang()
	_snd_shield_save = _build_metallic_chime(PackedFloat32Array([880.0, 1320.0, 1975.5]), 0.012, 0.30, 0.26)
	_snd_token_earn = _build_arpeggio(PackedFloat32Array([1046.5, 1318.5, 1567.98]), 0.042, 0.28, 0.20)
	_snd_vault_buy = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.5]), 0.040, 0.48, 0.24)
	_snd_boss_door = _build_boss_horn(0.55, 0.28)
	_snd_run_over = _build_chord_fade(PackedFloat32Array([220.0, 261.63, 329.63]), 0.72, 0.24)
	_snd_ui = _build_click_tick(660.0, 0.034, 0.16)


func play_key_select() -> void:
	if _can_play(&"key_sel", 45):
		_play_clip(_snd_key_jingle, 0.75, randf_range(0.94, 1.12))


func play_card_play() -> void:
	if _can_play(&"card_play", 50):
		_play_clip(_snd_card_play, 0.80, randf_range(0.95, 1.08))


func play_card_buff() -> void:
	if _can_play(&"card_buff", 60):
		_play_clip(_snd_card_buff, 0.88, randf_range(0.97, 1.06))


func play_tumbler_tick(pitch_scale: float = 1.0) -> void:
	if _can_play(&"tick", 32):
		_play_clip(_snd_tumbler_tick, 0.65, clampf(pitch_scale, 0.75, 1.65))


func play_unlock() -> void:
	_play_clip(_snd_unlock, 0.94, 1.0)


func play_resonance() -> void:
	_play_clip(_snd_resonance, 0.92, 1.0)


func play_key_snap() -> void:
	_play_clip(_snd_key_snap, 0.92, randf_range(0.94, 1.06))


func play_shield_save() -> void:
	_play_clip(_snd_shield_save, 0.90, randf_range(0.96, 1.05))


func play_token_earn() -> void:
	if _can_play(&"token", 70):
		_play_clip(_snd_token_earn, 0.85, randf_range(0.96, 1.08))


func play_vault_buy() -> void:
	_play_clip(_snd_vault_buy, 0.90, 1.0)


func play_boss_door() -> void:
	_play_clip(_snd_boss_door, 0.92, 1.0)


func play_run_over() -> void:
	_play_clip(_snd_run_over, 0.85, 0.95)


func play_ui_click() -> void:
	if _can_play(&"ui", 32):
		_play_clip(_snd_ui, 0.68, randf_range(0.96, 1.06))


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
	_voice_idx = (_voice_idx + 1) % VOICE_COUNT
	p.stream = clip
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(clampf(gain * GameState.sfx_volume, 0.001, 1.0))
	p.play()


# --- Waveform Builders ---

func _pack_samples(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_click_tick(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 85.0)
		var s: float = sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 2.13 * t) * 0.3
		buf[i] = s * env * amp
	return _pack_samples(buf)


func _build_metallic_chime(freqs: PackedFloat32Array, stagger: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for idx in range(freqs.size()):
		var start_s: int = int(float(idx) * stagger * MIX_RATE)
		var f: float = freqs[idx]
		for i in range(start_s, n):
			var t: float = float(i - start_s) / float(MIX_RATE)
			var env: float = minf(1.0, t / 0.004) * exp(-t * 18.0)
			var s: float = sin(TAU * f * t) * 0.65 + sin(TAU * f * 2.41 * t) * 0.35
			buf[i] += s * env * (amp / float(freqs.size())) * 1.4
	return _pack_samples(buf)


func _build_swoosh(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var frac: float = float(i) / float(n)
		var env: float = sin(PI * frac) * (1.0 - frac * 0.3)
		var noise: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.14 + frac * 0.25)
		var tone: float = sin(TAU * lerpf(320.0, 760.0, frac) * (float(i) / float(MIX_RATE))) * 0.28
		buf[i] = (lp * 0.72 + tone) * env * amp
	return _pack_samples(buf)


func _build_arpeggio(freqs: PackedFloat32Array, step_s: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for idx in range(freqs.size()):
		var start_i: int = int(float(idx) * step_s * MIX_RATE)
		var f: float = freqs[idx]
		for i in range(start_i, n):
			var t: float = float(i - start_i) / float(MIX_RATE)
			var env: float = minf(1.0, t / 0.008) * exp(-t * 7.5)
			var s: float = sin(TAU * f * t) * 0.72 + sin(TAU * f * 2.0 * t) * 0.22 + sin(TAU * f * 3.0 * t) * 0.06
			buf[i] += s * env * amp * 0.55
	return _pack_samples(buf)


func _build_unlock_fanfare() -> AudioStreamWAV:
	var dur: float = 0.62
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	# Heavy iron bolt thud at t=0
	for i in range(mini(n, int(0.14 * MIX_RATE))):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(155.0, 52.0, t / 0.14)
		var env: float = exp(-t * 28.0)
		buf[i] += sin(TAU * freq * t) * env * 0.34
	# Royal triumphant golden chord at t=0.06
	var notes := PackedFloat32Array([392.0, 493.88, 587.33, 783.99])
	for idx in range(notes.size()):
		var start_i: int = int((0.055 + float(idx) * 0.036) * MIX_RATE)
		var f: float = notes[idx]
		for i in range(start_i, n):
			var t: float = float(i - start_i) / float(MIX_RATE)
			var env: float = minf(1.0, t / 0.01) * exp(-t * 4.8)
			var s: float = sin(TAU * f * t) * 0.65 + sin(TAU * f * 2.0 * t) * 0.25 + sin(TAU * f * 3.0 * t) * 0.10
			buf[i] += s * env * 0.17
	return _pack_samples(buf)


func _build_snap_clang() -> AudioStreamWAV:
	var dur: float = 0.34
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var crack: float = randf_range(-1.0, 1.0) * exp(-t * 46.0) * 0.55
		var ring: float = (sin(TAU * 412.0 * t) * 0.45 + sin(TAU * 689.0 * t) * 0.35 + sin(TAU * 238.0 * t) * 0.35) * exp(-t * 11.0)
		var drop: float = sin(TAU * lerpf(280.0, 92.0, minf(1.0, t / 0.26)) * t) * exp(-t * 13.0) * 0.35
		buf[i] = clampf((crack + ring * 0.42 + drop) * 0.48, -0.95, 0.95)
	return _pack_samples(buf)


func _build_boss_horn(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = t / dur
		var env: float = minf(1.0, t / 0.07) * (1.0 - maxf(0.0, (frac - 0.65) / 0.35))
		var f: float = 110.0 * (1.0 - frac * 0.06)
		var brass: float = sin(TAU * f * t) * 0.55 + sin(TAU * f * 2.0 * t) * 0.30 + sin(TAU * f * 3.0 * t) * 0.15
		buf[i] = brass * env * amp
	return _pack_samples(buf)


func _build_chord_fade(freqs: PackedFloat32Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = minf(1.0, t / 0.025) * exp(-t * 3.4)
		var acc: float = 0.0
		for f in freqs:
			acc += sin(TAU * f * t) * 0.7 + sin(TAU * f * 0.5 * t) * 0.3
		buf[i] = (acc / float(freqs.size())) * env * amp
	return _pack_samples(buf)
