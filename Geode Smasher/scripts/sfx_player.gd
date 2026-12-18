extends Node
## Procedural 16-bit AudioStreamWAV Synthesizer for Geode Smasher.
## Zero external audio files required: synthesizes zone-pitched hammer strikes,
## crumbling basalt chips, crystalline resonance vein pings, harmonic shatter booms,
## rarity-tiered gem reveal harps (Common -> Mythic), and tactile UI clicks.

const MIX_RATE := 22050
const VOICE_COUNT := 18

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _snd_ui: AudioStreamWAV
var _snd_error: AudioStreamWAV
var _snd_rock_hit: AudioStreamWAV
var _snd_rock_chip: AudioStreamWAV
var _snd_vein_crit: AudioStreamWAV
var _snd_split_boom: AudioStreamWAV
var _snd_seismic: AudioStreamWAV
var _snd_coin: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_discovery: AudioStreamWAV
var _snd_reveal_common: AudioStreamWAV
var _snd_reveal_uncommon: AudioStreamWAV
var _snd_reveal_rare: AudioStreamWAV
var _snd_reveal_epic: AudioStreamWAV
var _snd_reveal_legendary: AudioStreamWAV
var _snd_reveal_mythic: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	_snd_ui = _build_sweep(740.0, 560.0, 0.036, 0.16)
	_snd_error = _build_sweep(210.0, 130.0, 0.14, 0.22)
	_snd_rock_hit = _build_rock_strike()
	_snd_rock_chip = _build_rock_rubble(0.14, 0.20)
	_snd_vein_crit = _build_crystal_bell(PackedFloat32Array([1046.5, 1567.98, 2093.0, 3135.96]), 0.34, 0.30)
	_snd_split_boom = _build_geode_split()
	_snd_seismic = _build_seismic_slam()
	_snd_coin = _build_crystal_bell(PackedFloat32Array([1318.5, 1975.5, 2637.0]), 0.18, 0.22)
	_snd_upgrade = _build_anvil_ring()
	_snd_discovery = _build_arpeggio(PackedFloat32Array([587.33, 880.0, 1174.66, 1760.0, 2349.32]), 0.044, 0.56, 0.27)

	_snd_reveal_common = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99]), 0.038, 0.34, 0.24)
	_snd_reveal_uncommon = _build_arpeggio(PackedFloat32Array([587.33, 739.99, 880.0, 1174.66]), 0.036, 0.42, 0.26)
	_snd_reveal_rare = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5]), 0.034, 0.52, 0.28)
	_snd_reveal_epic = _build_arpeggio(PackedFloat32Array([440.0, 554.37, 659.25, 880.0, 1108.73, 1318.5]), 0.032, 0.64, 0.30)
	_snd_reveal_legendary = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98, 2093.0]), 0.035, 0.78, 0.32)
	_snd_reveal_mythic = _build_mythic_fanfare()


func play_ui_click() -> void:
	if _can_play(&"ui", 30):
		_play_clip(_snd_ui, 0.65, randf_range(0.96, 1.06))


func play_error() -> void:
	if _can_play(&"err", 90):
		_play_clip(_snd_error, 0.72, 1.0)


func play_rock_strike(dist_norm: float, combo: int) -> void:
	if not _can_play(&"hit", 32):
		return
	# Hollow deep thump near geode center (dist_norm=0), crisp higher clink near outer rim (dist_norm=1)
	var zone_pitch: float = lerpf(0.86, 1.22, clampf(dist_norm, 0.0, 1.0))
	var combo_lift: float = minf(0.24, float(combo) * 0.012)
	_play_clip(_snd_rock_hit, 0.88, zone_pitch + combo_lift + randf_range(-0.03, 0.03))
	_play_clip(_snd_rock_chip, 0.52, randf_range(0.88, 1.24))


func play_vein_crit(combo: int) -> void:
	if not _can_play(&"vein", 45):
		return
	var scale_steps := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]
	var step_pitch: float = float(scale_steps[combo % scale_steps.size()])
	_play_clip(_snd_vein_crit, 0.92, clampf(step_pitch * 0.86, 0.82, 1.72))


