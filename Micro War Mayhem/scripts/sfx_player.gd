extends Node
## Procedural 16-bit AudioStreamWAV military combat synthesizer for Micro War Mayhem.
## Generates bolt-action rifle cracks, rapid staccato HMG bursts, metallic tripod setup,
## grenade tosses & deep AOE blasts, sniper cracks, radio confirms, garrison thuds,
## building collapse rumbles, sector capture bugles, and victory/defeat fanfares.

const MIX_RATE := 22050
const VOICE_COUNT := 24

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_rifle: AudioStreamWAV
var _snd_mg: AudioStreamWAV
var _snd_mg_deploy: AudioStreamWAV
var _snd_sniper: AudioStreamWAV
var _snd_smg: AudioStreamWAV
var _snd_grenade_toss: AudioStreamWAV
var _snd_explosion: AudioStreamWAV
var _snd_collapse: AudioStreamWAV
var _snd_garrison: AudioStreamWAV
var _snd_order: AudioStreamWAV
var _snd_select: AudioStreamWAV
var _snd_recruit: AudioStreamWAV
var _snd_capture: AudioStreamWAV
var _snd_capture_lost: AudioStreamWAV
var _snd_victory: AudioStreamWAV
var _snd_defeat: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_error: AudioStreamWAV
var _snd_ui: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_rifle = _build_gunshot(0.11, 0.30, 190.0, 1450.0, 111)
	_snd_mg = _build_gunshot(0.065, 0.24, 150.0, 2100.0, 222)
	_snd_mg_deploy = _build_metallic_clank(0.16, 0.28)
	_snd_sniper = _build_gunshot(0.20, 0.36, 125.0, 2800.0, 333)
	_snd_smg = _build_gunshot(0.055, 0.18, 260.0, 1700.0, 444)
	_snd_grenade_toss = _build_glide(480.0, 210.0, 0.11, 0.20)
	_snd_explosion = _build_explosion(0.54, 0.44, 555)
	_snd_collapse = _build_explosion(0.75, 0.46, 888)
	_snd_garrison = _build_thud(0.12, 0.30)
	_snd_order = _build_radio_chirp(0.095, 0.22)
	_snd_select = _build_glide(520.0, 740.0, 0.036, 0.16)
	_snd_recruit = _build_arpeggio(PackedFloat32Array([440.0, 587.33, 880.0]), 0.030, 0.22, 0.26)
	_snd_capture = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99]), 0.055, 0.48, 0.30)
	_snd_capture_lost = _build_arpeggio(PackedFloat32Array([392.0, 349.23, 293.66]), 0.075, 0.40, 0.26)
	_snd_victory = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.5]), 0.070, 0.85, 0.35)
	_snd_defeat = _build_arpeggio(PackedFloat32Array([349.23, 329.63, 293.66, 220.0]), 0.12, 0.78, 0.32)
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 987.77]), 0.032, 0.26, 0.26)
	_snd_error = _build_glide(210.0, 145.0, 0.10, 0.20)
	_snd_ui = _build_glide(540.0, 790.0, 0.032, 0.15)


func play_rifle() -> void:
	if _can_play(&"rifle", 45):
		_play_clip(_snd_rifle, 0.65, randf_range(0.90, 1.12))


func play_mg_shot() -> void:
	if _can_play(&"mg", 48):
		_play_clip(_snd_mg, 0.56, randf_range(0.93, 1.09))


func play_mg_deploy() -> void:
	if _can_play(&"mg_dep", 140):
		_play_clip(_snd_mg_deploy, 0.78, randf_range(0.95, 1.06))


func play_sniper() -> void:
	if _can_play(&"sniper", 90):
		_play_clip(_snd_sniper, 0.82, randf_range(0.95, 1.05))


func play_smg() -> void:
	if _can_play(&"smg", 55):
		_play_clip(_snd_smg, 0.48, randf_range(0.92, 1.12))


func play_grenade_toss() -> void:
	if _can_play(&"toss", 90):
		_play_clip(_snd_grenade_toss, 0.65, randf_range(0.92, 1.10))


func play_explosion() -> void:
	if _can_play(&"boom", 65):
		_play_clip(_snd_explosion, 0.94, randf_range(0.86, 1.10))


func play_building_collapse() -> void:
	if _can_play(&"col", 220):
		_play_clip(_snd_collapse, 0.98, randf_range(0.82, 0.96))


func play_garrison() -> void:
	if _can_play(&"gar", 90):
		_play_clip(_snd_garrison, 0.80, randf_range(0.94, 1.08))


func play_order_confirm() -> void:
	if _can_play(&"ord", 70):
		_play_clip(_snd_order, 0.72, randf_range(0.96, 1.08))


func play_select() -> void:
	if _can_play(&"sel", 35):
		_play_clip(_snd_select, 0.58, randf_range(0.95, 1.08))


