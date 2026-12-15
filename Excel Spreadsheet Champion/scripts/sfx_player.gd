extends Node
## Procedural 16-bit AudioStreamWAV synthesizer for Excel Spreadsheet Champion.
## Zero external audio dependencies — synthesizes RGB mechanical keyboard clicks,
## office chiclet taps, spacebar thocks, Alt-Tab swooshes, approaching boss footsteps,
## throat clears, caught klaxons, roast crit blasts, Excel cash dings, clutch chimes, and fanfares.

const MIX_RATE := 22050
const VOICE_COUNT := 20

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_key_gamer: AudioStreamWAV
var _snd_key_excel: AudioStreamWAV
var _snd_space_down: AudioStreamWAV
var _snd_space_up: AudioStreamWAV
var _snd_typo: AudioStreamWAV
var _snd_insult_complete: AudioStreamWAV
var _snd_excel_complete: AudioStreamWAV
var _snd_footstep: AudioStreamWAV
var _snd_boss_arrive: AudioStreamWAV
var _snd_boss_fakeout: AudioStreamWAV
var _snd_boss_caught: AudioStreamWAV
var _snd_boss_satisfied: AudioStreamWAV
var _snd_clutch: AudioStreamWAV
var _snd_match_win: AudioStreamWAV
var _snd_champion: AudioStreamWAV
var _snd_fired: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_cant_afford: AudioStreamWAV
var _snd_ui: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_key_gamer = _build_mech_click(0.036, 0.30, 1650.0, 290.0)
	_snd_key_excel = _build_mech_click(0.028, 0.22, 920.0, 210.0)
	_snd_space_down = _build_space_switch(180.0, 620.0, 0.11, 0.34)
	_snd_space_up = _build_space_switch(540.0, 260.0, 0.095, 0.28)
	_snd_typo = _build_buzz(155.0, 118.0, 0.085, 0.24)
	_snd_insult_complete = _build_roast_blast(0.32, 0.34)
	_snd_excel_complete = _build_arpeggio(PackedFloat32Array([659.25, 987.77, 1318.51]), 0.024, 0.24, 0.26)
	_snd_footstep = _build_footstep(0.11, 0.36)
	_snd_boss_arrive = _build_boss_ahem(0.24, 0.30)
	_snd_boss_fakeout = _build_glide(420.0, 310.0, 0.15, 0.18)
	_snd_boss_caught = _build_caught_alarm(0.34, 0.36)
	_snd_boss_satisfied = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.036, 0.42, 0.28)
	_snd_clutch = _build_arpeggio(PackedFloat32Array([880.0, 1174.66, 1567.98]), 0.022, 0.28, 0.28)
	_snd_match_win = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51]), 0.048, 0.68, 0.32)
	_snd_champion = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98]), 0.052, 0.96, 0.34)
	_snd_fired = _build_arpeggio(PackedFloat32Array([392.0, 369.99, 349.23, 277.18]), 0.11, 0.72, 0.30)
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 987.77]), 0.030, 0.24, 0.25)
	_snd_cant_afford = _build_glide(230.0, 155.0, 0.11, 0.18)
	_snd_ui = _build_glide(560.0, 820.0, 0.036, 0.15)


func play_key_gamer(combo: int = 0) -> void:
	if _can_play(&"key_g", 18):
		var lift: float = minf(float(combo) * 0.008, 0.28)
		_play_clip(_snd_key_gamer, 0.78, randf_range(0.94, 1.08) + lift)


func play_key_excel() -> void:
	if _can_play(&"key_e", 18):
		_play_clip(_snd_key_excel, 0.70, randf_range(0.92, 1.12))


func play_space_down() -> void:
	if _can_play(&"space_dn", 35):
		_play_clip(_snd_space_down, 0.85, randf_range(0.97, 1.05))


func play_space_up() -> void:
	if _can_play(&"space_up", 35):
		_play_clip(_snd_space_up, 0.80, randf_range(0.96, 1.06))


func play_typo() -> void:
	if _can_play(&"typo", 55):
		_play_clip(_snd_typo, 0.72, randf_range(0.92, 1.06))


func play_insult_complete(combo: int = 1) -> void:
	var pitch: float = clampf(0.94 + float(mini(combo, 12)) * 0.025, 0.92, 1.28)
	_play_clip(_snd_insult_complete, 0.92, pitch)


func play_excel_complete(quota_step: int = 1) -> void:
	var pitch: float = clampf(0.96 + float(quota_step) * 0.055, 0.94, 1.28)
	_play_clip(_snd_excel_complete, 0.86, pitch)


func play_footstep(closeness: float = 0.5) -> void:
	if _can_play(&"footstep", 160):
		var gain: float = clampf(0.32 + closeness * 0.65, 0.25, 0.98)
		var pitch: float = lerpf(0.84, 1.06, closeness) + randf_range(-0.04, 0.04)
		_play_clip(_snd_footstep, gain, pitch)


func play_boss_arrive() -> void:
	_play_clip(_snd_boss_arrive, 0.90, randf_range(0.96, 1.04))


func play_boss_fakeout() -> void:
	_play_clip(_snd_boss_fakeout, 0.68, 1.0)


func play_boss_caught() -> void:
	if _can_play(&"caught", 280):
		_play_clip(_snd_boss_caught, 0.98, randf_range(0.98, 1.04))


func play_boss_satisfied() -> void:
	_play_clip(_snd_boss_satisfied, 0.90, 1.0)


