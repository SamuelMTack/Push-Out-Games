extends Node
## Procedural 16-bit AudioStreamWAV synthesizer for Ant Box.
## Zero external audio dependencies — synthesizes ant chirps, treat plops, happy trills,
## mandible bites, acid sizzles, giant bug roars, ant loss chimes, and wave fanfares.

const MIX_RATE := 22050
const VOICE_COUNT := 16

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_summon: AudioStreamWAV
var _snd_treat_drop: AudioStreamWAV
var _snd_flower_drop: AudioStreamWAV
var _snd_nibble: AudioStreamWAV
var _snd_pet: AudioStreamWAV
var _snd_bite: AudioStreamWAV
var _snd_acid: AudioStreamWAV
var _snd_bug_hit: AudioStreamWAV
var _snd_bug_spawn: AudioStreamWAV
var _snd_bug_ko: AudioStreamWAV
var _snd_ant_died: AudioStreamWAV
var _snd_rally: AudioStreamWAV
var _snd_ui: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_summon = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99]), 0.028, 0.18, 0.22)
	_snd_treat_drop = _build_pop(320.0, 620.0, 0.11, 0.26)
	_snd_flower_drop = _build_arpeggio(PackedFloat32Array([659.25, 880.0, 1174.66]), 0.032, 0.24, 0.20)
	_snd_nibble = _build_crunch(0.055, 0.16)
	_snd_pet = _build_arpeggio(PackedFloat32Array([783.99, 1046.5, 1318.5]), 0.025, 0.20, 0.22)
	_snd_bite = _build_crunch(0.048, 0.19)
	_snd_acid = _build_sizzle(0.11, 0.18)
	_snd_bug_hit = _build_thud(140.0, 52.0, 0.15, 0.28)
	_snd_bug_spawn = _build_bug_horn(0.42, 0.26)
	_snd_bug_ko = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.5]), 0.040, 0.56, 0.26)
	_snd_ant_died = _build_glide(520.0, 230.0, 0.20, 0.20)
	_snd_rally = _build_arpeggio(PackedFloat32Array([440.0, 659.25]), 0.040, 0.18, 0.20)
	_snd_ui = _build_glide(520.0, 790.0, 0.038, 0.15)


func play_summon() -> void:
	if _can_play(&"summon", 40):
		_play_clip(_snd_summon, 0.85, randf_range(0.95, 1.12))


func play_treat_drop(is_flower: bool = false) -> void:
	if _can_play(&"treat", 45):
		_play_clip(_snd_flower_drop if is_flower else _snd_treat_drop, 0.85, randf_range(0.92, 1.10))


func play_nibble() -> void:
	if _can_play(&"nibble", 130):
		_play_clip(_snd_nibble, 0.55, randf_range(0.85, 1.25))


func play_pet() -> void:
	if _can_play(&"pet", 70):
		_play_clip(_snd_pet, 0.82, randf_range(0.96, 1.12))


func play_bite() -> void:
	if _can_play(&"bite", 55):
		_play_clip(_snd_bite, 0.62, randf_range(0.85, 1.20))


func play_acid() -> void:
	if _can_play(&"acid", 80):
		_play_clip(_snd_acid, 0.65, randf_range(0.92, 1.12))


func play_bug_hit() -> void:
	if _can_play(&"bug_hit", 95):
		_play_clip(_snd_bug_hit, 0.85, randf_range(0.88, 1.08))


func play_bug_spawn() -> void:
	if _can_play(&"bug_spawn", 150):
		_play_clip(_snd_bug_spawn, 0.90, randf_range(0.94, 1.06))


func play_bug_ko() -> void:
	_play_clip(_snd_bug_ko, 0.94, 1.0)


func play_ant_died() -> void:
	if _can_play(&"ant_died", 90):
		_play_clip(_snd_ant_died, 0.72, randf_range(0.90, 1.08))


func play_rally() -> void:
	if _can_play(&"rally", 90):
		_play_clip(_snd_rally, 0.80, randf_range(0.98, 1.06))


func play_ui_click() -> void:
	if _can_play(&"ui", 32):
		_play_clip(_snd_ui, 0.70, randf_range(0.96, 1.06))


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
		var freq: float = lerpf(f0, f1, pow(t, 0.55))
		phase += TAU * freq / float(MIX_RATE)
		var env: float = pow(1.0 - t, 2.2)
		buf[i] = sin(phase) * env * amp
	return _pack_samples(buf)


func _build_crunch(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_val: int = 1337
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		var click: float = sin(TAU * 480.0 * t * dur) * 0.5
		var env: float = pow(1.0 - t, 1.8)
		buf[i] = (noise * 0.65 + click * 0.35) * env * amp
	return _pack_samples(buf)


func _build_sizzle(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_val: int = 4242
	var prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		var hp: float = noise - prev * 0.65
		prev = noise
		var env: float = sin(PI * minf(t * 4.0, 0.5)) * pow(1.0 - t, 1.2)
		buf[i] = clampf(hp * 0.7, -1.0, 1.0) * env * amp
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
		var noise: float = ((float(seed_val % 2000) / 1000.0) - 1.0) * pow(1.0 - t, 4.0)
		var env: float = pow(1.0 - t, 1.7)
		buf[i] = (sin(phase) * 0.8 + noise * 0.35) * env * amp
	return _pack_samples(buf)


func _build_bug_horn(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(165.0, 118.0, t) + sin(t * 38.0) * 9.0
		phase += TAU * freq / float(MIX_RATE)
		var env: float = minf(t * 9.0, 1.0) * pow(1.0 - t, 0.9)
		var saw: float = sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.14
		buf[i] = saw * env * amp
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
			var env: float = minf(t * 14.0, 1.0) * pow(1.0 - t, 1.9)
			buf[idx] += (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env * amp * 0.72
	for i in range(n):
		buf[i] = clampf(buf[i], -0.95, 0.95)
	return _pack_samples(buf)
