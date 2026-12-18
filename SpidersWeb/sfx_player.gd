extends Node
## Procedural 16-bit AudioStreamWAV SFX synthesizer for Spiders Web.
## Zero external dependencies — generates silk plucks, web snaps, sticky bug catches,
## collection chimes, bonus beetle fanfares, anchor placements, and level-up chords.

const MIX_RATE := 22050
const VOICE_COUNT := 12

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_ui_click: AudioStreamWAV
var _snd_drag_start: AudioStreamWAV
var _snd_web_connect: AudioStreamWAV
var _snd_web_snip: AudioStreamWAV
var _snd_bug_catch: AudioStreamWAV
var _snd_bug_collect: AudioStreamWAV
var _snd_bonus_collect: AudioStreamWAV
var _snd_anchor_place: AudioStreamWAV
var _snd_shop_buy: AudioStreamWAV
var _snd_error: AudioStreamWAV
var _snd_level_up: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_ui_click = _build_tone(640.0, 520.0, 0.045, 0.22)
	_snd_drag_start = _build_tone(340.0, 480.0, 0.055, 0.18)
	_snd_web_connect = _build_pluck(440.0, 0.24, 0.28)
	_snd_web_snip = _build_tone(520.0, 220.0, 0.09, 0.24)
	_snd_bug_catch = _build_tone(240.0, 390.0, 0.11, 0.24)
	_snd_bug_collect = _build_arpeggio(PackedFloat32Array([659.25, 880.0, 1174.66]), 0.032, 0.20, 0.24)
	_snd_bonus_collect = _build_arpeggio(PackedFloat32Array([587.33, 880.0, 1174.66, 1479.98, 1760.0]), 0.036, 0.42, 0.26)
	_snd_anchor_place = _build_pluck(310.0, 0.18, 0.28)
	_snd_shop_buy = _build_arpeggio(PackedFloat32Array([440.0, 554.37, 659.25, 880.0]), 0.038, 0.34, 0.25)
	_snd_error = _build_tone(190.0, 130.0, 0.14, 0.24)
	_snd_level_up = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5]), 0.055, 0.56, 0.28)


func play_ui_click() -> void:
	if _can_play(&"ui", 35):
		_play_clip(_snd_ui_click, 0.72, randf_range(0.96, 1.06))


func play_drag_start() -> void:
	if _can_play(&"drag", 40):
		_play_clip(_snd_drag_start, 0.65, randf_range(0.95, 1.08))


func play_web_connect(length_ratio: float = 0.5) -> void:
	if _can_play(&"connect", 40):
		# Shorter strands twang slightly higher like guitar strings
		var pitch: float = lerpf(1.32, 0.78, clampf(length_ratio, 0.0, 1.0))
		_play_clip(_snd_web_connect, 0.88, pitch)


func play_web_snip() -> void:
	if _can_play(&"snip", 45):
		_play_clip(_snd_web_snip, 0.75, randf_range(0.94, 1.08))


func play_bug_catch() -> void:
	if _can_play(&"catch", 45):
		_play_clip(_snd_bug_catch, 0.72, randf_range(0.90, 1.15))


func play_bug_collect(is_bonus: bool = false) -> void:
	if is_bonus:
		_play_clip(_snd_bonus_collect, 0.94, randf_range(0.98, 1.04))
	elif _can_play(&"collect", 30):
		_play_clip(_snd_bug_collect, 0.82, randf_range(0.94, 1.12))


func play_anchor_place() -> void:
	_play_clip(_snd_anchor_place, 0.86, randf_range(0.96, 1.06))


func play_shop_buy() -> void:
	_play_clip(_snd_shop_buy, 0.90, 1.0)


func play_error() -> void:
	if _can_play(&"err", 90):
		_play_clip(_snd_error, 0.75, 1.0)


func play_level_up() -> void:
	_play_clip(_snd_level_up, 0.95, 1.0)


func _can_play(key: StringName, min_gap_ms: int) -> bool:
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_cooldowns_ms.get(key, -9999))
	if now - prev < min_gap_ms:
		return false
	_cooldowns_ms[key] = now
	return true


func _play_clip(stream: AudioStreamWAV, gain: float, pitch: float) -> void:
	if stream == null or _voices.is_empty():
		return
	var vol: float = DisplaySettings.sfx_volume * gain
	if vol <= 0.005:
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stop()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(clampf(vol, 0.005, 1.0))
	p.play()


func _pack_samples(samples: PackedFloat32Array) -> AudioStreamWAV:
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


func _build_tone(freq_start: float, freq_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = minf(t * 25.0, 1.0) * pow(1.0 - t, 1.6)
		samples[i] = (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * env * amp
	return _pack_samples(samples)


func _build_pluck(freq: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = float(i) / float(count)
		var attack: float = minf(frac * 40.0, 1.0)
		var decay: float = exp(-t * 14.0)
		var s: float = (
			sin(TAU * freq * t) * 0.58
			+ sin(TAU * freq * 2.0 * t) * 0.28 * exp(-t * 8.0)
			+ sin(TAU * freq * 3.0 * t) * 0.14 * exp(-t * 18.0)
		)
		samples[i] = s * attack * decay * amp
	return _pack_samples(samples)


func _build_arpeggio(notes: PackedFloat32Array, step_sec: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var acc: float = 0.0
		for n_idx in range(notes.size()):
			var start_t: float = float(n_idx) * step_sec
			if t < start_t:
				continue
			var dt: float = t - start_t
			var env: float = minf(dt * 60.0, 1.0) * exp(-dt * 10.5)
			var f: float = notes[n_idx]
			acc += (sin(TAU * f * dt) * 0.72 + sin(TAU * f * 2.0 * dt) * 0.22) * env
		samples[i] = clampf(acc * amp * 0.85, -1.0, 1.0)
	return _pack_samples(samples)