func play_geode_crack_open(rarity: String) -> void:
	_play_clip(_snd_split_boom, 0.96, randf_range(0.95, 1.05))
	match rarity:
		"mythic":
			_play_clip(_snd_reveal_mythic, 1.0, 1.0)
		"legendary":
			_play_clip(_snd_reveal_legendary, 0.96, 1.0)
		"epic":
			_play_clip(_snd_reveal_epic, 0.92, 1.0)
		"rare":
			_play_clip(_snd_reveal_rare, 0.88, 1.0)
		"uncommon":
			_play_clip(_snd_reveal_uncommon, 0.84, 1.0)
		_:
			_play_clip(_snd_reveal_common, 0.80, randf_range(0.96, 1.05))


func play_seismic_slam() -> void:
	_play_clip(_snd_seismic, 1.0, 1.0)


func play_coin_collect() -> void:
	if _can_play(&"coin", 40):
		_play_clip(_snd_coin, 0.72, randf_range(0.95, 1.12))


func play_upgrade() -> void:
	if _can_play(&"upg", 55):
		_play_clip(_snd_upgrade, 0.86, randf_range(0.96, 1.06))


func play_new_discovery() -> void:
	_play_clip(_snd_discovery, 0.90, 1.0)


func _can_play(key: StringName, min_gap_ms: int) -> bool:
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_cooldowns_ms.get(key, -9999))
	if now - prev < min_gap_ms:
		return false
	_cooldowns_ms[key] = now
	return true


