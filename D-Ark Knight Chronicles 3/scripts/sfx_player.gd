extends Node
## Upgraded Layered Procedural 16-bit AudioStreamWAV Synthesizer for D-Ark Knight Chronicles 3.
## Synthesizes tactile [D]-key mechanical thocks, harmonic streak climbs, skill-specific foley,
## blade clashes, shield parries, dungeon boss horns, chest fanfares, companion chimes & Ascension swells.

const MIX_RATE := 22050
const VOICE_COUNT := 18

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_ui: AudioStreamWAV
var _snd_d_tap: AudioStreamWAV
var _snd_d_strike: AudioStreamWAV
var _snd_overdrive: AudioStreamWAV
var _snd_chop: AudioStreamWAV
var _snd_mine: AudioStreamWAV
var _snd_splash: AudioStreamWAV
var _snd_forge: AudioStreamWAV
var _snd_sizzle: AudioStreamWAV
var _snd_potion: AudioStreamWAV
var _snd_enchant: AudioStreamWAV
var _snd_sword: AudioStreamWAV
var _snd_crit: AudioStreamWAV
var _snd_miss: AudioStreamWAV
var _snd_parry: AudioStreamWAV
var _snd_hurt: AudioStreamWAV
var _snd_slain: AudioStreamWAV
var _snd_eat: AudioStreamWAV
var _snd_coin: AudioStreamWAV
var _snd_equip: AudioStreamWAV
var _snd_shop: AudioStreamWAV
var _snd_error: AudioStreamWAV
var _snd_level_up: AudioStreamWAV
var _snd_boss_horn: AudioStreamWAV
var _snd_chest: AudioStreamWAV
var _snd_companion: AudioStreamWAV
var _snd_achievement: AudioStreamWAV
var _snd_ascension: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_ui = _build_sweep(680.0, 520.0, 0.036, 0.18)
	_snd_d_tap = _build_mechanical_thock(540.0, 0.058, 0.28)
	_snd_d_strike = _build_mechanical_thock(790.0, 0.080, 0.34)
	_snd_overdrive = _build_overdrive_thunder()
	_snd_chop = _build_wood_chop()
	_snd_mine = _build_metallic_ping(PackedFloat32Array([1420.0, 2180.0, 2940.0]), 0.16, 0.24)
	_snd_splash = _build_noise_burst(0.16, 0.22, 0.65)
	_snd_forge = _build_metallic_ping(PackedFloat32Array([880.0, 1480.0, 2320.0, 3100.0]), 0.26, 0.26)
	_snd_sizzle = _build_noise_burst(0.13, 0.18, 0.85)
	_snd_potion = _build_arpeggio(PackedFloat32Array([480.0, 640.0, 880.0]), 0.036, 0.24, 0.23)
	_snd_enchant = _build_arpeggio(PackedFloat32Array([659.25, 987.77, 1318.5, 1975.5]), 0.030, 0.34, 0.24)
	_snd_sword = _build_sweep(460.0, 140.0, 0.10, 0.27)
	_snd_crit = _build_arpeggio(PackedFloat32Array([783.99, 1174.66, 1567.98, 2093.0]), 0.020, 0.28, 0.30)
	_snd_miss = _build_noise_burst(0.075, 0.14, 0.45)
	_snd_parry = _build_metallic_ping(PackedFloat32Array([1120.0, 1790.0, 2640.0]), 0.15, 0.25)
	_snd_hurt = _build_sweep(185.0, 88.0, 0.13, 0.27)
	_snd_slain = _build_arpeggio(PackedFloat32Array([440.0, 554.37, 659.25, 880.0]), 0.036, 0.36, 0.26)
	_snd_eat = _build_arpeggio(PackedFloat32Array([360.0, 480.0, 540.0]), 0.040, 0.18, 0.22)
	_snd_coin = _build_metallic_ping(PackedFloat32Array([1318.5, 1975.5, 2637.0]), 0.20, 0.23)
	_snd_equip = _build_metallic_ping(PackedFloat32Array([760.0, 1140.0, 1520.0]), 0.15, 0.23)
	_snd_shop = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.035, 0.36, 0.26)
	_snd_error = _build_sweep(185.0, 120.0, 0.14, 0.24)
	_snd_level_up = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98]), 0.052, 0.68, 0.30)
	_snd_boss_horn = _build_boss_horn(0.68, 0.30)
	_snd_chest = _build_arpeggio(PackedFloat32Array([440.0, 587.33, 739.99, 880.0, 1174.66, 1479.98]), 0.042, 0.62, 0.30)
	_snd_companion = _build_arpeggio(PackedFloat32Array([659.25, 783.99, 1046.5, 1318.5, 1567.98]), 0.045, 0.54, 0.28)
	_snd_achievement = _build_arpeggio(PackedFloat32Array([587.33, 880.0, 1174.66, 1760.0]), 0.048, 0.52, 0.28)
	_snd_ascension = _build_ascension_swell()