func play_clutch() -> void:
	_play_clip(_snd_clutch, 0.88, 1.04)


func play_match_win() -> void:
	_play_clip(_snd_match_win, 0.96, 1.0)


func play_champion() -> void:
	_play_clip(_snd_champion, 1.0, 1.0)


func play_fired() -> void:
	_play_clip(_snd_fired, 0.94, 1.0)


func play_upgrade() -> void:
	if _can_play(&"upgrade", 45):
		_play_clip(_snd_upgrade, 0.84, randf_range(0.96, 1.08))


func play_cant_afford() -> void:
	if _can_play(&"cant", 110):
		_play_clip(_snd_cant_afford, 0.65, 1.0)


func play_ui_click() -> void:
	if _can_play(&"ui", 32):
		_play_clip(_snd_ui, 0.62, randf_range(0.96, 1.06))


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


func _build_mech_click(dur: float, amp: float, hi_freq: float, thock_freq: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p_hi: float = 0.0
	var p_lo: float = 0.0
	var seed_val: int = 424242
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		p_hi += TAU * lerpf(hi_freq, hi_freq * 0.65, t) / float(MIX_RATE)
		p_lo += TAU * lerpf(thock_freq, thock_freq * 0.55, t) / float(MIX_RATE)
		var click_env: float = pow(1.0 - t, 6.5)
		var body_env: float = pow(1.0 - t, 2.4)
		var sig: float = (noise * 0.55 + sin(p_hi) * 0.50) * click_env + sin(p_lo) * 0.48 * body_env
		buf[i] = clampf(sig, -1.0, 1.0) * amp
	return _pack_samples(buf)


func _build_space_switch(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	var seed_val: int = 777111
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		var freq: float = lerpf(f0, f1, pow(t, 0.55))
		p1 += TAU * freq / float(MIX_RATE)
		p2 += TAU * (freq * 1.5) / float(MIX_RATE)
		var thock: float = pow(1.0 - t, 5.5) * noise * 0.42
		var env: float = minf(t * 24.0, 1.0) * pow(1.0 - t, 1.7)
		buf[i] = clampf((sin(p1) * 0.68 + sin(p2) * 0.24) * env + thock, -1.0, 1.0) * amp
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
		var env: float = pow(1.0 - t, 1.8)
		buf[i] = (sq * 0.45 + sin(phase) * 0.55) * env * amp
	return _pack_samples(buf)


func _build_roast_blast(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p_sub: float = 0.0
	var p_c1: float = 0.0
	var p_c2: float = 0.0
	var p_c3: float = 0.0
	var seed_val: int = 998877
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		p_sub += TAU * lerpf(155.0, 48.0, pow(t, 0.4)) / float(MIX_RATE)
		p_c1 += TAU * 587.33 / float(MIX_RATE)
		p_c2 += TAU * 880.0 / float(MIX_RATE)
		p_c3 += TAU * 1174.66 / float(MIX_RATE)
		var punch: float = sin(p_sub) * pow(1.0 - t, 2.2) * 0.65 + noise * pow(1.0 - t, 4.5) * 0.35
		var chord_env: float = minf(t * 22.0, 1.0) * pow(1.0 - t, 1.55)
		var chord: float = (sin(p_c1) + sin(p_c2) * 0.8 + sin(p_c3) * 0.6) * 0.25 * chord_env
		buf[i] = clampf(punch + chord, -1.0, 1.0) * amp
	return _pack_samples(buf)


func _build_footstep(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	var seed_val: int = 123789
	for i in range(n):
		var t: float = float(i) / float(n)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_val % 2000) / 1000.0) - 1.0
		lp = lp * 0.78 + noise * 0.22
		phase += TAU * lerpf(115.0, 46.0, pow(t, 0.5)) / float(MIX_RATE)
		var env: float = sin(PI * minf(t * 4.5, 0.5)) * pow(1.0 - t, 2.1)
		buf[i] = clampf(sin(phase) * 0.72 + lp * 0.55, -1.0, 1.0) * env * amp
	return _pack_samples(buf)


func _build_boss_ahem(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p_mug: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var f: float = 175.0 if t < 0.42 else 225.0
		p1 += TAU * f / float(MIX_RATE)
		p_mug += TAU * 1980.0 / float(MIX_RATE)
		var pulse: float = sin(PI * (t / 0.42)) if t < 0.42 else sin(PI * ((t - 0.42) / 0.58))
		var mug: float = sin(p_mug) * pow(maxf(0.0, 1.0 - t * 3.8), 2.5) * 0.35
		buf[i] = clampf((sin(p1) * 0.55 + sin(p1 * 2.0) * 0.30) * maxf(0.0, pulse) + mug, -1.0, 1.0) * amp
	return _pack_samples(buf)


func _build_caught_alarm(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var step: float = 680.0 if (int(t * 8.0) % 2 == 0) else 440.0
		phase += TAU * step / float(MIX_RATE)
		var saw: float = sin(phase) * 0.65 + sin(phase * 3.0) * 0.25
		var env: float = minf(t * 28.0, 1.0) * pow(1.0 - t, 1.15)
		buf[i] = clampf(saw, -1.0, 1.0) * env * amp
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
			var env: float = minf(t * 18.0, 1.0) * pow(1.0 - t, 1.85)
			buf[idx] += (sin(phase) * 0.76 + sin(phase * 2.0) * 0.24) * env * amp * 0.70
	for i in range(n):
		buf[i] = clampf(buf[i], -0.95, 0.95)
	return _pack_samples(buf)