func play_recruit() -> void:
	if _can_play(&"rec", 60):
		_play_clip(_snd_recruit, 0.80, randf_range(0.96, 1.06))


func play_sector_capture(allied: bool) -> void:
	if _can_play(&"cap", 260):
		_play_clip(_snd_capture if allied else _snd_capture_lost, 0.88, 1.0)


func play_victory() -> void:
	_play_clip(_snd_victory, 0.98, 1.0)


func play_defeat() -> void:
	_play_clip(_snd_defeat, 0.94, 1.0)


func play_upgrade() -> void:
	if _can_play(&"upg", 45):
		_play_clip(_snd_upgrade, 0.84, randf_range(0.96, 1.06))


func play_error() -> void:
	if _can_play(&"err", 95):
		_play_clip(_snd_error, 0.65, 1.0)


func play_ui_click() -> void:
	if _can_play(&"ui", 30):
		_play_clip(_snd_ui, 0.60, randf_range(0.96, 1.06))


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


func _build_gunshot(dur: float, amp: float, punch_f: float, crack_f: float, seed_init: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p_lo: float = 0.0
	var p_hi: float = 0.0
	var s: int = seed_init
	for i in range(n):
		var t: float = float(i) / float(n)
		s = (s * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(s % 2000) / 1000.0) - 1.0
		p_lo += TAU * lerpf(punch_f, punch_f * 0.35, t) / float(MIX_RATE)
		p_hi += TAU * lerpf(crack_f, crack_f * 0.45, t) / float(MIX_RATE)
		var env_crack: float = pow(1.0 - t, 5.2)
		var env_body: float = pow(1.0 - t, 2.5)
		var sig: float = (noise * 0.72 + sin(p_hi) * 0.28) * env_crack + sin(p_lo) * 0.48 * env_body
		buf[i] = clampf(sig, -1.0, 1.0) * amp
	return _pack_samples(buf)


func _build_explosion(dur: float, amp: float, seed_init: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p_sub: float = 0.0
	var lp: float = 0.0
	var s: int = seed_init
	for i in range(n):
		var t: float = float(i) / float(n)
		s = (s * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(s % 2000) / 1000.0) - 1.0
		lp = lp * 0.84 + noise * 0.16
		p_sub += TAU * lerpf(110.0, 32.0, pow(t, 0.45)) / float(MIX_RATE)
		var blast_env: float = minf(t * 60.0, 1.0) * pow(1.0 - t, 1.65)
		var snap_env: float = pow(1.0 - t, 6.5)
		var sig: float = (sin(p_sub) * 0.58 + lp * 0.95) * blast_env + noise * 0.42 * snap_env
		buf[i] = clampf(sig, -0.98, 0.98) * amp
	return _pack_samples(buf)


func _build_metallic_clank(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var f: float = 780.0 if t < 0.45 else 1120.0
		p1 += TAU * f / float(MIX_RATE)
		p2 += TAU * (f * 2.38) / float(MIX_RATE)
		var local_t: float = fposmod(t * 2.0, 1.0)
		var env: float = pow(1.0 - local_t, 3.2)
		buf[i] = clampf((sin(p1) * 0.65 + sin(p2) * 0.35) * env, -1.0, 1.0) * amp
	return _pack_samples(buf)


func _build_thud(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		p += TAU * lerpf(155.0, 52.0, t) / float(MIX_RATE)
		var env: float = minf(t * 35.0, 1.0) * pow(1.0 - t, 2.2)
		buf[i] = sin(p) * env * amp
	return _pack_samples(buf)


func _build_radio_chirp(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p: float = 0.0
	var s: int = 777
	for i in range(n):
		var t: float = float(i) / float(n)
		s = (s * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(s % 2000) / 1000.0) - 1.0
		var freq: float = 920.0 if t < 0.5 else 1240.0
		p += TAU * freq / float(MIX_RATE)
		var env: float = minf(t * 24.0, 1.0) * pow(1.0 - t, 1.8)
		buf[i] = clampf((sin(p) * 0.72 + noise * 0.16) * env, -1.0, 1.0) * amp
	return _pack_samples(buf)


func _build_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		phase += TAU * lerpf(f0, f1, t) / float(MIX_RATE)
		var env: float = sin(PI * minf(t * 6.0, 0.5)) * pow(1.0 - t, 1.55)
		buf[i] = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env * amp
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
			var env: float = minf(t * 18.0, 1.0) * pow(1.0 - t, 1.80)
			buf[idx] += (sin(phase) * 0.76 + sin(phase * 2.0) * 0.24) * env * amp * 0.68
	for i in range(n):
		buf[i] = clampf(buf[i], -0.95, 0.95)
	return _pack_samples(buf)