func play_ui_click() -> void:
	if _can_play(&"ui", 32):
		_play_clip(_snd_ui, 0.68, randf_range(0.96, 1.06))


func play_d_click(is_d_key: bool, in_combat: bool) -> void:
	if not _can_play(&"d_click", 28):
		return
	var chain_pitch: float = minf(0.48, float(GameState.d_chain) * 0.0085)
	var base_p: float = (1.04 if is_d_key else 0.96) + chain_pitch + randf_range(-0.03, 0.03)
	_play_clip(_snd_d_strike if in_combat else _snd_d_tap, 0.85, base_p)


func play_overdrive() -> void:
	_play_clip(_snd_overdrive, 0.98, 1.0)


func play_skill_tick(skill_id: String) -> void:
	if not _can_play(&"skill", 55):
		return
	match skill_id:
		"forestry":
			_play_clip(_snd_chop, 0.74, randf_range(0.92, 1.10))
		"quarrying":
			_play_clip(_snd_mine, 0.74, randf_range(0.92, 1.12))
		"angling":
			_play_clip(_snd_splash, 0.68, randf_range(0.92, 1.12))
		"provisioning":
			_play_clip(_snd_sizzle, 0.68, randf_range(0.94, 1.08))
		"forging", "artificing":
			_play_clip(_snd_forge, 0.78, randf_range(0.92, 1.10))
		"brewcraft":
			_play_clip(_snd_potion, 0.74, randf_range(0.95, 1.10))
		"enchanting":
			_play_clip(_snd_enchant, 0.78, randf_range(0.95, 1.08))
		_:
			_play_clip(_snd_ui, 0.65, 1.0)


func play_sword_hit(is_crit: bool = false) -> void:
	if _can_play(&"sword", 40):
		if is_crit:
			_play_clip(_snd_crit, 0.90, randf_range(0.96, 1.06))
		else:
			_play_clip(_snd_sword, 0.78, randf_range(0.90, 1.12))


func play_miss() -> void:
	if _can_play(&"miss", 50):
		_play_clip(_snd_miss, 0.56, randf_range(0.92, 1.08))


func play_parry() -> void:
	if _can_play(&"parry", 50):
		_play_clip(_snd_parry, 0.76, randf_range(0.94, 1.10))


func play_player_hurt() -> void:
	if _can_play(&"hurt", 60):
		_play_clip(_snd_hurt, 0.78, randf_range(0.92, 1.06))


func play_monster_slain() -> void:
	if _can_play(&"slain", 70):
		_play_clip(_snd_slain, 0.88, randf_range(0.96, 1.06))


func play_eat_food() -> void:
	if _can_play(&"eat", 50):
		_play_clip(_snd_eat, 0.78, randf_range(0.95, 1.08))


func play_potion() -> void:
	_play_clip(_snd_potion, 0.86, 1.06)


func play_coin() -> void:
	if _can_play(&"coin", 40):
		_play_clip(_snd_coin, 0.82, randf_range(0.96, 1.08))


func play_equip() -> void:
	_play_clip(_snd_equip, 0.84, randf_range(0.96, 1.06))


func play_shop_buy() -> void:
	_play_clip(_snd_shop, 0.90, 1.0)


func play_error() -> void:
	if _can_play(&"err", 90):
		_play_clip(_snd_error, 0.74, 1.0)


func play_level_up() -> void:
	_play_clip(_snd_level_up, 0.96, 1.0)


func play_boss_horn() -> void:
	_play_clip(_snd_boss_horn, 0.94, 1.0)


func play_chest_open() -> void:
	_play_clip(_snd_chest, 0.96, 1.0)


func play_companion_found() -> void:
	_play_clip(_snd_companion, 0.96, 1.0)


func play_achievement() -> void:
	_play_clip(_snd_achievement, 0.94, 1.0)


func play_ascension() -> void:
	_play_clip(_snd_ascension, 0.98, 1.0)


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
	if not GameState.sound_enabled:
		return
	var vol: float = GameState.sfx_volume * gain
	if vol <= 0.005:
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stop()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.55, 2.15)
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


func _build_sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var s := PackedFloat32Array()
	s.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		ph += TAU * lerpf(f0, f1, t) / float(MIX_RATE)
		var env: float = minf(t * 35.0, 1.0) * pow(1.0 - t, 1.8)
		s[i] = (sin(ph) * 0.72 + sin(ph * 2.0) * 0.28) * env * amp
	return _pack_samples(s)