func _play_clip(stream: AudioStreamWAV, volume: float, pitch: float) -> void:
	if stream == null or _voices.is_empty():
		return
	var master_vol: float = clampf(GameState.sfx_volume, 0.0, 1.0)
	if master_vol <= 0.005:
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stop()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.5, 2.4)
	var lin: float = clampf(volume * master_vol, 0.001, 1.2)
	p.volume_db = linear_to_db(lin)
	p.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_sweep(f_start: float, f_end: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(64, int(dur * MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var f: float = lerpf(f_start, f_end, t)
		phase += TAU * f / float(MIX_RATE)
		var env: float = sin(minf(1.0, t * 14.0) * PI * 0.5) * pow(1.0 - t, 1.8)
		buf[i] = sin(phase) * env * amp
	return _make_wav(buf)


func _build_rock_strike() -> AudioStreamWAV:
	var dur: float = 0.14
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4091
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var sec: float = float(i) / float(MIX_RATE)
		# Punchy stone body knock + crisp high fracture snap
		var body_f: float = lerpf(240.0, 92.0, minf(1.0, t * 2.8))
		p1 += TAU * body_f / float(MIX_RATE)
		p2 += TAU * 1680.0 / float(MIX_RATE)
		var thud: float = sin(p1) * exp(-sec * 36.0) * 0.58
		var snap: float = (rng.randf_range(-1.0, 1.0) * 0.52 + sin(p2) * 0.25) * exp(-sec * 78.0)
		var ring: float = sin(TAU * 920.0 * sec) * exp(-sec * 42.0) * 0.18
		buf[i] = (thud + snap + ring) * 0.48
	return _make_wav(buf)


func _build_rock_rubble(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8123
	var lp: float = 0.0
	for i in range(n):
		var sec: float = float(i) / float(MIX_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.35)
		var grit: float = white - lp * 0.5
		var pulse: float = 0.45 + 0.55 * absf(sin(sec * 115.0))
		var env: float = exp(-sec * 18.0) * pulse
		buf[i] = grit * env * amp
	return _make_wav(buf)


func _build_crystal_bell(freqs: PackedFloat32Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var sec: float = float(i) / float(MIX_RATE)
		var attack: float = minf(1.0, sec / 0.004)
		var s: float = 0.0
		for k in range(freqs.size()):
			var decay: float = exp(-sec * (7.5 + float(k) * 3.8))
			var weight: float = 1.0 / (1.0 + float(k) * 0.55)
			s += sin(TAU * freqs[k] * sec) * decay * weight
		buf[i] = s * attack * amp * 0.46
	return _make_wav(buf)


func _build_geode_split() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	var ph: float = 0.0
	for i in range(n):
		var sec: float = float(i) / float(MIX_RATE)
		var sub_f: float = lerpf(170.0, 46.0, minf(1.0, sec * 4.5))
		ph += TAU * sub_f / float(MIX_RATE)
		var boom: float = sin(ph) * exp(-sec * 11.0) * 0.55
		var crack: float = rng.randf_range(-1.0, 1.0) * exp(-sec * 34.0) * 0.48
		var scatter: float = rng.randf_range(-1.0, 1.0) * (0.5 + 0.5 * sin(sec * 95.0)) * exp(-sec * 12.0) * 0.22
		var shimmer: float = (sin(TAU * 1760.0 * sec) + sin(TAU * 2637.0 * sec) * 0.6) * exp(-sec * 9.0) * 0.14
		buf[i] = (boom + crack + scatter + shimmer) * 0.58
	return _make_wav(buf)


func _build_seismic_slam() -> AudioStreamWAV:
	var dur: float = 0.62
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2048
	var ph: float = 0.0
	for i in range(n):
		var sec: float = float(i) / float(MIX_RATE)
		var f: float = lerpf(210.0, 38.0, minf(1.0, sec * 3.2))
		ph += TAU * f / float(MIX_RATE)
		var sub: float = sin(ph) * exp(-sec * 6.5) * 0.62
		var crunch: float = rng.randf_range(-1.0, 1.0) * exp(-sec * 14.0) * 0.34
		var chime: float = (sin(TAU * 880.0 * sec) + sin(TAU * 1318.5 * sec) * 0.7 + sin(TAU * 1760.0 * sec) * 0.5) * exp(-sec * 5.2) * 0.18
		buf[i] = (sub + crunch + chime) * 0.56
	return _make_wav(buf)


func _build_anvil_ring() -> AudioStreamWAV:
	return _build_crystal_bell(PackedFloat32Array([784.0, 1244.5, 1975.5, 2793.8]), 0.30, 0.32)


func _build_arpeggio(notes: PackedFloat32Array, step_sec: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var sec: float = float(i) / float(MIX_RATE)
		var s: float = 0.0
		for k in range(notes.size()):
			var local_t: float = sec - float(k) * step_sec
			if local_t < 0.0:
				continue
			var env: float = minf(1.0, local_t / 0.005) * exp(-local_t * 6.5)
			var f: float = notes[k]
			s += (sin(TAU * f * local_t) * 0.72 + sin(TAU * f * 2.0 * local_t) * 0.24 + sin(TAU * f * 3.0 * local_t) * 0.08) * env
		buf[i] = clampf(s * amp * 0.42, -1.0, 1.0)
	return _make_wav(buf)


func _build_mythic_fanfare() -> AudioStreamWAV:
	var notes := PackedFloat32Array([523.25, 659.25, 783.99, 987.77, 1174.66, 1567.98, 2093.0, 2637.0])
	var dur: float = 1.05
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var sec: float = float(i) / float(MIX_RATE)
		var s: float = 0.0
		for k in range(notes.size()):
			var local_t: float = sec - float(k) * 0.042
			if local_t < 0.0:
				continue
			var vib: float = 1.0 + 0.004 * sin(TAU * 6.5 * local_t)
			var env: float = minf(1.0, local_t / 0.008) * exp(-local_t * 3.8)
			var f: float = notes[k] * vib
			s += (sin(TAU * f * local_t) * 0.65 + sin(TAU * f * 2.0 * local_t) * 0.28 + sin(TAU * f * 3.0 * local_t) * 0.10) * env
		buf[i] = clampf(s * 0.22, -1.0, 1.0)
	return _make_wav(buf)
