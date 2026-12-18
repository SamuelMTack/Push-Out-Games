extends Node
## Procedural 16-bit AudioStreamWAV synthesizer for D-Ark Knight Chronicles 3.
## Synthesizes tactile [D]-key thocks, felling chops, quarry clinks, water splashes, anvil rings,
## blade clashes, D-Ark Overdrive thunder, coin chimes, and level-up fanfares.

const MIX_RATE := 22050
const VOICE_COUNT := 16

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
var _snd_sword: AudioStreamWAV
var _snd_crit: AudioStreamWAV
var _snd_miss: AudioStreamWAV
var _snd_hurt: AudioStreamWAV
var _snd_slain: AudioStreamWAV
var _snd_eat: AudioStreamWAV
var _snd_coin: AudioStreamWAV
var _snd_equip: AudioStreamWAV
var _snd_shop: AudioStreamWAV
var _snd_error: AudioStreamWAV
var _snd_level_up: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_ui = _build_sweep(680.0, 520.0, 0.036, 0.18)
	_snd_d_tap = _build_mechanical_thock(520.0, 0.055, 0.28)
	_snd_d_strike = _build_mechanical_thock(760.0, 0.075, 0.34)
	_snd_overdrive = _build_arpeggio(PackedFloat32Array([523.25, 783.99, 1046.5, 1318.5, 1567.98, 2093.0]), 0.028, 0.56, 0.30)
	_snd_chop = _build_sweep(260.0, 110.0, 0.085, 0.26)
	_snd_mine = _build_metallic_ping(PackedFloat32Array([1420.0, 2180.0, 2860.0]), 0.14, 0.22)
	_snd_splash = _build_noise_burst(0.14, 0.20, 0.65)
	_snd_forge = _build_metallic_ping(PackedFloat32Array([980.0, 1540.0, 2240.0]), 0.20, 0.25)
	_snd_sizzle = _build_noise_burst(0.11, 0.16, 0.85)
	_snd_potion = _build_arpeggio(PackedFloat32Array([480.0, 640.0, 860.0]), 0.035, 0.22, 0.22)
	_snd_sword = _build_sweep(420.0, 150.0, 0.095, 0.26)
	_snd_crit = _build_arpeggio(PackedFloat32Array([783.99, 1174.66, 1567.98]), 0.022, 0.24, 0.28)
	_snd_miss = _build_noise_burst(0.075, 0.13, 0.45)
	_snd_hurt = _build_sweep(190.0, 95.0, 0.12, 0.26)
	_snd_slain = _build_arpeggio(PackedFloat32Array([440.0, 554.37, 659.25, 880.0]), 0.038, 0.34, 0.25)
	_snd_eat = _build_arpeggio(PackedFloat32Array([360.0, 480.0]), 0.045, 0.16, 0.22)
	_snd_coin = _build_metallic_ping(PackedFloat32Array([1318.5, 1975.5]), 0.18, 0.22)
	_snd_equip = _build_metallic_ping(PackedFloat32Array([760.0, 1140.0]), 0.13, 0.22)
	_snd_shop = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.035, 0.36, 0.26)
	_snd_error = _build_sweep(185.0, 125.0, 0.14, 0.24)
	_snd_level_up = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98]), 0.052, 0.65, 0.30)


func play_ui_click() -> void:
	if _can_play(&"ui", 32):
		_play_clip(_snd_ui, 0.68, randf_range(0.96, 1.06))


func play_d_click(is_d_key: bool, in_combat: bool) -> void:
	if not _can_play(&"d_click", 28):
		return
	var chain_pitch: float = minf(0.45, float(GameState.d_chain) * 0.008)
	var base_p: float = (1.04 if is_d_key else 0.96) + chain_pitch + randf_range(-0.03, 0.03)
	_play_clip(_snd_d_strike if in_combat else _snd_d_tap, 0.85, base_p)


func play_overdrive() -> void:
	_play_clip(_snd_overdrive, 0.96, 1.0)


func play_skill_tick(skill_id: String) -> void:
	if not _can_play(&"skill", 55):
		return
	match skill_id:
		"forestry":
			_play_clip(_snd_chop, 0.72, randf_range(0.92, 1.10))
		"quarrying":
			_play_clip(_snd_mine, 0.72, randf_range(0.92, 1.12))
		"angling":
			_play_clip(_snd_splash, 0.65, randf_range(0.92, 1.12))
		"provisioning":
			_play_clip(_snd_sizzle, 0.65, randf_range(0.94, 1.08))
		"forging", "artificing":
			_play_clip(_snd_forge, 0.75, randf_range(0.92, 1.10))
		"brewcraft":
			_play_clip(_snd_potion, 0.72, randf_range(0.95, 1.10))
		_:
			_play_clip(_snd_ui, 0.65, 1.0)


func play_sword_hit(is_crit: bool = false) -> void:
	if _can_play(&"sword", 42):
		if is_crit:
			_play_clip(_snd_crit, 0.88, randf_range(0.96, 1.06))
		else:
			_play_clip(_snd_sword, 0.76, randf_range(0.90, 1.12))


func play_miss() -> void:
	if _can_play(&"miss", 50):
		_play_clip(_snd_miss, 0.55, randf_range(0.92, 1.08))


func play_player_hurt() -> void:
	if _can_play(&"hurt", 60):
		_play_clip(_snd_hurt, 0.76, randf_range(0.92, 1.06))


func play_monster_slain() -> void:
	if _can_play(&"slain", 70):
		_play_clip(_snd_slain, 0.86, randf_range(0.96, 1.06))


func play_eat_food() -> void:
	if _can_play(&"eat", 50):
		_play_clip(_snd_eat, 0.76, randf_range(0.95, 1.08))


func play_potion() -> void:
	_play_clip(_snd_potion, 0.84, 1.06)


func play_coin() -> void:
	if _can_play(&"coin", 40):
		_play_clip(_snd_coin, 0.80, randf_range(0.96, 1.08))


func play_equip() -> void:
	_play_clip(_snd_equip, 0.82, randf_range(0.96, 1.06))


func play_shop_buy() -> void:
	_play_clip(_snd_shop, 0.90, 1.0)


func play_error() -> void:
	if _can_play(&"err", 90):
		_play_clip(_snd_error, 0.74, 1.0)


func play_level_up() -> void:
	_play_clip(_snd_level_up, 0.96, 1.0)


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
	p.pitch_scale = clampf(pitch, 0.55, 2.1)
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


func _build_mechanical_thock(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = float(i) / float(n)
		var click_snap: float = (randf() * 2.0 - 1.0) * exp(-t * 140.0) * 0.55
		var body_thock: float = sin(TAU * (freq * 0.42) * t) * exp(-t * 48.0) * 0.70
		var chime_ping: float = sin(TAU * freq * t) * exp(-t * 28.0) * 0.42
		var env: float = minf(frac * 60.0, 1.0)
		s[i] = clampf((click_snap + body_thock + chime_ping) * env * amp, -1.0, 1.0)
	return _pack_samples(s)


func _build_metallic_ping(freqs: PackedFloat32Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var acc: float = 0.0
		for k in range(freqs.size()):
			acc += sin(TAU * freqs[k] * t) * exp(-t * (16.0 + float(k) * 7.0))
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
			var env: float = minf(dt * 65.0, 1.0) * exp(-dt * 10.0)
			acc += (sin(TAU * notes[k] * dt) * 0.72 + sin(TAU * notes[k] * 2.0 * dt) * 0.22) * env
		s[i] = clampf(acc * amp * 0.80, -1.0, 1.0)
	return _pack_samples(s)