func _build_wood_chop() -> AudioStreamWAV:
	var dur: float = 0.10
	var n: int = int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var thud: float = sin(TAU * lerpf(240.0, 95.0, t / dur) * t) * exp(-t * 32.0) * 0.72
		var crack: float = (randf() * 2.0 - 1.0) * exp(-t * 75.0) * 0.45
		s[i] = clampf((thud + crack) * 0.34, -1.0, 1.0)
	return _pack_samples(s)


func _build_mechanical_thock(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = float(i) / float(n)
		var click_snap: float = (randf() * 2.0 - 1.0) * exp(-t * 145.0) * 0.55
		var body_thock: float = sin(TAU * (freq * 0.42) * t) * exp(-t * 46.0) * 0.72
		var chime_ping: float = sin(TAU * freq * t) * exp(-t * 26.0) * 0.44
		var env: float = minf(frac * 60.0, 1.0)
		s[i] = clampf((click_snap + body_thock + chime_ping) * env * amp, -1.0, 1.0)
	return _pack_samples(s)


func _build_overdrive_thunder() -> AudioStreamWAV:
	var dur: float = 0.62
	var n: int = int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := PackedFloat32Array([523.25, 783.99, 1046.5, 1318.5, 1567.98, 2093.0])
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var crack: float = (randf() * 2.0 - 1.0) * exp(-t * 18.0) * 0.38
		var sub: float = sin(TAU * lerpf(130.0, 48.0, minf(1.0, t * 2.5)) * t) * exp(-t * 7.0) * 0.48
		var arp: float = 0.0
		for k in range(notes.size()):
			var st: float = float(k) * 0.028
			if t >= st:
				var dt: float = t - st
				arp += sin(TAU * notes[k] * dt) * exp(-dt * 9.0) * 0.20
		s[i] = clampf((crack + sub + arp) * 0.48, -1.0, 1.0)
	return _pack_samples(s)


func _build_boss_horn(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = float(i) / float(n)
		var env: float = minf(frac * 8.0, 1.0) * minf((1.0 - frac) * 4.5, 1.0)
		var f: float = 110.0 * (1.0 - frac * 0.06)
		var v: float = sin(TAU * f * t) * 0.50 + sin(TAU * f * 2.0 * t) * 0.30 + sin(TAU * f * 3.0 * t) * 0.22 + sin(TAU * f * 1.5 * t) * 0.25
		s[i] = clampf(v * env * amp, -1.0, 1.0)
	return _pack_samples(s)


func _build_ascension_swell() -> AudioStreamWAV:
	var dur: float = 0.95
	var n: int = int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var chord := PackedFloat32Array([261.63, 392.0, 523.25, 659.25, 783.99, 1046.5])
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = float(i) / float(n)
		var env: float = minf(frac * 3.5, 1.0) * pow(1.0 - frac, 0.8)
		var acc: float = 0.0
		for k in range(chord.size()):
			var f: float = chord[k] * (1.0 + frac * 0.04)
			acc += sin(TAU * f * t) * 0.22
		s[i] = clampf(acc * env * 0.48, -1.0, 1.0)
	return _pack_samples(s)


func _build_metallic_ping(freqs: PackedFloat32Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var acc: float = 0.0
		for k in range(freqs.size()):
			acc += sin(TAU * freqs[k] * t) * exp(-t * (15.0 + float(k) * 6.5))
		s[i] = clampf((acc / maxf(1.0, float(freqs.size()))) * amp, -1.0, 1.0)
	return _pack_samples(s)


func _build_noise_burst(dur: float, amp: float, decay_power: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var s := PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var raw: float = randf() * 2.0 - 1.0
		lp = lerpf(lp, raw, 0.35)
		var env: float = minf(t * 24.0, 1.0) * pow(1.0 - t, 1.0 + decay_power)
		s[i] = lp * env * amp
	return _pack_samples(s)


func _build_arpeggio(notes: PackedFloat32Array, step_sec: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var acc: float = 0.0
		for k in range(notes.size()):
			var start_t: float = float(k) * step_sec
			if t < start_t:
				continue
			var dt: float = t - start_t
			var env: float = minf(dt * 65.0, 1.0) * exp(-dt * 9.5)
			acc += (sin(TAU * notes[k] * dt) * 0.72 + sin(TAU * notes[k] * 2.0 * dt) * 0.22) * env
		s[i] = clampf(acc * amp * 0.80, -1.0, 1.0)
	return _pack_samples(s)
